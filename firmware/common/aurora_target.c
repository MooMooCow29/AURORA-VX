#define _POSIX_C_SOURCE 200809L
#include "aurora_target.h"

#include <string.h>
#include <time.h>

static void prepare_response(
    aurora_frame_t *response,
    uint8_t message_id,
    uint32_t sequence,
    uint32_t tick) {
    memset(response, 0, sizeof(*response));
    response->version = AURORA_PROTOCOL_VERSION;
    response->message_id = message_id;
    response->sequence = sequence;
    response->tick = tick;
}

uint64_t aurora_target_monotonic_ns(void) {
    struct timespec timestamp;
    if (clock_gettime(CLOCK_MONOTONIC, &timestamp) != 0) {
        return 0u;
    }
    return (uint64_t)timestamp.tv_sec * 1000000000ull
        + (uint64_t)timestamp.tv_nsec;
}

void aurora_target_delay_us(uint32_t delay_us) {
    struct timespec request;
    request.tv_sec = (time_t)(delay_us / 1000000u);
    request.tv_nsec = (long)((delay_us % 1000000u) * 1000u);
    while (nanosleep(&request, &request) != 0) {
        /* Continue sleeping after interruption. */
    }
}

void aurora_target_reset(aurora_target_state_t *state) {
    if (state != NULL) {
        uint32_t previous_resets = state->resets;
        memset(state, 0, sizeof(*state));
        state->resets = previous_resets + 1u;
        aurora_avionics_reset(&state->avionics);
    }
}

static void encode_hello_payload(aurora_frame_t *response) {
    uint32_t capabilities = AURORA_CAPABILITY_FLOAT32_CONTROLLER
        | AURORA_CAPABILITY_CRC16
        | AURORA_CAPABILITY_SEQUENCE_MONITOR
        | AURORA_CAPABILITY_FAULT_INJECTION
        | AURORA_CAPABILITY_TIMING_TELEMETRY;
    response->payload_length = 16u;
    aurora_write_u32_le(&response->payload[0], AURORA_BUILD_ID);
    aurora_write_u32_le(&response->payload[4], capabilities);
    aurora_write_u32_le(&response->payload[8], AURORA_CONTROL_PERIOD_US);
    aurora_write_u32_le(&response->payload[12], AURORA_FIRMWARE_VERSION);
}

static void encode_status_payload(
    aurora_target_state_t *state,
    aurora_frame_t *response) {
    response->payload_length = 32u;
    aurora_write_u32_le(&response->payload[0], state->responses);
    aurora_write_u32_le(&response->payload[4], state->sequence_gaps);
    aurora_write_u32_le(&response->payload[8], state->duplicate_sequences);
    aurora_write_u32_le(&response->payload[12], state->stale_ticks);
    aurora_write_u32_le(&response->payload[16], state->deadline_misses);
    aurora_write_u32_le(&response->payload[20], state->resets);
    aurora_write_u32_le(&response->payload[24], state->avionics.solver_failures);
    aurora_write_u32_le(&response->payload[28], state->forced_status);
}

static void process_fault_command(
    aurora_target_state_t *state,
    const aurora_frame_t *request) {
    uint16_t fault_id;
    uint16_t action;
    uint32_t value;
    if (request->payload_length < 8u) {
        return;
    }
    fault_id = aurora_read_u16_le(&request->payload[0]);
    action = aurora_read_u16_le(&request->payload[2]);
    value = aurora_read_u32_le(&request->payload[4]);
    if (action == 0u || fault_id == AURORA_FAULT_CLEAR) {
        state->processing_delay_us = 0u;
        state->drop_next_response = false;
        state->forced_status = 0u;
        return;
    }
    switch ((aurora_fault_id_t)fault_id) {
        case AURORA_FAULT_DELAY_US:
            state->processing_delay_us = value;
            break;
        case AURORA_FAULT_DROP_NEXT_RESPONSE:
            state->drop_next_response = true;
            break;
        case AURORA_FAULT_FORCE_RESET:
            aurora_target_reset(state);
            break;
        case AURORA_FAULT_FORCE_STATUS:
            state->forced_status = value;
            break;
        default:
            break;
    }
}

bool aurora_target_handle_frame(
    aurora_target_state_t *state,
    const aurora_frame_t *request,
    aurora_frame_t *response,
    bool *send_response) {
    uint32_t status = 0u;
    uint64_t start_ns;
    uint64_t end_ns;
    uint32_t execution_ns;
    float input[AURORA_AVIONICS_INPUT_COUNT];
    float output[AURORA_AVIONICS_OUTPUT_COUNT];
    bool execute_controller = true;
    bool step_ok = true;
    size_t index;

    if (state == NULL || request == NULL || response == NULL
            || send_response == NULL) {
        return false;
    }
    *send_response = true;

    switch ((aurora_message_id_t)request->message_id) {
        case AURORA_MSG_HELLO:
            prepare_response(response, AURORA_MSG_HELLO_ACK,
                request->sequence, request->tick);
            encode_hello_payload(response);
            return true;

        case AURORA_MSG_HEARTBEAT:
            prepare_response(response, AURORA_MSG_STATUS,
                request->sequence, request->tick);
            encode_status_payload(state, response);
            return true;

        case AURORA_MSG_RESET:
            aurora_target_reset(state);
            prepare_response(response, AURORA_MSG_RESET_ACK,
                request->sequence, request->tick);
            response->payload_length = 4u;
            aurora_write_u32_le(response->payload, state->resets);
            return true;

        case AURORA_MSG_FAULT_COMMAND:
            process_fault_command(state, request);
            prepare_response(response, AURORA_MSG_STATUS,
                request->sequence, request->tick);
            encode_status_payload(state, response);
            return true;

        case AURORA_MSG_SENSOR_VECTOR:
            break;

        default:
            prepare_response(response, AURORA_MSG_STATUS,
                request->sequence, request->tick);
            encode_status_payload(state, response);
            return true;
    }

    if (request->payload_length != AURORA_AVIONICS_INPUT_COUNT * 4u) {
        return false;
    }

    if (state->have_previous_frame) {
        if (request->sequence == state->last_sequence) {
            status |= AURORA_STATUS_DUPLICATE_SEQUENCE;
            state->duplicate_sequences += 1u;
            execute_controller = false;
        } else if (request->sequence != state->last_sequence + 1u) {
            status |= AURORA_STATUS_SEQUENCE_GAP;
            state->sequence_gaps += 1u;
        }
        if (request->tick <= state->last_tick) {
            status |= AURORA_STATUS_STALE_TICK;
            state->stale_ticks += 1u;
            execute_controller = false;
        }
    }

    for (index = 0u; index < AURORA_AVIONICS_INPUT_COUNT; ++index) {
        input[index] = aurora_read_f32_le(&request->payload[index * 4u]);
    }

    start_ns = aurora_target_monotonic_ns();
    if (state->processing_delay_us > 0u) {
        aurora_target_delay_us(state->processing_delay_us);
        status |= AURORA_STATUS_FAULT_ACTIVE;
    }
    if (execute_controller) {
        step_ok = aurora_avionics_step(input, output, &state->avionics);
        if (!step_ok) {
            status |= AURORA_STATUS_SOLVER_FAILURE;
        }
        memcpy(state->previous_output, output, sizeof(output));
        state->last_sequence = request->sequence;
        state->last_tick = request->tick;
        state->have_previous_frame = true;
    } else {
        memcpy(output, state->previous_output, sizeof(output));
    }
    end_ns = aurora_target_monotonic_ns();
    execution_ns = (uint32_t)(end_ns - start_ns);
    if (execution_ns > AURORA_CONTROL_PERIOD_US * 1000u) {
        status |= AURORA_STATUS_DEADLINE_MISS;
        state->deadline_misses += 1u;
    }
    status |= state->forced_status;

    prepare_response(response, AURORA_MSG_ACTUATOR_VECTOR,
        request->sequence, request->tick);
    response->payload_length = AURORA_AVIONICS_OUTPUT_COUNT * 4u + 16u;
    for (index = 0u; index < AURORA_AVIONICS_OUTPUT_COUNT; ++index) {
        aurora_write_f32_le(&response->payload[index * 4u], output[index]);
    }
    aurora_write_u32_le(
        &response->payload[AURORA_AVIONICS_OUTPUT_COUNT * 4u], execution_ns);
    aurora_write_u32_le(
        &response->payload[AURORA_AVIONICS_OUTPUT_COUNT * 4u + 4u], status);
    aurora_write_u32_le(
        &response->payload[AURORA_AVIONICS_OUTPUT_COUNT * 4u + 8u],
        state->deadline_misses);
    aurora_write_u32_le(
        &response->payload[AURORA_AVIONICS_OUTPUT_COUNT * 4u + 12u],
        state->resets);

    state->responses += 1u;
    if (state->drop_next_response) {
        state->drop_next_response = false;
        *send_response = false;
    }
    return true;
}

#ifndef AURORA_TARGET_H
#define AURORA_TARGET_H

#include "aurora_avionics.h"
#include "aurora_protocol.h"

#include <stdbool.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

#define AURORA_BUILD_ID 0x22000101u
#define AURORA_FIRMWARE_VERSION 0x00020200u

#define AURORA_STATUS_DUPLICATE_SEQUENCE (1u << 0)
#define AURORA_STATUS_SEQUENCE_GAP       (1u << 1)
#define AURORA_STATUS_STALE_TICK         (1u << 2)
#define AURORA_STATUS_SOLVER_FAILURE     (1u << 3)
#define AURORA_STATUS_DEADLINE_MISS      (1u << 4)
#define AURORA_STATUS_RESET_OCCURRED     (1u << 5)
#define AURORA_STATUS_FAULT_ACTIVE       (1u << 6)

#define AURORA_CAPABILITY_FLOAT32_CONTROLLER (1u << 0)
#define AURORA_CAPABILITY_CRC16              (1u << 1)
#define AURORA_CAPABILITY_SEQUENCE_MONITOR   (1u << 2)
#define AURORA_CAPABILITY_FAULT_INJECTION    (1u << 3)
#define AURORA_CAPABILITY_TIMING_TELEMETRY   (1u << 4)

typedef enum {
    AURORA_FAULT_CLEAR = 0,
    AURORA_FAULT_DELAY_US = 1,
    AURORA_FAULT_DROP_NEXT_RESPONSE = 2,
    AURORA_FAULT_FORCE_RESET = 3,
    AURORA_FAULT_FORCE_STATUS = 4
} aurora_fault_id_t;

typedef struct {
    aurora_avionics_diagnostics_t avionics;
    uint32_t last_sequence;
    uint32_t last_tick;
    uint32_t responses;
    uint32_t sequence_gaps;
    uint32_t duplicate_sequences;
    uint32_t stale_ticks;
    uint32_t deadline_misses;
    uint32_t resets;
    uint32_t processing_delay_us;
    uint32_t forced_status;
    bool have_previous_frame;
    bool drop_next_response;
    float previous_output[AURORA_AVIONICS_OUTPUT_COUNT];
} aurora_target_state_t;

void aurora_target_reset(aurora_target_state_t *state);

bool aurora_target_handle_frame(
    aurora_target_state_t *state,
    const aurora_frame_t *request,
    aurora_frame_t *response,
    bool *send_response);

uint64_t aurora_target_monotonic_ns(void);
void aurora_target_delay_us(uint32_t delay_us);

#ifdef __cplusplus
}
#endif

#endif

#include "aurora_protocol.h"

#include <string.h>

uint16_t aurora_crc16_ccitt_false(const uint8_t *data, size_t length) {
    uint16_t crc = 0xFFFFu;
    size_t index;
    for (index = 0u; index < length; ++index) {
        uint8_t bit;
        crc ^= (uint16_t)data[index] << 8u;
        for (bit = 0u; bit < 8u; ++bit) {
            if ((crc & 0x8000u) != 0u) {
                crc = (uint16_t)((crc << 1u) ^ 0x1021u);
            } else {
                crc = (uint16_t)(crc << 1u);
            }
        }
    }
    return crc;
}

void aurora_write_u16_le(uint8_t *output, uint16_t value) {
    output[0] = (uint8_t)(value & 0xFFu);
    output[1] = (uint8_t)((value >> 8u) & 0xFFu);
}

void aurora_write_u32_le(uint8_t *output, uint32_t value) {
    output[0] = (uint8_t)(value & 0xFFu);
    output[1] = (uint8_t)((value >> 8u) & 0xFFu);
    output[2] = (uint8_t)((value >> 16u) & 0xFFu);
    output[3] = (uint8_t)((value >> 24u) & 0xFFu);
}

void aurora_write_f32_le(uint8_t *output, float value) {
    uint32_t raw = 0u;
    memcpy(&raw, &value, sizeof(raw));
    aurora_write_u32_le(output, raw);
}

uint16_t aurora_read_u16_le(const uint8_t *input) {
    return (uint16_t)((uint16_t)input[0] | ((uint16_t)input[1] << 8u));
}

uint32_t aurora_read_u32_le(const uint8_t *input) {
    return (uint32_t)input[0]
        | ((uint32_t)input[1] << 8u)
        | ((uint32_t)input[2] << 16u)
        | ((uint32_t)input[3] << 24u);
}

float aurora_read_f32_le(const uint8_t *input) {
    uint32_t raw = aurora_read_u32_le(input);
    float value = 0.0f;
    memcpy(&value, &raw, sizeof(value));
    return value;
}

size_t aurora_encode_frame(
    const aurora_frame_t *frame,
    uint8_t *output,
    size_t output_capacity) {
    size_t total_length;
    uint16_t crc;
    if (frame == NULL || output == NULL) {
        return 0u;
    }
    if (frame->payload_length > AURORA_PROTOCOL_MAX_PAYLOAD) {
        return 0u;
    }
    total_length = AURORA_PROTOCOL_HEADER_SIZE
        + (size_t)frame->payload_length
        + AURORA_PROTOCOL_CRC_SIZE;
    if (output_capacity < total_length) {
        return 0u;
    }

    output[0] = AURORA_PROTOCOL_SYNC_0;
    output[1] = AURORA_PROTOCOL_SYNC_1;
    output[2] = frame->version;
    output[3] = frame->message_id;
    output[4] = frame->flags;
    output[5] = 0u;
    aurora_write_u16_le(&output[6], frame->payload_length);
    aurora_write_u32_le(&output[8], frame->sequence);
    aurora_write_u32_le(&output[12], frame->tick);
    if (frame->payload_length > 0u) {
        memcpy(&output[AURORA_PROTOCOL_HEADER_SIZE], frame->payload,
            frame->payload_length);
    }
    crc = aurora_crc16_ccitt_false(
        &output[2],
        total_length - 2u - AURORA_PROTOCOL_CRC_SIZE);
    aurora_write_u16_le(&output[total_length - 2u], crc);
    return total_length;
}

void aurora_parser_init(aurora_parser_t *parser) {
    if (parser != NULL) {
        memset(parser, 0, sizeof(*parser));
    }
}

static void parser_restart(aurora_parser_t *parser, uint8_t byte) {
    parser->length = 0u;
    parser->expected_length = 0u;
    if (byte == AURORA_PROTOCOL_SYNC_0) {
        parser->buffer[0] = byte;
        parser->length = 1u;
    } else {
        parser->discarded_bytes += 1u;
    }
}

aurora_parse_result_t aurora_parser_push(
    aurora_parser_t *parser,
    uint8_t byte,
    aurora_frame_t *frame_out) {
    uint16_t payload_length;
    uint16_t received_crc;
    uint16_t calculated_crc;
    size_t payload_offset = AURORA_PROTOCOL_HEADER_SIZE;

    if (parser == NULL || frame_out == NULL) {
        return AURORA_PARSE_NONE;
    }

    if (parser->length == 0u) {
        if (byte == AURORA_PROTOCOL_SYNC_0) {
            parser->buffer[0] = byte;
            parser->length = 1u;
        } else {
            parser->discarded_bytes += 1u;
        }
        return AURORA_PARSE_NONE;
    }

    if (parser->length == 1u) {
        if (byte == AURORA_PROTOCOL_SYNC_1) {
            parser->buffer[1] = byte;
            parser->length = 2u;
        } else {
            parser_restart(parser, byte);
        }
        return AURORA_PARSE_NONE;
    }

    if (parser->length >= AURORA_PROTOCOL_MAX_FRAME) {
        parser->length_errors += 1u;
        parser_restart(parser, byte);
        return AURORA_PARSE_LENGTH_ERROR;
    }

    parser->buffer[parser->length++] = byte;

    if (parser->length == AURORA_PROTOCOL_HEADER_SIZE) {
        payload_length = aurora_read_u16_le(&parser->buffer[6]);
        if (payload_length > AURORA_PROTOCOL_MAX_PAYLOAD) {
            parser->length_errors += 1u;
            parser_restart(parser, byte);
            return AURORA_PARSE_LENGTH_ERROR;
        }
        parser->expected_length = AURORA_PROTOCOL_HEADER_SIZE
            + (size_t)payload_length
            + AURORA_PROTOCOL_CRC_SIZE;
    }

    if (parser->expected_length == 0u || parser->length < parser->expected_length) {
        return AURORA_PARSE_NONE;
    }

    if (parser->buffer[2] != AURORA_PROTOCOL_VERSION) {
        parser->version_errors += 1u;
        parser->length = 0u;
        parser->expected_length = 0u;
        return AURORA_PARSE_VERSION_ERROR;
    }

    received_crc = aurora_read_u16_le(
        &parser->buffer[parser->expected_length - 2u]);
    calculated_crc = aurora_crc16_ccitt_false(
        &parser->buffer[2],
        parser->expected_length - 2u - AURORA_PROTOCOL_CRC_SIZE);
    if (received_crc != calculated_crc) {
        parser->crc_errors += 1u;
        parser->length = 0u;
        parser->expected_length = 0u;
        return AURORA_PARSE_CRC_ERROR;
    }

    frame_out->version = parser->buffer[2];
    frame_out->message_id = parser->buffer[3];
    frame_out->flags = parser->buffer[4];
    frame_out->payload_length = aurora_read_u16_le(&parser->buffer[6]);
    frame_out->sequence = aurora_read_u32_le(&parser->buffer[8]);
    frame_out->tick = aurora_read_u32_le(&parser->buffer[12]);
    if (frame_out->payload_length > 0u) {
        memcpy(frame_out->payload, &parser->buffer[payload_offset],
            frame_out->payload_length);
    }

    parser->frames_ok += 1u;
    parser->length = 0u;
    parser->expected_length = 0u;
    return AURORA_PARSE_FRAME;
}

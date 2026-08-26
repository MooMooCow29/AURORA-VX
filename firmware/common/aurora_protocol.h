#ifndef AURORA_PROTOCOL_H
#define AURORA_PROTOCOL_H

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

#define AURORA_PROTOCOL_SYNC_0 0xA5u
#define AURORA_PROTOCOL_SYNC_1 0x5Au
#define AURORA_PROTOCOL_VERSION 1u
#define AURORA_PROTOCOL_HEADER_SIZE 16u
#define AURORA_PROTOCOL_CRC_SIZE 2u
#define AURORA_PROTOCOL_MAX_PAYLOAD 192u
#define AURORA_PROTOCOL_MAX_FRAME \
    (AURORA_PROTOCOL_HEADER_SIZE + AURORA_PROTOCOL_MAX_PAYLOAD + AURORA_PROTOCOL_CRC_SIZE)

typedef enum {
    AURORA_MSG_HELLO = 0x01,
    AURORA_MSG_HELLO_ACK = 0x02,
    AURORA_MSG_SENSOR_VECTOR = 0x10,
    AURORA_MSG_ACTUATOR_VECTOR = 0x11,
    AURORA_MSG_HEARTBEAT = 0x12,
    AURORA_MSG_STATUS = 0x13,
    AURORA_MSG_FAULT_COMMAND = 0x20,
    AURORA_MSG_RESET = 0x21,
    AURORA_MSG_RESET_ACK = 0x22
} aurora_message_id_t;

typedef enum {
    AURORA_PARSE_NONE = 0,
    AURORA_PARSE_FRAME = 1,
    AURORA_PARSE_CRC_ERROR = -1,
    AURORA_PARSE_LENGTH_ERROR = -2,
    AURORA_PARSE_VERSION_ERROR = -3
} aurora_parse_result_t;

typedef struct {
    uint8_t version;
    uint8_t message_id;
    uint8_t flags;
    uint16_t payload_length;
    uint32_t sequence;
    uint32_t tick;
    uint8_t payload[AURORA_PROTOCOL_MAX_PAYLOAD];
} aurora_frame_t;

typedef struct {
    uint8_t buffer[AURORA_PROTOCOL_MAX_FRAME];
    size_t length;
    size_t expected_length;
    uint32_t frames_ok;
    uint32_t crc_errors;
    uint32_t length_errors;
    uint32_t version_errors;
    uint32_t discarded_bytes;
} aurora_parser_t;

uint16_t aurora_crc16_ccitt_false(const uint8_t *data, size_t length);

size_t aurora_encode_frame(
    const aurora_frame_t *frame,
    uint8_t *output,
    size_t output_capacity);

void aurora_parser_init(aurora_parser_t *parser);

aurora_parse_result_t aurora_parser_push(
    aurora_parser_t *parser,
    uint8_t byte,
    aurora_frame_t *frame_out);

void aurora_write_u16_le(uint8_t *output, uint16_t value);
void aurora_write_u32_le(uint8_t *output, uint32_t value);
void aurora_write_f32_le(uint8_t *output, float value);
uint16_t aurora_read_u16_le(const uint8_t *input);
uint32_t aurora_read_u32_le(const uint8_t *input);
float aurora_read_f32_le(const uint8_t *input);

#ifdef __cplusplus
}
#endif

#endif

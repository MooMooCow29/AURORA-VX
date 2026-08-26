#include "aurora_protocol.h"

#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
static void check_condition(bool condition, const char *expression, int line) {
    if (!condition) {
        fprintf(stderr, "CHECK failed at line %d: %s\n", line, expression);
        exit(EXIT_FAILURE);
    }
}

#define CHECK(expression) check_condition((expression), #expression, __LINE__)

static void test_crc_known_vector(void) {
    static const uint8_t text[] = "123456789";
    CHECK(aurora_crc16_ccitt_false(text, 9u) == 0x29B1u);
}

static void test_round_trip(void) {
    aurora_frame_t input;
    aurora_frame_t output;
    aurora_parser_t parser;
    uint8_t encoded[AURORA_PROTOCOL_MAX_FRAME];
    size_t length;
    size_t index;
    int frames = 0;

    memset(&input, 0, sizeof(input));
    input.version = AURORA_PROTOCOL_VERSION;
    input.message_id = AURORA_MSG_SENSOR_VECTOR;
    input.flags = 0x3u;
    input.sequence = 42u;
    input.tick = 900u;
    input.payload_length = 100u;
    for (index = 0u; index < input.payload_length; ++index) {
        input.payload[index] = (uint8_t)(index ^ 0x5Au);
    }
    length = aurora_encode_frame(&input, encoded, sizeof(encoded));
    CHECK(length == AURORA_PROTOCOL_HEADER_SIZE + 100u + AURORA_PROTOCOL_CRC_SIZE);

    aurora_parser_init(&parser);
    for (index = 0u; index < length; ++index) {
        aurora_parse_result_t result = aurora_parser_push(
            &parser, encoded[index], &output);
        if (result == AURORA_PARSE_FRAME) {
            frames += 1;
        }
    }
    CHECK(frames == 1);
    CHECK(output.message_id == input.message_id);
    CHECK(output.flags == input.flags);
    CHECK(output.sequence == input.sequence);
    CHECK(output.tick == input.tick);
    CHECK(output.payload_length == input.payload_length);
    CHECK(memcmp(output.payload, input.payload, input.payload_length) == 0);
}

static void test_corrupt_crc_and_resynchronise(void) {
    aurora_frame_t frame;
    aurora_frame_t output;
    aurora_parser_t parser;
    uint8_t encoded[AURORA_PROTOCOL_MAX_FRAME];
    size_t length;
    size_t index;
    int crc_errors = 0;
    int frames = 0;

    memset(&frame, 0, sizeof(frame));
    frame.version = AURORA_PROTOCOL_VERSION;
    frame.message_id = AURORA_MSG_HEARTBEAT;
    frame.sequence = 1u;
    length = aurora_encode_frame(&frame, encoded, sizeof(encoded));
    CHECK(length > 0u);

    aurora_parser_init(&parser);
    encoded[length - 1u] ^= 0x80u;
    for (index = 0u; index < length; ++index) {
        if (aurora_parser_push(&parser, encoded[index], &output)
                == AURORA_PARSE_CRC_ERROR) {
            crc_errors += 1;
        }
    }
    CHECK(crc_errors == 1);

    frame.sequence = 2u;
    length = aurora_encode_frame(&frame, encoded, sizeof(encoded));
    for (index = 0u; index < 31u; ++index) {
        (void)aurora_parser_push(&parser, (uint8_t)(0x31u + index), &output);
    }
    for (index = 0u; index < length; ++index) {
        if (aurora_parser_push(&parser, encoded[index], &output)
                == AURORA_PARSE_FRAME) {
            frames += 1;
        }
    }
    CHECK(frames == 1);
    CHECK(output.sequence == 2u);
}

static void test_random_fuzz(void) {
    aurora_parser_t parser;
    aurora_frame_t output;
    uint32_t state = 0x12345678u;
    size_t index;
    aurora_parser_init(&parser);
    for (index = 0u; index < 250000u; ++index) {
        state = 1664525u * state + 1013904223u;
        (void)aurora_parser_push(&parser, (uint8_t)(state >> 24u), &output);
    }
    CHECK(parser.length <= AURORA_PROTOCOL_MAX_FRAME);
}

int main(void) {
    test_crc_known_vector();
    test_round_trip();
    test_corrupt_crc_and_resynchronise();
    test_random_fuzz();
    puts("aurora_protocol_tests: PASS");
    return EXIT_SUCCESS;
}

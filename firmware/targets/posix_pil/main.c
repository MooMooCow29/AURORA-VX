#include "aurora_protocol.h"
#include "aurora_target.h"

#include <stdio.h>
#include <stdlib.h>

int main(void) {
    aurora_parser_t parser;
    aurora_target_state_t state;
    aurora_frame_t request;
    aurora_frame_t response;
    uint8_t encoded[AURORA_PROTOCOL_MAX_FRAME];
    int input_byte;

    aurora_parser_init(&parser);
    aurora_target_reset(&state);
    if (setvbuf(stdin, NULL, _IONBF, 0) != 0
            || setvbuf(stdout, NULL, _IONBF, 0) != 0) {
        return EXIT_FAILURE;
    }

    while ((input_byte = fgetc(stdin)) != EOF) {
        aurora_parse_result_t result = aurora_parser_push(
            &parser, (uint8_t)input_byte, &request);
        if (result == AURORA_PARSE_FRAME) {
            bool send_response = true;
            if (aurora_target_handle_frame(
                    &state, &request, &response, &send_response)) {
                if (send_response) {
                    size_t length = aurora_encode_frame(
                        &response, encoded, sizeof(encoded));
                    if (length == 0u || fwrite(encoded, 1u, length, stdout) != length) {
                        return EXIT_FAILURE;
                    }
                    if (fflush(stdout) != 0) {
                        return EXIT_FAILURE;
                    }
                }
            }
        }
    }
    return EXIT_SUCCESS;
}

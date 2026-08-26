#include "aurora_avionics.h"

#include <math.h>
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

static void hover_vector(float input[AURORA_AVIONICS_INPUT_COUNT]) {
    size_t index;
    memset(input, 0, sizeof(float) * AURORA_AVIONICS_INPUT_COUNT);
    input[2] = 35.0f;
    input[6] = 1.0f;
    input[13] = 0.0f;
    input[14] = 0.0f;
    input[15] = 35.0f;
    input[16] = 2.0f;
    for (index = 17u; index < 21u; ++index) {
        input[index] = 1.0f;
    }
    for (index = 21u; index < 25u; ++index) {
        input[index] = 6.5f * 9.80665f / 4.0f;
    }
}

static void test_hover_symmetry(void) {
    float input[AURORA_AVIONICS_INPUT_COUNT];
    float output[AURORA_AVIONICS_OUTPUT_COUNT];
    aurora_avionics_diagnostics_t diagnostics;
    size_t index;
    hover_vector(input);
    aurora_avionics_reset(&diagnostics);
    CHECK(aurora_avionics_step(input, output, &diagnostics));
    for (index = 0u; index < AURORA_AVIONICS_OUTPUT_COUNT; ++index) {
        CHECK(isfinite(output[index]));
    }
    CHECK(fabsf(output[10] - output[11]) < 0.02f);
    CHECK(fabsf(output[11] - output[12]) < 0.02f);
    CHECK(fabsf(output[12] - output[13]) < 0.02f);
    CHECK(diagnostics.calls == 1u);
    CHECK(diagnostics.solver_failures == 0u);
}

static void test_degraded_rotor_reallocation(void) {
    float input[AURORA_AVIONICS_INPUT_COUNT];
    float nominal[AURORA_AVIONICS_OUTPUT_COUNT];
    float degraded[AURORA_AVIONICS_OUTPUT_COUNT];
    hover_vector(input);
    CHECK(aurora_avionics_step(input, nominal, NULL));
    input[19] = 0.65f;
    CHECK(aurora_avionics_step(input, degraded, NULL));
    CHECK(degraded[12] > nominal[12]);
}

static void test_zero_quaternion_recovery(void) {
    float input[AURORA_AVIONICS_INPUT_COUNT];
    float output[AURORA_AVIONICS_OUTPUT_COUNT];
    size_t index;
    hover_vector(input);
    input[6] = 0.0f;
    CHECK(aurora_avionics_step(input, output, NULL));
    for (index = 0u; index < AURORA_AVIONICS_OUTPUT_COUNT; ++index) {
        CHECK(isfinite(output[index]));
    }
}

int main(void) {
    test_hover_symmetry();
    test_degraded_rotor_reallocation();
    test_zero_quaternion_recovery();
    puts("aurora_controller_tests: PASS");
    return EXIT_SUCCESS;
}

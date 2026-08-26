#ifndef AURORA_AVIONICS_H
#define AURORA_AVIONICS_H

#include <stdbool.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

#define AURORA_AVIONICS_INPUT_COUNT 25u
#define AURORA_AVIONICS_OUTPUT_COUNT 18u
#define AURORA_CONTROL_PERIOD_US 20000u

typedef struct {
    uint32_t calls;
    uint32_t solver_failures;
    float maximum_wrench_residual;
} aurora_avionics_diagnostics_t;

void aurora_avionics_reset(aurora_avionics_diagnostics_t *diagnostics);

bool aurora_avionics_step(
    const float input[AURORA_AVIONICS_INPUT_COUNT],
    float output[AURORA_AVIONICS_OUTPUT_COUNT],
    aurora_avionics_diagnostics_t *diagnostics);

#ifdef __cplusplus
}
#endif

#endif

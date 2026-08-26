#ifndef AURORA_STM32_PORT_H
#define AURORA_STM32_PORT_H

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

/* Implement these hooks in the STM32Cube-generated application. */
bool aurora_stm32_uart_read_byte(uint8_t *byte_out);
bool aurora_stm32_uart_write(const uint8_t *data, size_t length);
uint64_t aurora_stm32_monotonic_ns(void);
void aurora_stm32_delay_us(uint32_t delay_us);
void aurora_stm32_feed_watchdog(void);
uint32_t aurora_stm32_reset_cause(void);
uint32_t aurora_stm32_stack_high_water_bytes(void);

#endif

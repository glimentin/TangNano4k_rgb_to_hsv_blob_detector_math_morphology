
#include "gw1ns4c.h"
#include "uart.h"
#include <stdint.h>

#define BLOB_APB_BASE       0x40002400UL
#define BLOB_APB_WORDS      64U

//максимум 12 объектов
#define BLOB_MAX_OBJECTS    12U

//размер кадра
#define FRAME_WIDTH         160U
#define FRAME_HEIGHT        120U
#define FRAME_AREA          (FRAME_WIDTH * FRAME_HEIGHT)

#define PRINT_DELAY         6000000UL

/*
word 0 - количество объектов
для объекта n:
word 1 + n*5 - площадь
word 2 + n*5 - границы х
word 3 + n*5 - границы н
word 4 + n*5 - сумма к-т х
word 5 + n*5 - сумма к-т у
 */
static uint32_t blob_read_word(uint32_t index)
{
    volatile const uint32_t *result_memory =
        (volatile const uint32_t *)BLOB_APB_BASE;

    if (index >= BLOB_APB_WORDS) {
        return 0xFFFFFFFFUL;
    }

    return result_memory[index];
}

//====================================
static uint32_t clamp_percent(uint32_t value)
{
    if (value > 100U) {
        return 100U;
    }

    return value;
}

//====================================
static void uart_print_normalized(uint32_t value100)
{
    value100 = clamp_percent(value100);

    if (value100 >= 100U) {
        uart_puts(UART0, "1.00");
    } else {
        uart_putchar(UART0, '0');
        uart_putchar(UART0, '.');
        uart_putchar(
            UART0,
            (char)('0' + (value100 / 10U))
        );
        uart_putchar(
            UART0,
            (char)('0' + (value100 % 10U))
        );
    }
}

/*  расчёт центра х:
center_x = grav_x / mass
normalized_x = center_x / (FRAME_WIDTH - 1)
normalized_x_100 = grav_x * 100 / (mass * (FRAME_WIDTH - 1))
*/
static uint32_t normalize_center_x(uint32_t grav_x,
                                   uint32_t mass)
{
    uint32_t denominator;
    uint32_t result;

    if (mass == 0U) {
        return 0U;
    }

    denominator = mass * (FRAME_WIDTH - 1U);

    result = ((grav_x * 100U) + (denominator / 2U))
           / denominator;

    return clamp_percent(result);
}

//расчёт центра у.

static uint32_t normalize_center_y(uint32_t grav_y,
                                   uint32_t mass)
{
    uint32_t denominator;
    uint32_t result;

    if (mass == 0U) {
        return 0U;
    }

    denominator = mass * (FRAME_HEIGHT - 1U);

    result = ((grav_y * 100U) + (denominator / 2U))
           / denominator;

    return clamp_percent(result);
}
//normalized_area = mass / (FRAME_WIDTH * FRAME_HEIGHT)

static uint32_t normalize_area(uint32_t mass)
{
    uint32_t result;

    result = ((mass * 100U) + (FRAME_AREA / 2U))
           / FRAME_AREA;

    return clamp_percent(result);
}

//мок-пакет данных : normalized_x, normalized_y, normalized_area

static void print_target_packet(void)
{
    uint32_t count;
    uint32_t object;

    uint32_t largest_mass;
    uint32_t largest_grav_x;
    uint32_t largest_grav_y;

    uint32_t normalized_x;
    uint32_t normalized_y;
    uint32_t normalized_area;

    count = blob_read_word(0U);

//========================
    if (count == 0U || count > BLOB_MAX_OBJECTS) {
        uart_puts(UART0, "0.00, 0.00, 0.00\r\n");
        return;
    }

    largest_mass   = 0U;
    largest_grav_x = 0U;
    largest_grav_y = 0U;

//объект с наибольшей площадью
    for (object = 0U; object < count; object++) {
        uint32_t base;
        uint32_t mass;
        uint32_t grav_x;
        uint32_t grav_y;

        base = 1U + object * 5U;

        mass   = blob_read_word(base + 0U);
        grav_x = blob_read_word(base + 3U);
        grav_y = blob_read_word(base + 4U);

        if (mass > largest_mass) {
            largest_mass   = mass;
            largest_grav_x = grav_x;
            largest_grav_y = grav_y;
        }
    }

    if (largest_mass == 0U) {
        uart_puts(UART0, "0.00, 0.00, 0.00\r\n");
        return;
    }

    normalized_x =
        normalize_center_x(largest_grav_x, largest_mass);

    normalized_y =
        normalize_center_y(largest_grav_y, largest_mass);

    normalized_area =
        normalize_area(largest_mass);

    uart_print_normalized(normalized_x);
    uart_puts(UART0, ", ");

    uart_print_normalized(normalized_y);
    uart_puts(UART0, ", ");

    uart_print_normalized(normalized_area);
    uart_puts(UART0, "\r\n");
}

static void delay(volatile uint32_t cycles)
{
    while (cycles > 0U) {
        cycles--;
    }
}

int main(void)
{

// 60 000 000 / 115 200 ≈ 521.

    uart_init(UART0, 521);

//======================================
    delay(PRINT_DELAY);

    while (1) {
        print_target_packet();
        delay(PRINT_DELAY);
    }

    return 0;
}

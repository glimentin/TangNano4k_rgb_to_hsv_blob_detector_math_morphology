/*
 * GW1NSR-4C Cortex-M3: read blob result word through the internal SPI link
 * and print it on UART0.
 *
 * This program deliberately uses the SPI controller DIRECTIO register.  It
 * makes the SPI waveform explicit and is ideal for bringing up the link;
 * change to the SPI transfer engine only after this version works.
 *
 * Board interface implemented in src/soc_top.v:
 *     M3 SPI master -> spi_blob_regs (inside FPGA fabric)
 *     M3 UART0 TX   -> top-level pin uart_tx_m (CST: pin 13)
 */
#include <stdint.h>

#define REG32(addr) (*(volatile uint32_t *)(addr))

/* Hard MCU peripherals. APB1 clock is 12 MHz in this EMPU configuration. */
#define UART0_BASE       0x40004000u
#define UART_DATA         REG32(UART0_BASE + 0x00u)
#define UART_STATE        REG32(UART0_BASE + 0x04u)
#define UART_CTRL         REG32(UART0_BASE + 0x08u)
#define UART_BAUDDIV      REG32(UART0_BASE + 0x10u)
#define UART_TX_FULL       (1u << 0)

/* SPI-NOR controller, used here only as GPIO for MOSI/MISO/SCLK/NSS. */
#define SPI_BASE          0x40002200u
#define SPI_DIRECTIO      REG32(SPI_BASE + 0x14u)
#define SPI_DIRECT_ENABLE (1u << 24)
#define SPI_OE_MOSI       (1u << 18)
#define SPI_OE_SCLK       (1u << 17)
#define SPI_OE_NSS        (1u << 16)
#define SPI_MOSI          (1u << 10)
#define SPI_SCLK          (1u << 9)
#define SPI_NSS           (1u << 8) /* active low */
#define SPI_MISO_IN       (1u << 3)
#define SPI_OUTPUT_ENABLE (SPI_DIRECT_ENABLE | SPI_OE_MOSI | SPI_OE_SCLK | SPI_OE_NSS)

static void delay(void)
{
    volatile unsigned n;
    for (n = 0; n != 50u; ++n) __asm volatile ("nop");
}

static void uart_init(void)
{
    UART_CTRL = 0u;
    UART_BAUDDIV = 1250u;       /* 12,000,000 / 9,600 */
    UART_CTRL = 1u;             /* TX enable; 8-N-1 */
}

static void uart_putc(char c)
{
    while ((UART_STATE & UART_TX_FULL) != 0u) { }
    UART_DATA = (uint8_t)c;
}

static void uart_puts(const char *s)
{
    while (*s != '\0') uart_putc(*s++);
}

static void uart_hex32(uint32_t v)
{
    static const char hex[] = "0123456789ABCDEF";
    int bit;
    for (bit = 28; bit >= 0; bit -= 4) uart_putc(hex[(v >> bit) & 15u]);
}

/* SPI mode 0: idle SCLK=0, sample MISO at the rising edge, MSB first. */
static uint8_t spi_transfer(uint8_t tx)
{
    uint8_t rx = 0u;
    int bit;
    for (bit = 7; bit >= 0; --bit) {
        uint32_t level = SPI_OUTPUT_ENABLE | ((tx & (1u << bit)) ? SPI_MOSI : 0u);
        SPI_DIRECTIO = level;              /* SCLK low, put MOSI in place */
        delay();
        SPI_DIRECTIO = level | SPI_SCLK;   /* rising edge */
        delay();
        rx = (uint8_t)((rx << 1) | ((SPI_DIRECTIO & SPI_MISO_IN) ? 1u : 0u));
        SPI_DIRECTIO = level;              /* falling edge */
        delay();
    }
    return rx;
}

static uint32_t blob_read_word(uint8_t word_address)
{
    uint8_t rx[9];
    unsigned i;

    /* Keep MOSI/SCLK low and deassert NSS before a new frame. */
    SPI_DIRECTIO = SPI_OUTPUT_ENABLE | SPI_NSS;
    delay();
    SPI_DIRECTIO = SPI_OUTPUT_ENABLE;      /* NSS low */

    rx[0] = spi_transfer(0x03u);           /* read command */
    rx[1] = spi_transfer(0x00u);           /* address[23:16] */
    rx[2] = spi_transfer(0x00u);           /* address[15:8] */
    rx[3] = spi_transfer(word_address);    /* address[2:0] */
    for (i = 4; i < 9; ++i) rx[i] = spi_transfer(0x00u);

    SPI_DIRECTIO = SPI_OUTPUT_ENABLE | SPI_NSS;

    /* The slave needs one dummy byte after the 3-byte address. */
    return ((uint32_t)rx[5] << 24) | ((uint32_t)rx[6] << 16) |
           ((uint32_t)rx[7] << 8) | rx[8];
}

int main(void)
{
    uint32_t count, mass, x_bounds, y_bounds, gx, gy;

    uart_init();
    uart_puts("\r\nblob/SPI bring-up\r\n");

    for (;;) {
        /* Address map is defined by blob_detector.v and spi_blob_reg.v. */
        count    = blob_read_word(0u);
        mass     = blob_read_word(1u);
        x_bounds = blob_read_word(2u);
        y_bounds = blob_read_word(3u);
        gx       = blob_read_word(4u);
        gy       = blob_read_word(5u);

        uart_puts("n=");    uart_hex32(count);
        uart_puts(" mass=");uart_hex32(mass);
        uart_puts(" x=");  uart_hex32(x_bounds);
        uart_puts(" y=");  uart_hex32(y_bounds);
        uart_puts(" gx="); uart_hex32(gx);
        uart_puts(" gy="); uart_hex32(gy);
        uart_puts("\r\n");

        /* Slow enough to read comfortably in a serial monitor. */
        for (volatile uint32_t n = 0; n < 500000u; ++n) { }
    }
}

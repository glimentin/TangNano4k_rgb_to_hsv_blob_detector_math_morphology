# Cortex-M3 -> SPI -> blob detector: first UART check

`blob_uart_demo.c` is the first bring-up program for the hard Cortex-M3 in
GW1NSR-4C. It reads six words from the FPGA fabric over the *internal* SPI
connections already instantiated in `src/soc_top.v`, then sends a line through
UART0.

## What is already connected in HDL

The active chain is:

`video_top.v` -> `soc_top.v` -> `blob_detector.v` -> `spi_blob_reg.v` -> `Gowin_EMPU_Top`.

`Mojo-Hexapod/src/avr_interface.v` was used as the model for the SPI slave:
its `spi_slave` takes a byte serial stream and supplies a byte serial stream.
The present `spi_blob_regs` is a simpler read-only register window.

The UART route is `Gowin_EMPU_Top.uart0_txd` -> `uart_tx_m` -> package pin 13
(`src/dk_video.cst`). Connect this pin to a 3.3-V USB-UART adapter **RX** and
connect grounds. Do not use a 5-V UART adapter.

## Register protocol

SPI is mode 0, MSB first. The Cortex is the master and the FPGA is the slave.
One word transaction is 9 bytes with NSS held low:

`03 00 00 AA 00 00 00 00 00`

`AA` is the word address, only bits `[2:0]` are used. The first dummy byte
absorbs the synchronous BSRAM read; received bytes 5..8 form the 32-bit word,
big-endian.

| address | meaning |
|---:|---|
| 0 | number of objects in the completed frame |
| 1 | mass of object 0 |
| 2 | object 0 X bounds: `[23:16]=max_x`, `[7:0]=min_x` |
| 3 | object 0 Y bounds: `[22:16]=max_y`, `[6:0]=min_y` |
| 4 | object 0 gravity-x accumulator |
| 5 | object 0 gravity-y accumulator |

This is intentionally a **one-object bring-up map**. The current result RAM
has 8 words and its address in `soc_top.v` is `det_addr[2:0]`. It works for
word 0 and object 0 (words 1..5), but it cannot hold a full list of objects:
object 1 aliases/wraps the RAM. Do not interpret multiple-object data until
the result RAM and address path are widened.

## Build and load software

1. Open **Gowin MCU Designer** and create/import a Cortex-M3 project for
   `GW1NSR-4C`. Select the same configuration as
   `src/gowin_empu/gowin_empu.ipc`: UART0 and SPI enabled, 2-KiB SRAM.
2. Add `blob_uart_demo.c` as the application source. Use the generated EMPU
   startup/system files (do not copy a startup file from an STM32 project).
   The source uses direct volatile register access, so no vendor driver is
   required.
3. Build the ELF and program it into the MCU flash using the MCU Designer flow.
   The FPGA bitstream alone does not contain this C program.
4. In Gowin EDA, make sure all of these files remain enabled in
   `camera_hdmi.gprj`: `soc_top.v`, `spi_blob_reg.v`, `spi_slave.v`,
   `result_ram/result_ram.v`, and `gowin_empu/gowin_empu.v`. Build/program the
   FPGA configuration too.
5. Open the COM port of the USB-UART adapter at **9600 baud, 8 data bits, no
   parity, 1 stop bit**. Reset the board. Expected first line:

   ```text
   blob/SPI bring-up
   n=00000000 mass=... x=... y=... gx=... gy=...
   ```

At first `n=0` is valid: it means no object met `MIN_SIZE` in the processed
frame. Place a sufficiently large target that passes the HSV threshold.

## Debug order if it does not print

1. Check UART only: temporarily make `main()` print a fixed string in a loop.
2. Confirm `uart_tx_m` is still constrained to pin 13 and UART adapter ground
   is common with the board.
3. With an ILA/logic analyser inspect internal `m3_nss`, `m3_sclk`,
   `m3_mosi`, `m3_miso`. NSS must go low for each 9-byte transfer.
4. Check `det_write_strobe`, `det_addr`, and `det_wdata`; addresses 0..5
   should occur after a frame completes.
5. Only after the one-object path works, widen `result_addr`, the generated
   `result_ram` IP, and the SPI address register before adding a `for` loop for
   objects 1..N.

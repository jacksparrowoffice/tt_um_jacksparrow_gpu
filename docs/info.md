## How it works

This project implements a 130 nm SIMT and Tensor GPU core in Tiny Tapeout's 24-pin interface. The host microcontroller sends 24-bit command packets over SPI (`ui_in[0]` = `spi_sclk`, `ui_in[1]` = `spi_mosi`, `ui_in[2]` = active-low `spi_cs_n`). Each packet contains a 4-bit opcode, 2 reserved bits, a 2-bit destination register, and two 8-bit operands. `uo_out[0]` returns SPI data; the remaining dedicated outputs expose the busy flag, lane mask, and low accumulator bits. `uio_out` exposes the accumulator's upper byte.

## How to test

Apply a 10 MHz clock to `clk`, assert `rst_n` low for 5 cycles, release `rst_n` high, and stream SPI command packets on `spi_sclk`, `spi_mosi`, and `spi_cs_n`.

## External hardware

Optional external SPI host (such as the Tiny Tapeout RP2040/RP2350 demo board microcontroller) to send GPU command packets over SPI.

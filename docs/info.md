## How it works

This project implements a 130 nm SIMT and Tensor GPU core (`GPU130nmTop`) wrapped inside Tiny Tapeout's 24-pin interface. The host microcontroller sends instructions and tensor operands over SPI (`ui_in[0]` = `spi_sclk`, `ui_in[1]` = `spi_mosi`, `ui_in[2]` = `spi_cs_n`) and reads results back via `uo_out[0]` (`spi_miso`).

## How to test

Apply a 25 MHz clock to `clk`, assert `rst_n` low for 5 cycles, release `rst_n` high, and stream SPI command packets on `spi_sclk`, `spi_mosi`, and `spi_cs_n`.

## External hardware

Optional external SPI host (such as the Tiny Tapeout RP2040/RP2350 demo board microcontroller) to send GPU command packets over SPI.

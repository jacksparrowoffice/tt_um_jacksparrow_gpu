<!---

This file is used to generate your project datasheet. Please fill in the information below and delete any unused
sections.

You can also include images in this folder and reference them in the markdown. Each image must be less than
512 kb in size, and the combined size of all images must be less than 1 MB.
-->

## How it works

The core accepts two 4-bit operands on `ui_in`: `ui_in[3:0]` is A and
`ui_in[7:4]` is B. The low two bits of `uio_in` select an operation:

| Opcode | Operation |
| --- | --- |
| `00` | SIMT add: A + B |
| `01` | SIMT XOR: A XOR B |
| `10` | Tensor multiply-accumulate: add A × B to the 8-bit accumulator |
| `11` | Clear the tensor accumulator and result |

Operations update on the rising clock edge while `ena` is high. `rst_n` is an
active-low synchronous reset. For tensor MAC, `uo_out` shows the accumulator
value from before the current multiply-accumulate, and `uio_out` shows the
updated accumulator. The core is configured for a 50 MHz clock in the
130 nm SkyWater process.

## How to test

Drive the operands and opcode, assert `ena`, and clock the core. For example,
with A = 5 and B = 3, opcode `00` produces 8, opcode `01` produces 6, and
opcode `10` adds 15 to the tensor accumulator. Opcode `11` clears the
accumulator. The cocotb test covers these operations, accumulation, and the
disabled-cycle hold behavior.

## External hardware

No external hardware is required.

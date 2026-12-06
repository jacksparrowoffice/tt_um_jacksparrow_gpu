# SPDX-FileCopyrightText: © 2024 Tiny Tapeout
# SPDX-License-Identifier: Apache-2.0

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles, FallingEdge, RisingEdge, Timer


async def apply_cycle(dut, ui_in, uio_in, ena=1):
    await FallingEdge(dut.clk)
    dut.ui_in.value = ui_in
    dut.uio_in.value = uio_in
    dut.ena.value = ena
    await RisingEdge(dut.clk)
    await Timer(2, unit="ns")  # Allow gate-level cell delays to settle.


@cocotb.test()
async def test_project(dut):
    clock = Clock(dut.clk, 10, unit="ns")
    cocotb.start_soon(clock.start())

    dut.ena.value = 1
    dut.ui_in.value = 0
    dut.uio_in.value = 0
    dut.rst_n.value = 0
    await ClockCycles(dut.clk, 2)
    await FallingEdge(dut.clk)
    dut.rst_n.value = 1

    # A=5, B=3: SIMT add and XOR.
    await apply_cycle(dut, 0x35, 0b00)
    assert int(dut.uo_out.value) == 8

    await apply_cycle(dut, 0x35, 0b01)
    assert int(dut.uo_out.value) == 6

    # Tensor MAC returns the previous accumulator on uo_out.
    await apply_cycle(dut, 0x35, 0b10)
    assert int(dut.uo_out.value) == 0
    assert int(dut.uio_out.value) == 15

    await apply_cycle(dut, 0x35, 0b10)
    assert int(dut.uo_out.value) == 15
    assert int(dut.uio_out.value) == 30

    # Disabled cycles hold both registered outputs.
    await apply_cycle(dut, 0x35, 0b11, ena=0)
    assert int(dut.uo_out.value) == 15
    assert int(dut.uio_out.value) == 30

    await apply_cycle(dut, 0x35, 0b11)
    assert int(dut.uo_out.value) == 0
    assert int(dut.uio_out.value) == 0

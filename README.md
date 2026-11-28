# 32-bit AXI4 Full RAM Controller (Verilog)

A 32-bit AXI4 slave that controls a small on-chip RAM. It has independent write (AW, W, B) and read (AR, R) channels, VALID/READY handshaking, 4-beat bursts and byte-level writes using `WSTRB`. Written in Verilog and simulated in Xilinx Vivado.

## Features

- Independent write and read channels (AW, W, B, AR, R)
- VALID/READY handshaking on every channel
- Fixed 4-beat incrementing bursts (address advances by 4 bytes per beat)
- Byte-enable writes with `WSTRB`
- `WLAST` / `RLAST` burst termination
- Always responds `OKAY` (`2'b00`) on `BRESP` / `RRESP`
- Parameterised address and data width

## Design overview

| Item | Value |
|---|---|
| Top module | `main` |
| Data width | 32 bits (`DATA_WIDTH`) |
| Address width | 8 bits (`ADDR_WIDTH`) |
| Memory | 64 words x 32 bits (256 bytes), word-addressed (`addr >> 2`) |
| Burst length | 4 beats (fixed) |

**Write FSM:** `WR_IDLE` -> `WR_DATA` -> `WR_RESP`
- `WR_IDLE`: `AWREADY` is high. When `AWVALID && AWREADY`, the address is latched and `WREADY` goes high.
- `WR_DATA`: each accepted beat writes the enabled bytes to memory and advances the address. On `WLAST` (or the fourth beat), `WREADY` drops and `BVALID` is raised.
- `WR_RESP`: waits for `BREADY`, then returns to idle.

**Read FSM:** `RD_IDLE` -> `RD_DATA`
- `RD_IDLE`: `ARREADY` is high. When `AR` is accepted, the first word is loaded and `RVALID` goes high.
- `RD_DATA`: each accepted beat loads the next word. `RLAST` is high on the fourth beat, after which the FSM returns to idle.

## Files

| File | Description |
|---|---|
| `main.v` | AXI4 RAM controller (design) |
| `Testbench.v` | Testbench: one 4-beat write burst, then a 4-beat read burst |
| `docs/waveform.png` | Simulation waveform (see below) |

## Simulation

Tested in Xilinx Vivado.

1. Create a project and add `main.v` under **Design Sources**.
2. Add `Testbench.v` under **Simulation Sources** and set `TB` as the top module.
3. Run **Simulation -> Run Behavioral Simulation**, then `run all` in the Tcl console.

The testbench writes `11111111`, `22222222`, `33333333`, `44444444` to address `0x10`, reads the same address back, and the read data matches the written data.

## Waveform

![Write burst then read burst](docs/waveform.png)

Write burst (address accepted, four data beats with `WLAST`, `BVALID`/`BREADY` response), followed by a read burst returning the same four words with `RLAST` on the fourth.

## Limitations

- Burst length is fixed at 4 beats. `AWLEN`, `AWSIZE`, `AWBURST` and the read equivalents are not implemented.
- No transaction IDs (`AWID`, `BID`, `ARID`, `RID`), so no out-of-order or interleaved transactions.
- Responses are always `OKAY`. There is no `SLVERR`/`DECERR` handling for out-of-range addresses.
- Address and write data are not accepted at the same time. The slave waits for the address first.
- Verified by waveform inspection with a directed testbench, not by a randomised or self-checking one.

## Possible improvements

- Configurable burst length using `AWLEN` / `ARLEN`
- Self-checking testbench with automatic pass/fail
- Error responses for invalid addresses
- Transaction ID support

## Tools

Verilog HDL, Xilinx Vivado 2025.2

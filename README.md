# UART Transmitter and Receiver Design & Verification using Verilog/SystemVerilog

## Overview

This project implements a Universal Asynchronous Receiver-Transmitter (UART) using Verilog RTL and SystemVerilog testbenches.

The project covers both UART Transmitter (TX) and UART Receiver (RX) designs. The transmitter converts parallel data into a serial bit stream, while the receiver detects and reconstructs incoming serial data into parallel form.

The objective of this project is to understand UART communication, RTL design, finite state machines, baud-rate generation, sequential logic, and functional verification.

## Project Features

### UART Transmitter (TX)

- Configurable clock frequency and baud rate.
- Baud-rate generator for serial data transmission.
- FSM-based transmission control.
- Parallel-to-serial data conversion.
- LSB-first data transmission.
- Start bit and stop bit generation.
- Bit counter for tracking transmitted data bits.

### UART Receiver (RX)

- Two-flip-flop synchronizer for asynchronous RX input.
- Falling-edge-based start bit detection.
- Half-bit timing for start-bit validation.
- Baud-rate generator with half-bit and full-bit timing.
- FSM-based reception control.
- Serial-to-parallel data conversion.
- 8-bit data reception, LSB first.
- Optional parity checking (even parity implementation).

## UART Frame Format

The UART frame follows the standard asynchronous serial communication format.

| Field | Description |
|---|---|
| Idle | Logic HIGH |
| Start Bit | Logic LOW |
| Data Bits | 8 bits, LSB first |
| Parity Bit | Optional |
| Stop Bit | Logic HIGH |

**Current configuration:** 9600 baud, 50 MHz clock, 8 data bits, no parity for the initial verification tests, and one stop bit.

## Design Architecture

### Transmitter Architecture

The TX design consists of the following modules:

| Module | Function |
|---|---|
| `baud_gen` | Generates baud-rate timing |
| `shift_reg` | Shifts parallel data into serial format |
| `bit_counter` | Tracks transmitted bits |
| `uart_tx_fsm` | Controls transmission sequence |
| `top` | Integrates the transmitter modules |

### Receiver Architecture

The RX design consists of the following modules:

| Module | Function |
|---|---|
| `synchronizer` | Synchronizes asynchronous RX input |
| `start_bit_detector` | Detects the falling edge of the start bit |
| `baud_gen` | Generates half-bit and full-bit timing |
| `uart_fsm` | Controls the reception sequence |
| `bit_counter` | Tracks received data bits |
| `shift_reg` | Converts serial data into parallel data |
| `parity_checker` | Checks received parity |
| `uart_rx_top` | Integrates the receiver modules |

## Simulation Configuration

| Parameter | Value |
|---|---:|
| Clock Frequency | 50 MHz |
| Clock Period | 20 ns |
| Baud Rate | 9600 |
| Baud Divider | 5208 |
| Bit Period | 104.16 µs |
| Data Width | 8 bits |
| Data Order | LSB First |

## Verification

SystemVerilog testbenches are used for functional verification. The TX and RX testbenches are maintained separately.

### TX Verification

The transmitter was verified using the following data patterns:

| Test Case | Input Data | Result |
|---|---|---|
| 1 | `8'hA5` | PASS |
| 2 | `8'h5A` | PASS |
| 3 | `8'h3C` | PASS |
| 4 | `8'hF0` | PASS |
| 5 | `8'h55` | PASS |

**TX Verification Summary:**
- Total Tests: 5
- Passed: 5
- Failed: 0

The testbench checks start-bit generation, LSB-first data transmission, and stop-bit generation.

### RX Verification

The receiver testbench is designed to verify:

- Start-bit detection.
- Start-bit validation.
- LSB-first data reception.
- 8-bit parallel data reconstruction.
- `data_valid` generation.
- Received data comparison against expected data.

The planned test patterns are `A5`, `5A`, `3C`, `F0`, and `55`.

**RX functional verification is currently in progress.**

## Tools Used

- Verilog HDL
- SystemVerilog
- QuestaSim 2025.2
- EDA Playground
- EPWave / VCD waveform viewer

## How to Run the Simulation

Compile the RTL and testbench files using QuestaSim.

### TX Simulation

```bash
vlib work
vlog -sv uart_tx_design.sv uart_tx_tb.sv
vsim -c uart_tx_tb -do "run -all; quit"
```

### RX Simulation

```bash
vlib work
vlog -sv uart_rx_design.sv uart_rx_tb.sv
vsim -c uart_rx_tb -do "run -all; quit"
```

Waveform files can be generated using `$dumpfile` and `$dumpvars` in the testbenches.

## Learning Outcomes

Through this project, I worked on:

- Understanding UART serial communication.
- Designing baud-rate generators.
- Implementing FSM-based RTL architectures.
- Understanding synchronous sequential logic.
- Implementing serial-to-parallel and parallel-to-serial conversion.
- Handling asynchronous input synchronization.
- Developing SystemVerilog testbenches.
- Performing functional checks using scoreboards.
- Debugging RTL behaviour using simulation logs and waveforms.

## Future Improvements

- Complete RX functional verification.
- Implement TX-RX loopback verification.
- Verify parity-enabled communication.
- Add framing-error detection.
- Add reset and invalid-frame test scenarios.
- Improve parameterization for different baud rates and data widths.
- Add SystemVerilog assertions and functional coverage.

## Author

**Ankush Pandey**

B.Tech | VLSI Design & Verification Enthusiast


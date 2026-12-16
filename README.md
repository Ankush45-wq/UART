# UART Transmitter and Receiver Design & Verification using Verilog/SystemVerilog

## Overview

This project implements a UART (Universal Asynchronous Receiver-Transmitter) using Verilog RTL and SystemVerilog testbenches.

The project includes a UART Transmitter (TX), UART Receiver (RX), and an integrated TX-RX loopback architecture. The transmitter converts parallel data into a serial bit stream, while the receiver detects and reconstructs incoming serial data into parallel form.

The TX and RX modules were functionally verified, and successful end-to-end communication was demonstrated through loopback verification using QuestaSim 2025.2.

The objective of this project is to understand UART communication, RTL design, finite state machines, baud-rate generation, sequential logic, and functional verification.

## Project Features

### UART Transmitter (TX)

- Configurable clock frequency and baud rate.
- Baud-rate generator for serial data transmission.
- FSM-based transmission control.
- Parallel-to-serial data conversion.
- LSB-first data transmission.
- Start-bit and stop-bit generation.
- Bit counter for tracking transmitted data bits.

### UART Receiver (RX)

- Two-flip-flop synchronizer for asynchronous RX input.
- Falling-edge-based start-bit detection.
- Half-bit timing for start-bit validation.
- Baud-rate generator with half-bit and full-bit timing.
- FSM-based reception control.
- Serial-to-parallel data conversion.
- 8-bit data reception, LSB first.
- Optional even-parity checking logic.

### TX-RX Loopback Integration

- Integrated UART transmitter and receiver.
- Direct connection between TX serial output and RX serial input.
- Shared clock and reset.
- End-to-end data transmission and reception verification.
- Self-checking SystemVerilog testbench.
- Received data compared against the transmitted data.

## UART Frame Format

The UART frame follows the standard asynchronous serial communication format.

| Field | Description |
|---|---|
| Idle | Logic HIGH |
| Start Bit | Logic LOW |
| Data Bits | 8 bits, LSB first |
| Parity Bit | Optional |
| Stop Bit | Logic HIGH |

**Current configuration:** 9600 baud, 50 MHz clock, 8 data bits, no parity for the verified loopback tests, and one stop bit.

## Design Architecture

### Transmitter Architecture

| Module | Function |
|---|---|
| `tx_baud_gen` | Generates baud-rate timing |
| `tx_shift_reg` | Converts parallel data into serial format |
| `tx_bit_counter` | Tracks transmitted data bits |
| `uart_tx_fsm` | Controls the transmission sequence |
| `uart_tx_top` | Integrates the transmitter modules |

### Receiver Architecture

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

### Loopback Architecture

The loopback top module integrates the transmitter and receiver.

```text
             Parallel Data
                  |
                  v
          +---------------+
          |  UART TX      |
          |  Transmitter  |
          +---------------+
                  |
                  | Serial Data
                  v
             Serial Line
                  |
                  v
          +---------------+
          |  UART RX      |
          |  Receiver     |
          +---------------+
                  |
                  v
           Received Data
                  |
                  v
          Data Verification
```

The TX serial output is directly connected to the RX serial input through an internal signal. This allows end-to-end verification without requiring an external UART device.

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
| Parity | Disabled in loopback tests |
| Stop Bits | 1 |

## Verification

SystemVerilog testbenches are used for functional verification. TX and RX can be tested independently, and the integrated design is verified through loopback testing.

### 1. TX Verification

The transmitter was verified using the following data patterns.

| Test Case | Input Data | Result |
|---|---|---|
| 1 | `8'hA5` | PASS |
| 2 | `8'h5A` | PASS |
| 3 | `8'h3C` | PASS |
| 4 | `8'hF0` | PASS |
| 5 | `8'h55` | PASS |

**TX Verification Summary**

- Total Tests: 5
- Passed: 5
- Failed: 0

The testbench checks start-bit generation, LSB-first data transmission, and stop-bit generation.

### 2. RX Verification

The receiver functionality is verified as part of the integrated loopback simulation.

The verification checks:

- Start-bit detection.
- Start-bit validation.
- LSB-first data reception.
- 8-bit parallel data reconstruction.
- `data_valid` signal generation.
- Received data comparison against the expected transmitted data.

### 3. TX-RX Loopback Verification

The integrated loopback testbench verifies the complete transmission and reception path.

**Test Scenarios**

| Test Case | TX Input | RX Output | Result |
|---|---|---|---|
| 1 | `8'hA5` | `8'hA5` | PASS |
| 2 | `8'h5A` | `8'h5A` | PASS |
| 3 | `8'h3C` | `8'h3C` | PASS |
| 4 | `8'hF0` | `8'hF0` | PASS |
| 5 | `8'h55` | `8'h55` | PASS |

**Loopback Verification Summary**

| Metric | Result |
|---|---:|
| Total Tests | 5 |
| Passed | 5 |
| Failed | 0 |
| Simulation Errors | 0 |
| Final Status | ALL TESTS PASSED |

The simulation confirmed that the receiver successfully reconstructed all five transmitted data patterns.

## Simulation Results

The integrated TX-RX loopback design was successfully simulated using QuestaSim 2025.2.

```text
UART TX-RX LOOPBACK TEST STARTED

TX DATA = 0xa5
[PASS] LOOPBACK SUCCESS!
TX Data = 0xa5
RX Data = 0xa5

TX DATA = 0x5a
[PASS] LOOPBACK SUCCESS!
TX Data = 0x5a
RX Data = 0x5a

TX DATA = 0x3c
[PASS] LOOPBACK SUCCESS!
TX Data = 0x3c
RX Data = 0x3c

TX DATA = 0xf0
[PASS] LOOPBACK SUCCESS!
TX Data = 0xf0
RX Data = 0xf0

TX DATA = 0x55
[PASS] LOOPBACK SUCCESS!
TX Data = 0x55
RX Data = 0x55

LOOPBACK TEST SUMMARY
TOTAL PASS = 5
TOTAL FAIL = 0

FINAL RESULT: ALL TESTS PASSED
```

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

### TX-RX Loopback Simulation

```bash
vlib work
vlog -sv design.sv testbench.sv
vsim -c tb_uart_loopback -do "run -all; quit"
```

*Note: Use the actual filenames and top-module names present in your project directory.*

Waveform files can be generated using `$dumpfile` and `$dumpvars` in the testbenches. Waveforms can be inspected using EPWave or a compatible waveform viewer.

## Learning Outcomes

Through this project, I gained practical experience in:

- Understanding UART serial communication.
- Designing configurable baud-rate generators.
- Implementing FSM-based RTL architectures.
- Understanding synchronous sequential logic.
- Implementing parallel-to-serial and serial-to-parallel conversion.
- Handling asynchronous input synchronization.
- Developing self-checking SystemVerilog testbenches.
- Verifying TX and RX functionality independently.
- Integrating transmitter and receiver modules.
- Performing end-to-end loopback verification.
- Debugging RTL behaviour using simulation logs and waveforms.

## Future Improvements

- Verify parity-enabled communication.
- Implement and verify framing-error detection.
- Add reset-during-transmission test scenarios.
- Verify invalid start-bit and stop-bit conditions.
- Add back-to-back and randomized data testing.
- Improve parameterization for different baud rates and data widths.
- Add SystemVerilog Assertions (SVA).
- Add functional coverage for improved verification completeness.

**Ankush Pandey**

B.Tech | VLSI Design & Verification Enthusiast

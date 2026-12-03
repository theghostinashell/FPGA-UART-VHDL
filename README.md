# FPGA UART Transceiver in VHDL

A parameterized UART transceiver designed in VHDL, verified
using self-checking testbenches, and synthesized, placed,
and routed for an Artix-7 FPGA using AMD Vivado.

## Project Highlights

- 372 passing functional tests across two VHDL testbenches
- Exhaustive verification of all 256 possible byte values
- 100 reproducible pseudorandom test cases
- Framing error detection and false-start rejection
- Two-stage asynchronous input synchronization
- 58 LUTs and 58 flip-flops after implementation
- +5.929 ns post-route setup slack at 100 MHz
- 100% routing completion with zero routing errors

## Tools and Technologies

- VHDL
- AMD Vivado Design Suite 2026.2
- Vivado Simulator (XSim)
- Xilinx Artix-7 FPGA
- Xilinx Design Constraints (XDC)
- Tcl
- Visual Studio Code
- Git/GitHub

## Design Specifications

| Parameter | Value |
|---|---|
| Target FPGA | xc7a35tcpg236-1 |
| System Clock | 100 MHz |
| Nominal Baud Rate | 115200 |
| Data Width | 8 bits |
| Start Bits | 1 |
| Stop Bits | 1 |
| Parity | None |
| UART Format | 8N1 |
| Bit Order | LSB First |
| Clock Cycles per Bit | 868 |
| Bit Duration | 8.68 us |
| Frame Duration | 86.8 us |

## System Architecture

```mermaid
flowchart LR
    A[8-bit TX Data] --> TX[UART Transmitter]
    TX --> B[Serial TX Output]
    C[Serial RX Input] --> RX[UART Receiver]
    RX --> D[8-bit RX Data]
    RX --> E[Data Valid]
    RX --> F[Framing Error]
    G[100 MHz Clock] --> TX
    G --> RX
    B -. Testbench Loopback .-> C
```

The design consists of independent transmitter and receiver
modules integrated through a hierarchical top-level entity.

Clock frequency and baud rate are configurable through
VHDL generics.

### UART Transmitter

- Four-state finite state machine
- Parallel-to-serial data conversion
- Configurable baud-rate counter
- Internal data register
- Start and stop bit generation
- Transmission busy status
- Synchronous reset

### UART Receiver

- Four-state finite state machine
- Serial-to-parallel data conversion
- Two-stage flip-flop synchronizer
- Mid-bit sampling
- Start and stop bit validation
- Framing error detection
- Data-valid output
- Synchronous reset

### Finite State Machine

```mermaid
stateDiagram-v2
    [*] --> IDLE
    IDLE --> START_BIT
    START_BIT --> DATA_BITS
    DATA_BITS --> DATA_BITS
    DATA_BITS --> STOP_BIT
    STOP_BIT --> IDLE
```

Simplified normal-frame processing sequence used by
the transmitter and receiver. The receiver also rejects
invalid start bits and detects invalid stop bits.

## Functional Verification

Two self-checking VHDL testbenches were developed using
assertions, expected-data comparisons, timeouts, and
automated test reporting.

| Test Category | Passed |
|---|---:|
| Standalone transmitter tests | 6 |
| Directed loopback tests | 6 |
| Exhaustive byte tests | 256 |
| Pseudorandom tests | 100 |
| Independent receiver stimulus | 1 |
| Framing error detection | 1 |
| False-start rejection | 1 |
| Reset and recovery | 1 |
| **Total** | **372** |

All implemented test cases passed in Vivado XSim.

Pseudorandom testing uses fixed seeds to ensure
reproducible results.

### Transmitter Simulation

![UART Transmitter Simulation](docs/uart_tx_simulation_pass.png)

### Receiver and Transceiver Simulation

![UART Receiver Simulation](docs/uart_rx_simulation.png)

## FPGA Resource Utilization

| Resource | Post-Synthesis | Post-Route |
|---|---:|---:|
| LUTs | 59 | 58 |
| Flip-Flops | 58 | 58 |
| Logic Slices | - | 20 |
| Block RAM | 0 | 0 |
| DSP Blocks | 0 | 0 |
| I/O Blocks | 24 | 24 |

Post-route utilization:

- LUTs: 0.28%
- Flip-flops: 0.14%
- Logic slices: 0.25%

[View utilization report](reports/post_implementation_utilization.txt)

## Static Timing Analysis

A 10 ns system clock constraint was applied through XDC.

| Timing Metric | Post-Synthesis | Post-Route |
|---|---:|---:|
| Worst Setup Slack | +6.351 ns | +5.929 ns |
| Worst Hold Slack | +0.045 ns | +0.131 ns |
| Total Negative Slack | 0 ns | 0 ns |
| Total Hold Slack | 0 ns | 0 ns |
| Setup Failing Endpoints | 0 | 0 |
| Hold Failing Endpoints | 0 | 0 |

All specified internal timing constraints were met
at the target clock frequency of 100 MHz.

The post-route critical setup path had a data path
delay of 3.806 ns across three logic levels.

[View timing report](reports/post_implementation_timing.txt)

## FPGA Implementation

Vivado successfully completed synthesis, optimization,
placement, and routing.

| Routing Metric | Result |
|---|---:|
| Total Logical Nets | 165 |
| Internally Routed Nets | 62 |
| Routable Nets | 103 |
| Fully Routed Nets | 103 |
| Routing Errors | 0 |

## Repository Structure

```text
FPGA-UART-VHDL/
|-- rtl/
|   |-- uart_tx.vhd
|   |-- uart_rx.vhd
|   |-- uart_top.vhd
|-- tb/
|   |-- uart_tb.vhd
|   |-- uart_transceiver_tb.vhd
|-- constraints/
|   |-- uart.xdc
|-- docs/
|-- reports/
|-- .gitignore
|-- README.md
```

## Reproducing the Results

1. Clone this repository.
2. Open AMD Vivado and create an RTL project.
3. Select the xc7a35tcpg236-1 FPGA.
4. Add the VHDL files from rtl/ as design sources.
5. Set uart_top as the design top.
6. Add the VHDL files from tb/ as simulation sources.
7. Add constraints/uart.xdc as a constraint source.
8. Set uart_tb as simulation top.
9. Run behavioral simulation for 1 ms.
10. Set uart_transceiver_tb as simulation top.
11. Run behavioral simulation for 40 ms.
12. Run synthesis and implementation.
13. Generate utilization and timing reports.

## Scope and Limitations

This project was developed and verified virtually.
No physical FPGA programming or laboratory hardware
testing was performed.

Board-specific pin assignments, I/O standards,
configuration voltages, and external I/O timing
constraints were intentionally left unspecified.

The reported timing results apply to constrained
internal timing paths.

The CDC report contains no listed inter-clock crossings.
The asynchronous receiver input uses a two-stage
synchronizer, but physical metastability reliability
has not been measured.

Alternative clock and baud-rate configurations have
not yet been verified.

## Future Improvements

- Physical FPGA board validation
- Configurable parity and stop bits
- Transmitter and receiver FIFOs
- Baud-rate mismatch tolerance testing
- Simultaneous independent TX and RX verification
- Additional clock and baud-rate configurations

## Author

Rohan Mehta

Electrical Engineering | Florida Atlantic University

Personal FPGA and Digital Hardware Design Project

December 2026

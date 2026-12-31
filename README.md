# 32-bit-ALU-and-Datapath
Simulation-based 32-bit ALU and datapath design using SystemVerilog, with automated verification and waveform analysis.

## Project Overview
A simulation-based digital design project implementing a 32-bit Arithmetic Logic Unit (ALU) and subsequently developing an ALU-based datapath using SystemVerilog.
The project focuses on RTL design and functional verification.

## ALU Features

The initial ALU supports 13 operations:

- Arithmetic: ADD, SUB
- Logical: AND, OR, XOR, NAND, NOR, NOT
- Shifting: SLL, SRL, SRA
- Comparison: SLT, SLTU

### Status Flags

- Zero (Z)
- Negative (N)
- Carry (C)
- Overflow (V)

## Tools and Technologies

- SystemVerilog
- Icarus Verilog
- EDA Playground
- EPWave

## Verification

The ALU has been tested using a self-checking testbench.

Current progress:
- 17 directed functional tests passed.
- 10 boundary-value tests passed.
- Randomised verification: In progress.

## Project Roadmap

- [x] Initial 32-bit ALU implementation
- [x] Self-checking testbench
- [x] Boundary-value verification
- [x] Randomised verification
- [x] Register file implementation
- [x] Datapath construction
- [x] Control unit integration
- [x] System-level verification

## Project Scope

This is a simulation-only RTL design project. No FPGA hardware implementation is planned. Also, an important limitation is that the current datapath uses testbench hierarchical access to preload registers and doesn't yet support external write data or immediate operands.

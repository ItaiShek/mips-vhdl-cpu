# mips-vhdl-cpu

A 5-stage pipelined MIPS processor in VHDL, and a Windows assembler that loads programs into it over USB-UART (FT232) and shows the register values that come back.

This started as my B.Sc. final project in Electrical and Electronic Engineering (2022), developed with Matan B., who co-authored the project report. In 2026 I rewrote the assembler in C++, fixed bugs in the HDL and added simulation tests.

![MIPS Assembler](docs/screenshot.png)

## Repository layout

```
assembler/   Windows GUI assembler (C++17, Win32, CMake), command-line assembler, tests
hdl/         VHDL sources and Quartus project for the DE2-115 board
hdl/sim/     GHDL testbench, test programs and scenarios
```

## The CPU

- Classic 5-stage pipeline (IF, ID, EX, MEM, WB) with forwarding, load-use stall and branch flush
- Instructions: `add` `sub` `and` `or` `nor` `slt` `addi` `beq` `lw` `sw` `nop`
- 64-word instruction memory (up to 58 instructions, the assembler appends 5 NOPs and an end marker), 256-byte data memory
- Programs are loaded over UART at 9600 baud, 8N1. When the program ends, the CPU sends all 32 registers back.
- Target board: Terasic DE2-115 (Cyclone IV E `EP4CE115F29C7`)

| Board I/O | Function            |
| --------- | ------------------- |
| `GPIO[0]` | UART RX (from PC)   |
| `GPIO[1]` | UART TX (to PC)     |
| `KEY[3]`  | Reset               |
| `LEDR[0]` | Program loaded      |
| `LEDR[1]` | CPU running         |

Connect the FT232 TX to `GPIO[0]`, RX to `GPIO[1]`, and GND to GND. Use a 3.3 V FT232 module.

Loading a new program resets the CPU, so there's no need to press `KEY[3]` between runs.

## The assembler

Write the program in the Main tab, pick the COM port from the Port menu and burn it. The Assembled tab shows the machine code, and the register panel shows the values the CPU sends back.

Syntax:

```asm
# comments start with #
        addi $t0, $zero, 10
        addi $t1, $zero, 0x1
loop:   sub  $t0, $t0, $t1
        sw   $t0, 4($zero)
        beq  $t0, $zero, done
        beq  $zero, $zero, loop
done:   lw   $t2, 4($zero)
```

Immediates can be decimal or hex, positive or negative. `beq` takes a label or a numeric offset. Instructions the CPU doesn't implement are reported as errors.

There's also a command-line version, used by the tests:

```
mipsasm [--image] [-o out.txt] program.asm
```

## Building

Requirements: Visual Studio 2022 (MSVC) and CMake 3.20 or newer.

```
cmake -S assembler -B assembler/build
cmake --build assembler/build --config Release
ctest --test-dir assembler/build -C Release
```

## Simulation

`run.ps1` assembles the programs in `hdl/sim/programs` with `mipsasm`, and the testbench loads them into the simulated CPU over its UART, runs them and checks the registers. It needs [GHDL](https://github.com/ghdl/ghdl) on the PATH (tested with 6.1.0) and the assembler built in Release.

```
powershell -ExecutionPolicy Bypass -File hdl\sim\run.ps1
```

## FPGA

Open `hdl/MIPS.qpf` in Quartus Prime Lite (the project was made with 20.1.1), compile, and program the board.

## License

MIT, see [LICENSE](LICENSE).

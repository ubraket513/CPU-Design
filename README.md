# CPU-Design
This project contains the design of the 5-stages pipelined CPU based on MIPS instruction set architecture, written in Verilog HDL


## Abstract
In this project, I implemented the design of the 5 stages pipelined CPU based on MIPS instruction set architecture, using the Xilinx design package for FPGAs. In addition to previous labs, I added another feature of the processor where it detects data hazards and resolves them by pipeline stalls and full forwarding.

## Introduction
The processor uses pipelining technique to execute a set of instructions much faster. Our processor, with 5-stage pipelined CPU, can execute at most 5 instructions at a time. This is done by saving temporary results in each pipeline stage into corresponding pipeline registers and use those stored data when the instruction moves to the next stage. Our processor has mainly 5 stages: Instruction Fetch (IF), Instruction Decode (ID), Execution (EXE), Memory Access (MEM), and Write Back (WB). The program counter register (pc) serves as the first pipeline register, and other 4 registers are named IF/ID, ID/EXE, EXE/MEM, and MEM/WB as shown in Figure 1.

For example, suppose that we have a sequence of instructions A – B – C – D, to be executed sequentially, and instruction A first goes through the IF stage. As soon as A finishes IF stage, the output from ID stage is stored in IF/ID register and the next instruction B enters the IF stage. Since we lose information from resetting/reusing the component, pipeline registers are required to hold information produced in previous cycle and feed it to the next stage. Similarly, if A is in MEM stage, B is in EXE, C is in ID, and D is in IF stage respectively. An instruction exits the CPU Datapath as it finishes the WB stage. This way, the CPU can execute 5 instructions at a single clock cycle. Under ideal conditions and with a large number of instructions, our CPU is approximately 5 times faster than a single cycled CPU. This is an advantage by parallelism.

In addition to pipelining, the designed processor also supports hazard detection, pipeline stalls, and full forwarding. When there are dependencies between several instructions where next instruction uses data before it is ready from previous instruction, there exists a data hazard. In this case, CPU needs to wait for previous instruction to complete its data read/write procedure by using result as soon as it is computed or stalling the pipeline. In our implementation, data hazards are resolved by additional input/output signals from the control unit and two multiplexors (fqaMux, fqbMux), as shown in Figure 2 schematics.

There are 3 types of data hazards.

### I. EX hazard
EX hazard happens when the destination register of the previous instruction is equal to either rs or rt of current instruction in ID stage. In this case, we forward from the output of ALU to the input of ALU to resolve this hazard, setting fwda and fwdb signal to 1.

### II. MEM hazard
MEM hazard happens when the destination register of the second previous instruction is equal to either rs or rt of current instruction in ID stage. In this case, we forward from the MEM/WB register to the input of ALU to resolve this hazard, setting fwda and fwdb signal to 2.

### III. lw-use hazard
lw-use hazard happens when the previous instruction is load word(lw) and its destination register (rt) is equal to either rs or rt of current instruction in ID stage. In this case, pipeline stall is necessary. Hence, we stall 1 time and forward from the output of memory to the input of ALU to resolve this hazard, setting fwda or fwdb signal to 3.

Given a stall signal from the control unit, pipeline stall is implemented by prohibiting the updates of the program counter and the content of IF/ID pipeline register and cancelling the first instruction. This stall signal becomes true only if either one of source registers, rs or rt, of an instruction right after the load word instruction is equivalent to the destination register rt of lw instruction.
If the processor needs to stall, the control unit sets the write enable signal (wpcir) to 0 to prevent the updates of pc and IF/ID Reg. Also, it sets all wreg, m2reg, wmem signals to 0 to prevent the instruction from updating the states of the registers and memory.
This forwarding architecture along with hazard detection is beneficial in terms of performance because the CPU does not have to wait until the data is finally ready at WB stage. Instead, it can use data in subsequent instructions as soon as it is available. This way, a CPU have a smaller number of stalls and finish the same number of instructions in fewer number of clock cycles even if the program has a lot of dependencies in between instructions.

## Verification
The processor is tested with the following MIPS program. The simulation checks the final register values against the expected results below.

| # | Instruction | Hazard exercised | Expected result |
|---|---|---|---|
| 1 | `lw $9, 4($1)` | – | `$9 = 0x10000011` |
| 2 | `add $8, $8, $9` | lw-use (1 stall, forward from memory) | `$8 = 0x70000077` |
| 3 | `sub $4, $9, $8` | EX hazard on `$8` | `$4 = 0x9fffff9a` |
| 4 | `or $5, $8, $9` | MEM hazard on `$8` | `$5 = 0x70000077` |
| 5 | `xor $6, $8, $9` | – | `$6 = 0x60000066` |
| 6 | `and $7, $8, $9` | – | `$7 = 0x10000011` |

The test also checks that the register file initializes `$11 = 0x90000099` and `$31 = 0`.

This is one short program, so it covers only the hazard cases above. Branches, jumps and `sw` are not tested.

## Project Layout
- `Final_Project.srcs/sources_1/new/datapath.v` – CPU design (all modules)
- `Final_Project.srcs/sim_1/new/testbench.v` – clock-only testbench used by Vivado
- `sim/sim_top.v` – simulation wrapper: waveform dump, per-cycle trace, register checks
- `sim/cpu.gtkw` – GTKWave signal layout, grouped by pipeline stage
- `Makefile` – open-source simulation and lint commands
- `Final_Project.srcs/utils_1/imports/Final_Project/bitstream_set.tcl` – pre-bitstream hook (downgrades unconstrained-I/O DRC checks to warnings)
- `Final_Project.xpr` – Vivado 2019.1 project (target part `xc7z020clg484-3`)

## Running the Simulation
Requires [OSS CAD Suite](https://github.com/YosysHQ/oss-cad-suite-build) (Icarus Verilog, Verilator, GTKWave) on your `PATH`.

```
make sim    # compile, run, and check results (writes sim/build/cpu.vcd)
make wave   # open the waveform in GTKWave
make lint   # Verilator lint
```

To build in Vivado, open `Final_Project.xpr` and run synthesis, implementation and bitstream generation. Vivado output folders (`Final_Project.runs/`, `.sim/`, `.cache/`, …) are not tracked in git.

## Changes Since the Original Submission
- Fixed the immediate sign extension (`{16{imm[15]}}`). The old code did not sign-extend negative offsets.
- Fixed register file initialization so that `$11` keeps its value and `$31` is set.
- Added default values to the control unit, ALU and forwarding muxes so that synthesis does not infer latches. Unsupported instructions now act as NOPs.
- Pipeline control registers now start at 0, so the pipeline starts empty. This replaces an `initial` on `wpcir` that only worked because of simulator event order.
- Instruction and data memories take a 6-bit word address (64 words each).
- The design is now lint-clean in Verilator and Icarus Verilog.

## Known Limitations
- There is no reset input. Start-up state comes from `initial` values, which Vivado supports for FPGA flip-flops.
- No timing constraints (`.xdc`) are included, so the maximum clock frequency has not been measured.
- No bitstream is included. Generate one in Vivado (see above).

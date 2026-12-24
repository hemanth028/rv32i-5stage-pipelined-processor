<div align="center">

<img src="https://riscv.org/wp-content/uploads/2020/06/riscv-color.svg" alt="RISC-V Logo" width="220" />

<br><br>

<img src="https://img.shields.io/badge/RISC--V-RV32I-blue?style=for-the-badge&logo=riscv&logoColor=white" />
<img src="https://img.shields.io/badge/HDL-Verilog-orange?style=for-the-badge" />
<img src="https://img.shields.io/badge/Verification-SystemVerilog%20UVM-purple?style=for-the-badge" />
<img src="https://img.shields.io/badge/Simulator-QuestaSim%2010.7c-red?style=for-the-badge" />
<img src="https://img.shields.io/badge/Pipeline-5--Stage-green?style=for-the-badge" />

# RV32I 5-Stage Pipelined RISC-V Processor

**A 32-bit pipelined RISC-V processor in Verilog, verified with a UVM testbench**

</div>

---

## Overview

This is my 5-stage RV32I processor (IF → ID → EX → MEM → WB). It handles hazards with forwarding, load-use stalls and flushing. I also built a UVM testbench for it, which compares the processor against a simple reference model.

## Pipeline

| Stage | What it does |
|---|---|
| IF | PC update, instruction memory read |
| ID | Register read, immediate generation, control decode |
| EX | ALU, branch decision, jump target, forwarding muxes |
| MEM | Byte, halfword and word loads and stores |
| WB | Writes ALU result, load data or PC+4 to the register file |

## Instructions Implemented

- R-type: `ADD SUB AND OR XOR SLL SRL SRA SLT SLTU`
- I-type: `ADDI ANDI ORI XORI SLTI SLTIU SLLI SRLI SRAI`
- Loads and stores: `LB LH LW LBU LHU SB SH SW`
- Branches and jumps: `BEQ BNE BLT BGE BLTU BGEU JAL JALR`
- Upper immediate: `LUI AUIPC`


### Tests

| Test | Purpose |
|---|---|
| `test_alu` | Random ALU, `LUI` and `AUIPC` instructions |
| `test_mem` | Random loads and stores |
| `test_branch` | Random branches and jumps |
| `test_rand` | Mix of all instructions with few registers, to force hazards |
| `test_lb` | Directed: sign extension of `LB` |
| `test_sub` | Directed: `SUB` with two non-zero operands |

---

## Coverage Results

<img width="1705" height="823" alt="Coverage summary" src="https://github.com/user-attachments/assets/65c45a82-10f6-453f-ad8e-7b9501a8858e" />


### Exclusions

I went through every missed item in the report. My testbench only generates legal instructions, so these can never be hit. I excluded them in `exclude.do`, with a comment for each.

| What I excluded | Why |
|---|---|
| Decoder `default` and final `else` branches | Reached only by an illegal opcode or `funct3`/`funct7` |
| Decoder `funct3`/`funct7` condition terms | Need an illegal encoding to toggle |
| Decoder `PCSrc` expression | The `Zero` input is tied to 0 and the branch decision is made in EX |
| ALU `default` | The decoder sends no other ALU code for legal instructions |
| Data memory store `default` | There is no legal store of that size |
| Instruction memory out-of-range fetch | Test programs never reach 1024 words |

Five of these branches still show as missed even after the exclusions.

Excluding them does **not** mean illegal instructions are verified. I haven't checked that yet.

---

## Mutation Testing

To check whether my testbench can really catch problems, I added six bugs to the RTL using `` `ifdef ``. The clean design passes and all six bugs were caught (seed 100).

| Bug I added | Caught by |
|---|---|
| No forwarding from MEM to operand A | `test_alu`, `test_rand` |
| No load-use stall | `test_mem`, `test_rand` |
| `SUB` performs addition | `test_alu`, `test_rand`, `test_sub` |
| No register writeback bypass | `test_alu`, `test_mem`, `test_rand` |
| `LB` without sign extension | `test_lb` |
| No flush on a taken branch | `test_branch`, `test_rand` |

At first my random tests missed two of them. For `SUB`, the second operand was always zero, so I changed the sequence to reload registers often. For `LB`, I had to write a directed test.

---

## Design Bugs Found and Fixed

I fixed these before building the UVM testbench. They came up during code review, compilation and small directed tests.

- Missing `StallF` and `Branch` ports, and signals used before declaration
- Register read returned the old value during writeback
- `x0` could be overwritten
- `AUIPC` did not add the PC
- `BLTU` and `BGEU` compared as signed
- Byte and halfword loads and stores did not work
- Data memory had the wrong width and addressing

---

## How to Run

Keep the design files in `src/` and the testbench files in `verf/`, then run these from `verf/`:

```
python regress.py
vsim -c -viewcov all.ucdb -do exclude.do
python bugs.py
```

---

## Known Limitations

- Illegal instructions are not checked.
- Loads, stores and `JALR` use `x0` as the base register, so forwarding into an address is not tested.
- Only aligned memory accesses, within 512 bytes of data memory.
- Branches and jumps go forward only, so loops are not tested.
- Register and memory contents are initialised by the testbench.

## Future Work

- Illegal instruction check: make the decoder ignore invalid encodings, and add a test to confirm that nothing gets written
- Fix the other limitations listed above
- Branch prediction, RV32M, caches and a bus interface

## References

- Sarah Harris and David Harris, *Digital Design and Computer Architecture: RISC-V Edition*
- [The RISC-V Instruction Set Manual](https://riscv.org/technical/specifications/)

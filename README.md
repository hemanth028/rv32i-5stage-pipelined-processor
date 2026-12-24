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

A 5-stage (IF → ID → EX → MEM → WB) RV32I processor with data forwarding, load-use stalling and pipeline flushing, together with a UVM environment that checks it against a reference model.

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

`FENCE`, `ECALL` and `EBREAK` are not implemented.

## Hazard Handling

- **Forwarding:** from the EX/MEM and MEM/WB stages to both ALU operands. The register file also bypasses a value being written back.
- **Load-use:** one-cycle stall of IF and ID, with a bubble inserted into EX.
- **Control:** branches and jumps are resolved in EX, and the two younger instructions are flushed.

---

## Verification Environment

| Component | Role |
|---|---|
| Transaction | One instruction, with constraints and an encoder |
| Sequences | Constrained-random and directed programs |
| Driver | Loads the program during reset, then releases reset |
| Monitor | Captures register and memory writes |
| Scoreboard | Reference model that compares every write in order |
| Coverage | Instruction types and hazard paths |
| Assertions | 10 properties for stall, flush, forwarding and PC alignment |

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

<!-- add coverage screenshot here -->
![Coverage summary](images/coverage_summary.png)

| Coverage type | Before exclusions | After exclusions |
|---|---|---|
| Functional (covergroups) | 100% | 100% |
| Assertions | 100% | 100% |
| Statements | 95.12% | 100% |
| Branches | 95.03% | 96.40% |
| Expressions | 84.61% | 100% |
| Conditions | 80.55% | 100% |
| **Total** | **92.55%** | **99.40%** |

### Exclusions

Every code coverage item missed before exclusions was reviewed in the report. None can be reached with the legal instructions this testbench generates. The exclusions are in `exclude.do`, each with a comment.

| Excluded item | Justification |
|---|---|
| Decoder `default` and final `else` branches | Reached only by an illegal opcode or `funct3`/`funct7` |
| Decoder `funct3`/`funct7` condition terms | Need an illegal encoding to toggle |
| Decoder `PCSrc` expression | The `Zero` input is tied to 0 and the branch decision is made in EX |
| ALU `default` | The decoder sends no other ALU code for legal instructions |
| Data memory store `default` | There is no legal store of that size |
| Instruction memory out-of-range fetch | Test programs never reach 1024 words |

Five branches from this reviewed list are still counted as missed in the report after exclusions.

Excluding these items does **not** mean that illegal instruction behaviour is verified. It is listed under limitations.

---

## Mutation Testing

Six bugs were injected into the RTL with `` `ifdef `` to check that the testbench detects them. The clean design passes, and all six bugs were detected (seed 100).

| Injected bug | Detected by |
|---|---|
| No forwarding from MEM to operand A | `test_alu`, `test_rand` |
| No load-use stall | `test_mem`, `test_rand` |
| `SUB` performs addition | `test_alu`, `test_rand`, `test_sub` |
| No register writeback bypass | `test_alu`, `test_mem`, `test_rand` |
| `LB` without sign extension | `test_lb` |
| No flush on a taken branch | `test_branch`, `test_rand` |

The random tests first missed two of these. `SUB` was missed because its second operand was always zero, which was fixed by reloading registers during the sequence. `LB` needed a directed test.

---

## Design Bugs Found and Fixed

These were found by code review, compilation and directed probe tests before the UVM environment was built.

- Missing `StallF` and `Branch` ports, and signals used before declaration
- Register read returned the old value during writeback
- `x0` could be overwritten
- `AUIPC` did not add the PC
- `BLTU` and `BGEU` compared as signed
- Byte and halfword loads and stores did not work
- Data memory had the wrong width and addressing

---

## How to Run

Expected layout: design files in `src/`, testbench files in `verf/`. Run from `verf/`:

```
python regress.py
vsim -c -viewcov all.ucdb -do exclude.do
python bugs.py
```

---

## Known Limitations

- Illegal instructions are not verified.
- Loads, stores and `JALR` use `x0` as the base register, so forwarding into an address is not tested.
- Only aligned memory accesses, within 512 bytes of data memory.
- Branches and jumps go forward only, so loops are not tested.
- Register and memory contents are initialised by the testbench.

## Future Work

- Remove the limitations above
- Branch prediction, RV32M, caches and a bus interface

## References

- Sarah Harris and David Harris, *Digital Design and Computer Architecture: RISC-V Edition*
- [The RISC-V Instruction Set Manual](https://riscv.org/technical/specifications/)

# RV32I Single-Cycle Processor

A Verilog RTL implementation of a 32-bit single-cycle processor based on the RISC-V RV32I instruction-set architecture. The project focuses on processor architecture, RTL design, instruction execution, functional verification, simulation automation and logic synthesis.

---

## Table of Contents

1. [Objective](#1-objective)
2. [Scope of Design](#2-scope-of-design)
3. [Design Under Test (DUT)](#3-design-under-test-dut)
4. [Processor Architecture](#4-processor-architecture)
5. [Verification Environment](#5-verification-environment)
6. [Test Scenarios](#6-test-scenarios)
7. [Simulation and Regression](#7-simulation-and-regression)
8. [Simulation Results](#8-simulation-results)
9. [RTL Synthesis](#9-rtl-synthesis)
10. [Architectural Limitations](#10-architectural-limitations)
11. [Simulation and Synthesis Tools](#11-simulation-and-synthesis-tools)
12. [Repository Structure](#12-repository-structure)
13. [References](#13-references)
14. [Acknowledgements](#14-acknowledgements)

---

## 1. Objective

The objective of this project is to design and implement a 32-bit single-cycle processor based on the RISC-V RV32I instruction-set architecture using Verilog HDL.

The processor is developed using a modular RTL approach, integrating the fundamental components required for instruction fetching, decoding, execution, register operations, memory access and control flow.

The project also involves functional verification using dedicated testbenches in QuestaSim and RTL synthesis using Yosys.

---

## 2. Scope of Design

The following aspects are implemented and explored:

- 32-bit RISC-V processor architecture
- Single-cycle execution model
- In-order instruction execution
- Modular RTL implementation
- Arithmetic and logical operations
- Immediate generation
- Register file operations
- Instruction memory
- Data memory
- Instruction execution and datapath integration
- Instruction-level functional verification
- Simulation regression automation
- RTL synthesis and netlist generation

### Architectural Scope

- Single-cycle processor architecture
- Instruction execution within the implemented datapath
- No pipelined execution stages
- No pipeline hazard management
- No cache implementation
- No ASIC physical implementation or timing sign-off

---

## 3. Design Under Test (DUT)

The DUT is a modular 32-bit single-cycle processor based on the RV32I architecture.

### Processor Architecture Diagram

![RV32I Processor Architecture](Processor_Architecture.png)

### Schematic 

<img width="1188" height="438" alt="schematic" src="https://github.com/user-attachments/assets/01788edb-f14f-41de-a894-f84a15104d51" />

### RTL Modules

| Module | Description |
|---|---|
| `alu.v` | Implements arithmetic and logical operations |
| `imm_gen.v` | Generates immediate values from instruction fields |
| `register_file.v` | Implements register storage and access |
| `instruction_memory.v` | Instruction storage and instruction retrieval |
| `data_memory.v` | Implements data memory operations |
| `data_path.v` | Integrates processor datapath components |
| `top.v` | Top-level processor integration |

### RTL Directory Structure

```text
rtl/
├── alu.v
├── data_memory.v
├── data_path.v
├── imm_gen.v
├── instruction_memory.v
├── register_file.v
└── top.v
```

---

## 4. Processor Architecture

The processor is designed using a single-cycle execution model in which the implemented instruction processing logic is integrated into the processor datapath.

The RTL is partitioned into modular components to support functional development, simulation, debugging and synthesis.

### Core Components

- **Arithmetic and Logic Unit (ALU)** – Performs arithmetic and logical operations.
- **Immediate Generator** – Extracts and generates immediate values from instruction encodings.
- **Register File** – Provides register storage and register access.
- **Instruction Memory** – Supplies instructions to the processor.
- **Data Memory** – Supports processor data memory operations.
- **Datapath** – Integrates instruction execution and datapath functionality.
- **Top-Level Module** – Integrates the processor RTL components.

---

## 5. Verification Environment

The verification environment consists of individual Verilog testbenches targeting RTL components, instruction categories and processor-level functionality.

The testbenches are used to evaluate implemented functionality and observe processor behavior during simulation.

### Verification Components

- ALU testbench
- Immediate generator testbench
- Register file testbench
- Instruction-specific testbenches
- Memory operation testbenches
- Processor architectural testbench
- Top-level testbench

### Testbench Directory

```text
testbench/
├── alu_tb.v
├── b_type_tb.v
├── control_fetch_instruction.v
├── fence_instruction_tb.v
├── hint_instruction_tb.v
├── i_type_tb.v
├── illegal_instruction_tb.v
├── imm_gen_tb.v
├── instruction_fetch_exception_tb.v
├── j_u_type.v
├── jalr_tb.v
├── load_and_store_tb.v
├── load_extension_tb.v
├── memory_boundary_tb.v
├── memory_exception_tb.v
├── r_type_tb.v
├── register_file_tb.v
├── rv32i_architecture_tb.v
├── slti_sltu_tb.v
├── system_instruction_tb.v
└── top_tb.v
```

---

## 6. Test Scenarios

The verification suite includes testbenches targeting the following functional categories.

| Test ID | Verification Scenario |
|---|---|
| TC_01 | ALU functional verification |
| TC_02 | Immediate generator verification |
| TC_03 | Register file verification |
| TC_04 | R-type instruction verification |
| TC_05 | I-type instruction verification |
| TC_06 | Branch instruction verification |
| TC_07 | J-type and U-type instruction verification |
| TC_08 | JALR instruction verification |
| TC_09 | Load and Store operation verification |
| TC_10 | Load extension verification |
| TC_11 | Memory boundary scenarios |
| TC_12 | Memory exception scenarios |
| TC_13 | Illegal instruction scenarios |
| TC_14 | System instruction scenarios |
| TC_15 | Instruction fetch exception scenarios |
| TC_16 | FENCE instruction scenarios |
| TC_17 | SLTI and SLTU instruction verification |
| TC_18 | HINT instruction scenarios |
| TC_19 | Integrated RV32I architectural testbench |
| TC_20 | Top-level processor testbench |

---

## 7. Simulation and Regression

The processor is simulated using QuestaSim 10.7c.

A Tcl-based regression script is provided to automate RTL compilation, testbench compilation, individual test execution and result classification.

### Regression Features

- RTL compilation
- Testbench compilation
- Testbench module validation
- Individual testbench execution
- Simulation log generation
- PASS, FAIL and INCONCLUSIVE result classification
- Consolidated regression summary

### Regression Script

```text
simulation/
└── run_regression.do
```

### Running the Regression

Run the regression from the project root directory in QuestaSim:

```tcl
do simulation/run_regression.do
```

The regression script compiles the configured RTL and testbenches and executes the individual testbench simulations.

Individual testbench logs and the consolidated regression summary are generated by the script.

---

## 8. Simulation Results

Simulation logs and archived regression results are preserved in the repository.

### Results Directory

```text
results/
└── simulation/
    ├── previous_regression_summary.txt
    ├── regression.log
    └── reports/
```

The archived results include individual testbench logs, compilation logs and regression summary information from the recorded simulation run.

These reports serve as the verification evidence for the simulation runs preserved in the repository.

---

## 9. RTL Synthesis

RTL synthesis was performed using Yosys to elaborate and synthesize the processor design.

The synthesis process generates netlist representations and a synthesis log for further structural analysis.

### Synthesis Artifacts

| Artifact | Description |
|---|---|
| `riscv32i_synth.v` | Synthesized Verilog netlist |
| `riscv32i_synth.json` | JSON representation of the synthesized design |
| `synthesis.log` | Synthesis log |

### Synthesis Directory

```text
synthesis/
├── netlist/
│   ├── riscv32i_synth.v
│   └── riscv32i_synth.json
└── reports/
    └── synthesis.log
```

The synthesis artifacts provide insight into the synthesized RTL structure, logic representation and design hierarchy.

> **Note:** The synthesis results are logic synthesis outputs and do not represent ASIC physical implementation, timing sign-off or fabrication results.

---

## 10. Architectural Limitations

The current implementation focuses on a single-cycle processor architecture.

The following are outside the scope of this implementation:

- Pipelined processor architecture
- Pipeline hazard detection and resolution
- Forwarding and bypassing
- Cache implementation
- Branch prediction
- Physical ASIC implementation
- Timing sign-off
- Physical-design optimization

This implementation provides a foundation for further exploration of processor architecture, pipelining, performance optimization and hardware design.

---

## 11. Simulation and Synthesis Tools

| Tool | Purpose |
|---|---|
| Verilog HDL | RTL design and testbench development |
| QuestaSim 10.7c | Simulation and verification |
| Yosys | RTL synthesis |
| Git | Version control |

---

## 12. Repository Structure

```text
RISCV_SINGLE_CYCLE_PROCESSOR/
│
├── rtl/
│   ├── alu.v
│   ├── data_memory.v
│   ├── data_path.v
│   ├── imm_gen.v
│   ├── instruction_memory.v
│   ├── register_file.v
│   └── top.v
│
├── testbench/
│   ├── alu_tb.v
│   ├── b_type_tb.v
│   ├── control_fetch_instruction.v
│   ├── fence_instruction_tb.v
│   ├── hint_instruction_tb.v
│   ├── i_type_tb.v
│   ├── illegal_instruction_tb.v
│   ├── imm_gen_tb.v
│   ├── instruction_fetch_exception_tb.v
│   ├── j_u_type.v
│   ├── jalr_tb.v
│   ├── load_and_store_tb.v
│   ├── load_extension_tb.v
│   ├── memory_boundary_tb.v
│   ├── memory_exception_tb.v
│   ├── r_type_tb.v
│   ├── register_file_tb.v
│   ├── rv32i_architecture_tb.v
│   ├── slti_sltu_tb.v
│   ├── system_instruction_tb.v
│   └── top_tb.v
│
├── simulation/
│   └── run_regression.do
│
├── results/
│   └── simulation/
│       ├── previous_regression_summary.txt
│       ├── regression.log
│       └── reports/
│
├── synthesis/
│   ├── netlist/
│   │   ├── riscv32i_synth.v
│   │   └── riscv32i_synth.json
│   └── reports/
│       └── synthesis.log
│
├── Processor_Architecture.png
└── README.md
```

---

## 13. References

- [RISC-V International](https://riscv.org/)
- [RISC-V ISA Unprivileged Specifications](https://docs.riscv.org/reference/isa/v20260120/unpriv/unpriv-index.html)
- [Yosys Open Synthesis Suite](https://yosyshq.readthedocs.io/)
- QuestaSim – HDL Simulation and Verification
- Windows Subsystem for Linux (WSL)

---

## 14. Acknowledgements

This project was developed as part of my learning and practical exploration of processor architecture, RTL design, functional verification and synthesis.

- [RISC-V International](https://riscv.org/)
- [RISC-V ISA Unprivileged Specifications](https://docs.riscv.org/reference/isa/v20260120/unpriv/unpriv-index.html)

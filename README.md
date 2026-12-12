# RISCV-VHDL

A 5-stage pipelined (IF / ID / EX / MEM / WB) **RV32IM** RISC-V core, written in
**VHDL-2008** and simulated with **GHDL** + **GTKWave**, targeting an
open-source ASIC flow.

The project starts from scratch, using the author's old university project
[MyDLX](https://github.com/sandrosalvato94/MyDLX) (DLX, Politecnico di Torino)
as a reference: same idea of a pipelined datapath with forwarding and branch
prediction, but with the RISC-V ISA, modern VHDL and automated tests.

## Status

| Block                          | Status        |
|--------------------------------|---------------|
| `rv_pkg` (ISA constants)       | 📝 draft      |
| ALU                            | ⏳ to be redesigned |
| Register file                  | ⏳            |
| Immediate generator            | ⏳            |
| Decoder / control unit         | ⏳            |
| Instruction / data memories    | ⏳            |
| 5-stage pipeline               | ⏳            |
| Forwarding + hazard detection  | ⏳            |
| M unit (mul/div)               | ⏳            |
| Branch prediction              | ⏳            |

Getting started: [docs/guida.md](docs/guida.md) (in Italian) is the reference
guide to the concepts, tools and design decisions of the project.
Roadmap: [docs/architecture.md](docs/architecture.md).

## Repository layout

```
rtl/pkg/     shared packages (ISA constants, types)
rtl/core/    core blocks (pipeline stages and their sub-blocks)
rtl/mem/     instruction/data memory models for simulation
tb/unit/     self-checking testbenches for individual blocks
tb/system/   full-core testbenches running real programs
sim/         simulation script (run.ps1) and source list (sources.f)
programs/    test programs (asm / C) and .hex memory images
tools/       helper scripts (e.g. ELF -> .hex conversion)
docs/        documentation
```

## Requirements

- [GHDL](https://github.com/ghdl/ghdl) ≥ 4 (tested with 6.0.0):
  ```powershell
  winget install ghdl.ghdl.ucrt64.mcode
  ```
- GTKWave (optional, for waveforms), Python 3 and the GNU RISC-V toolchain
  (`riscv-none-elf-gcc`) will be needed in later steps.

## Simulation

From the repository root, in PowerShell:

```powershell
.\sim\run.ps1                    # compile everything and run all testbenches
.\sim\run.ps1 -Tb tb_name        # run a single testbench
.\sim\run.ps1 -Tb tb_name -Wave  # also dump sim\build\tb_name.ghw for GTKWave
```

Every testbench is self-checking: it prints `PASS` or stops with an error, and
the script exits with a non-zero code if any test fails. To add a file, list it
in `sim/sources.f` in compilation order; testbenches matching
`tb/**/tb_*.vhd` are discovered automatically.

## Development workflow

GitFlow: `main` holds tagged releases only, `develop` is the integration
branch, work happens on `feature/*` branches merged into `develop` with
`git merge --no-ff`; `release/*` and `hotfix/*` branches are used when needed.
Commit messages are written in English.

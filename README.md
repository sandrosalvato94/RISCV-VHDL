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
| `gates_lib` (N-input logic gates) | ✅ done + exhaustive testbench |
| `base_lib` (flip-flops, muxes, decoder, comparator, adders) | ✅ done + testbenches |
| `rv_pkg` (ISA constants)       | 📝 draft      |
| ALU                            | ⏳ to be redesigned |
| Register file                  | ⏳            |
| Immediate generator            | ⏳            |
| Decoder / control unit         | ⏳            |
| Instruction / data memories    | ⏳            |
| 5-stage pipeline               | ⏳            |
| Forwarding + hazard detection  | ⏳            |
| M unit (mul/div)               | ⏳            |
| Branch prediction (BTB)        | ⏳            |
| L1 caches (instruction + data) | ⏳            |

Getting started: [docs/guida.md](docs/guida.md) (in Italian) is the reference
guide to the concepts, tools and design decisions of the project.
Roadmap: [docs/architecture.md](docs/architecture.md).

## Repository layout

```
rtl/lib/     reusable building-block libraries (gates -> gates_lib, base -> base_lib)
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
in `sim/sources.f` in compilation order as `<library> <path>` (e.g.
`gates_lib rtl/lib/gates/and_n.vhd`, `work rtl/pkg/rv_pkg.vhd`); testbenches
matching `tb/**/tb_*.vhd` are discovered automatically.

## RTL schematic (Quartus RTL Viewer)

With Quartus II installed (tested with 13.0 SP1 Web Edition), one command
builds a project for any RTL entity, runs Analysis & Elaboration and opens the
Quartus GUI; then use *Tools > Netlist Viewers > RTL Viewer*:

```powershell
.\tools\quartus\rtl_view.ps1 -Top nand_n -N 5            # entity + generic N
.\tools\quartus\rtl_view.ps1 -Top xor_n -N 12 -NoGui     # elaborate only
```

Sources and libraries come from `sim/sources.f` (testbenches excluded); the
project is generated in `sim/build/quartus/` and is not versioned. Quartus is
found through `QUARTUS_ROOTDIR` (set by its installer) or `-QuartusRoot`.

## gates_lib

Library of N-input, 1-output logic gates, each built as a pyramid (binary tree)
of 2-input gates: `and_n`, `or_n`, `xor_n`, `nand_n`, `nor_n`, `xnor_n`
(generic `N`, ports `a_i(N-1 downto 0)` and `y_o`). An N-input pyramid uses
N-1 two-input gates on clog2(N) levels; NAND/NOR/XNOR are the AND/OR/XOR
pyramid followed by an inverter. Leaf primitives: `gate_and2`, `gate_or2`,
`gate_xor2`, `gate_inv` (the `gate_` prefix avoids clashes with vendor
primitive names such as Quartus `AND2`, `OR2`, `INV`).
Use it with `library gates_lib;` and `entity gates_lib.and_n generic map (N => ...)`.

## base_lib

Basic components built structurally on top of `gates_lib`, in `rtl/lib/base/`:

| Entity | Function |
|---|---|
| `ff_d` | D flip-flop: asynchronous active-low reset, synchronous clear, enable, generic `RST_VAL` |
| `reg_n` | N-bit register made of `ff_d` (`en_i = 0` stalls, `clr_i = 1` flushes) |
| `rst_sync` | Reset synchronizer: asynchronous assertion, synchronous release |
| `mux2`, `mux2_n` | 2-to-1 multiplexer, 1 bit and N bits |
| `mux_n` | M-to-1 multiplexer of N-bit words (pyramid of `mux2_n`) |
| `decoder_n` | N-to-2^N one-hot decoder with enable |
| `eq_n` | N-bit equality comparator |
| `half_adder`, `full_adder` | 1-bit adders |
| `rca_n` | N-bit ripple-carry adder with carry in and carry out |

`ff_d` is the only behavioral entity: clock edge and reset style are decided there
(it is not called `dff` because that is a Quartus primitive name).
Its reset must never be driven by combinational logic: use the synchronous clear.

## Development workflow

GitFlow: `main` holds tagged releases only, `develop` is the integration
branch, work happens on `feature/*` branches merged into `develop` with
`git merge --no-ff`; `release/*` and `hotfix/*` branches are used when needed.
Commit messages are written in English.

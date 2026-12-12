# Architecture and roadmap

The authoritative list of decisions taken (and still open) is the table at the
end of [guida.md](guida.md). This document describes the planned architecture;
items marked *(proposed)* have not been discussed yet.

## Design choices

| Topic             | Choice |
|-------------------|--------|
| ISA               | RISC-V RV32IM (32-bit integer base + multiply/divide) |
| Microarchitecture | In-order 5-stage pipeline: IF, ID, EX, MEM, WB |
| Language          | VHDL-2008 (only constructs synthesizable by `ghdl --synth`) |
| Simulator         | GHDL (+ GTKWave for waveforms) |
| Test programs     | GNU RISC-V toolchain (`riscv-none-elf-gcc`, asm and C) → ELF → `.hex` |
| Implementation    | Open-source ASIC flow (Yosys + GHDL plugin, OpenROAD / OpenLane) |
| RTL style         | Mixed: behavioral by default, structural for selected blocks |
| Memories          | Synchronous read, outside the core |

Out of the initial scope *(proposed)*: privileged modes, full CSR support,
interrupts, caches, MMU. `ECALL`/`EBREAK` would only be used to stop the
simulation.

## Planned pipeline

```
 IF ──► ID ──► EX ──► MEM ──► WB
 PC     decode  ALU    load/   write
 IMEM   regfile mul/div store  back
        imm gen branch DMEM
```

- **Forwarding** EX/MEM → EX and MEM/WB → EX for the ALU operands.
- **Hazard detection**: one-cycle stall on load-use; stall during multi-cycle
  divide operations.
- **Branches** *(proposed)*: initially resolved in EX with an IF/ID flush
  (static "not taken" prediction); later a BTB + 2-bit counters, as in the old
  MyDLX.
- **Memories**: separate IMEM and DMEM (Harvard), synchronous, initialized from
  `.hex` files in simulation.

## Development order *(proposed)*

1. `rv_pkg` (ISA constants) — draft, to be reviewed
2. ALU — to be redesigned together
3. Register file 32×32 (x0 hard-wired to zero, 2 read + 1 write ports)
4. Immediate generator (I, S, B, U, J formats)
5. Decoder / control unit
6. IMEM/DMEM models loaded from `.hex`; ELF → `.hex` tool
7. 5-stage core without hazard handling (programs padded with NOPs) + system testbench
8. Forwarding and hazard detection
9. M unit: multi-cycle multiplier and divider
10. Branch prediction (BTB + saturating counters)
11. Compliance with the official [riscv-arch-test](https://github.com/riscv-non-isa/riscv-arch-test) suite

## Test strategy

- **Unit tests**: one self-checking testbench per block in `tb/unit/`, with
  directed vectors (hand-written corner cases) and random tests checked
  against a reference model written independently of the RTL.
- **System tests** (`tb/system/`): the core runs a program; at the end the
  testbench checks the registers or a "signature" written to memory.
- Everything runs through `.\sim\run.ps1`, which exits with an error if any
  test fails (usable in a GitHub Actions CI later on).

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
| Memories          | Synchronous read, outside the core, `valid`/`ready` interface |
| Branch prediction | 32-entry fully associative BTB with saturating counters, as in MyDLX |
| Caches            | Separate L1 instruction and data caches |

Out of the initial scope *(proposed)*: privileged modes, full CSR support,
interrupts, L2 cache, MMU. `ECALL`/`EBREAK` would only be used to stop the
simulation.

## Planned pipeline

Baseline: the 5-stage pipeline of Harris & Harris, *Digital Design and Computer
Architecture, RISC-V Edition* (ch. 7), adapted to synchronous memories and
extended with a BTB and L1 caches.

```
 IF ──► ID ──► EX ──► MEM ──► WB
 PC     I$ out  ALU    D$ out   write
 BTB    decode  mul/div align   back
 I$ adr regfile branch
        imm gen D$ adr
```

- **Forwarding** EX/MEM → EX and MEM/WB → EX for the ALU operands.
- **Hazard detection**: one-cycle stall on load-use; stall during multi-cycle
  divide operations; whole-pipeline stall on a cache miss.
- **Branches**: resolved in EX. Without prediction the fetch is "not taken" and
  a taken branch costs 2 cycles; with the BTB only a misprediction does.
- **Instruction side**: the PC register drives the memory address in IF and the
  instruction comes out in ID, so the SRAM input register replaces the
  instruction field of IF/ID.
- **Data side**: the address leaves the EX adder and is sampled by the SRAM at
  the end of EX; the data comes out in MEM.
- **Register file**: single clock edge, with an internal WB → ID bypass
  (the book writes on the falling edge instead).

## Branch target buffer

Same organisation as the MyDLX BTB: 32 entries, fully associative, FIFO
replacement (rotating pointer), one saturating counter per entry (3 bits in
MyDLX, reset to weakly taken). It is read in IF, combinationally, with the PC.

Changes with respect to MyDLX:

| MyDLX | Here | Why |
|---|---|---|
| Branch resolved in ID | Updated from EX | branches are now resolved in EX |
| No valid bit (entries reset to PC 0) | One valid bit per entry | an empty entry must not hit on address 0 |
| Dedicated misprediction manager replaying PC/target to the BTB | The predicted next PC travels down the pipeline; EX compares it with the actual one and redirects the fetch if they differ | one check covers wrong direction and wrong target |
| Counter width fixed to 3 by the saturation logic | Generic width | allows comparing 2 and 3 bits |

The table is large for flip-flops: 32 × (30 tag + 30 target + 3 counter +
1 valid) = 2048 bits, twice the register file. The lookup
(PC → 32 comparators → target mux → next PC) is also a critical-path candidate.
A direct-mapped version is the fallback if synthesis shows a problem.

## L1 caches *(parameters proposed)*

MyDLX had no cache: this part is new.

| Parameter | I-cache | D-cache |
|---|---|---|
| Organisation | direct-mapped | direct-mapped |
| Size / line | 1 KiB / 16 bytes (generic) | 1 KiB / 16 bytes (generic) |
| Address split | tag 22, index 6, offset 4 | tag 22, index 6, offset 4 |
| Write policy | read-only | write-through, no write-allocate |
| Miss | blocking, 4-word refill | blocking, 4-word refill |

- A hit has the same timing as a plain synchronous memory, so the pipeline does
  not change: a miss only raises a stall.
- Valid bits are flip-flops (they need a reset); data goes in SRAM macros.
- A store can write the data array only after its tag check, in MEM. A load
  right behind it needs the same single-port SRAM at the end of its EX: one
  stall cycle, or a one-entry store buffer later on.
- A flush or stall must not corrupt a refill in progress.
- `FENCE.I` (or a reset) invalidates the I-cache; with a write-through D-cache
  main memory is always up to date.
- An uncached address region is needed for memory-mapped I/O and for the
  testbench end-of-test register.
- Both caches share one main-memory port, through an arbiter. In simulation the
  main memory has a configurable latency; otherwise the caches bring no
  measurable benefit.

**Consequence for the first version**: the core-side memory interfaces carry a
`valid`/`ready` handshake from the start. The plain memories always answer
`ready`; the caches are then inserted between core and memory without touching
the pipeline.

## Development order *(proposed)*

1. `rv_pkg` (ISA constants) — draft, to be reviewed
   - `base_lib` (flip-flops, muxes, decoder, equality comparator, adders) — done
2. ALU — to be redesigned together
3. Register file 32×32 (x0 hard-wired to zero, 2 read + 1 write ports)
4. Immediate generator (I, S, B, U, J formats)
5. Decoder / control unit
6. IMEM/DMEM models loaded from `.hex`, with `valid`/`ready` interface; ELF → `.hex` tool
7. 5-stage core without hazard handling (programs padded with NOPs) + system testbench
8. Forwarding and hazard detection, including stall on memory not ready
9. M unit: multi-cycle multiplier and divider
10. BTB with saturating counters
11. Main-memory model with latency, I-cache, then D-cache and arbiter
12. Compliance with the official [riscv-arch-test](https://github.com/riscv-non-isa/riscv-arch-test) suite (run from step 8 on, repeated after each addition)

## Test strategy

- **Unit tests**: one self-checking testbench per block in `tb/unit/`, with
  directed vectors (hand-written corner cases) and random tests checked
  against a reference model written independently of the RTL.
- **System tests** (`tb/system/`): the core runs a program; at the end the
  testbench checks the registers or a "signature" written to memory.
- Everything runs through `.\sim\run.ps1`, which exits with an error if any
  test fails (usable in a GitHub Actions CI later on).

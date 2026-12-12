# Architettura e roadmap

## Scelte di progetto

| Tema            | Scelta |
|-----------------|--------|
| ISA             | RISC-V RV32IM (base intera 32 bit + moltiplicazione/divisione) |
| Microarchitettura | Pipeline in-order a 5 stadi: IF, ID, EX, MEM, WB |
| Linguaggio      | VHDL-2008 |
| Simulatore      | GHDL (+ GTKWave per le forme d'onda) |
| Programmi di test | Toolchain GNU RISC-V (`riscv-none-elf-gcc`, asm e C) → ELF → `.hex` |

Fuori dall'ambito iniziale: modalità privilegiate, CSR completi, interrupt,
cache, MMU. `ECALL`/`EBREAK` verranno usati solo per fermare la simulazione.

## Pipeline prevista

```
 IF ──► ID ──► EX ──► MEM ──► WB
 PC     decode  ALU    load/   write
 IMEM   regfile mul/div store  back
        imm gen branch DMEM
```

- **Forwarding** EX/MEM → EX e MEM/WB → EX per gli operandi della ALU.
- **Hazard detection**: stall di un ciclo sul caso load-use; stall durante
  le operazioni multiciclo di divisione.
- **Branch**: inizialmente risolti in EX con flush di IF/ID (predizione
  statica "not taken"); in seguito BTB + contatori a 2 bit, come nel vecchio
  MyDLX.
- **Memorie**: IMEM e DMEM separate (Harvard), sincrone, inizializzate da file
  `.hex` per la simulazione.

## Ordine di sviluppo

1. `rv_pkg` (costanti ISA) — bozza, da rivedere
2. ALU — da riprogettare insieme
3. Register file 32×32 (x0 cablato a zero, 2 letture + 1 scrittura, write-first)
4. Generatore di immediati (formati I, S, B, U, J)
5. Decoder / control unit
6. Memorie IMEM/DMEM con caricamento da `.hex`; tool ELF → `.hex`
7. Core a 5 stadi senza hazard (programmi con NOP) + testbench di sistema
8. Forwarding e hazard detection
9. Unità M: moltiplicatore e divisore multiciclo
10. Branch prediction (BTB + contatori saturanti)
11. Compliance con i test ufficiali [riscv-arch-test](https://github.com/riscv-non-isa/riscv-arch-test)

## Strategia di test

- **Unit test**: un testbench self-checking per ogni blocco in `tb/unit/`,
  con vettori diretti (casi limite scritti a mano) e test casuali confrontati
  con un modello di riferimento scritto indipendentemente dall'RTL.
- **Test di sistema** (`tb/system/`): il core esegue un programma; al termine
  il testbench controlla i registri o una "firma" scritta in memoria.
- Tutto si lancia con `.\sim\run.ps1`, che esce con errore se un test fallisce
  (utilizzabile anche in una CI GitHub Actions in futuro).

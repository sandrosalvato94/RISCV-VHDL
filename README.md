# RISCV-VHDL

Core RISC-V **RV32IM** a pipeline a 5 stadi (IF / ID / EX / MEM / WB), scritto in
**VHDL-2008** e simulato con **GHDL** + **GTKWave**.

Il progetto riparte da zero prendendo come riferimento il vecchio progetto
universitario [MyDLX](https://github.com/sandrosalvato94/MyDLX) (DLX, Politecnico
di Torino): stessa idea di datapath a pipeline con forwarding e branch
prediction, ma con ISA RISC-V, codice VHDL moderno e test automatici.

## Stato

| Blocco                         | Stato         |
|--------------------------------|---------------|
| `rv_pkg` (costanti / ISA)      | ✅ fatto      |
| ALU RV32I                      | ✅ fatto + testbench |
| Register file                  | ⏳ prossimo   |
| Generatore immediati           | ⏳            |
| Decoder / control unit         | ⏳            |
| Memorie istruzioni / dati      | ⏳            |
| Pipeline a 5 stadi             | ⏳            |
| Forwarding + hazard detection  | ⏳            |
| Unità M (mul/div)              | ⏳            |
| Branch prediction              | ⏳            |

Per iniziare: [docs/guida.md](docs/guida.md), guida di riferimento a concetti,
strumenti e decisioni del progetto. Roadmap: [docs/architecture.md](docs/architecture.md).

## Struttura

```
rtl/pkg/     package condivisi (costanti ISA, tipi)
rtl/core/    blocchi del core (ALU, register file, stadi della pipeline, ...)
rtl/mem/     memorie istruzioni/dati per la simulazione
tb/unit/     testbench self-checking dei singoli blocchi
tb/system/   testbench del core completo con programmi reali
sim/         script di simulazione (run.ps1) e lista sorgenti (sources.f)
programs/    programmi di test (asm / C) e immagini di memoria .hex
tools/       script di supporto (es. conversione ELF -> .hex)
docs/        documentazione
```

## Requisiti

- [GHDL](https://github.com/ghdl/ghdl) ≥ 4 (testato con 6.0.0):
  ```powershell
  winget install ghdl.ghdl.ucrt64.mcode
  ```
- GTKWave (facoltativo, per le forme d'onda), Python 3 e la toolchain GNU RISC-V
  (`riscv-none-elf-gcc`) serviranno dai passi successivi.

## Simulazione

Dalla radice del repo, in PowerShell:

```powershell
.\sim\run.ps1                    # compila tutto e lancia tutti i testbench
.\sim\run.ps1 -Tb tb_alu         # un solo testbench
.\sim\run.ps1 -Tb tb_alu -Wave   # salva anche sim\build\tb_alu.ghw per GTKWave
```

Ogni testbench è self-checking: stampa `PASS` oppure termina con errore, e lo
script esce con codice diverso da 0 se un test fallisce. Per aggiungere un file
basta inserirlo in `sim/sources.f` nell'ordine di compilazione; i testbench
`tb/**/tb_*.vhd` vengono trovati automaticamente.

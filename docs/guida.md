# Guida di riferimento del progetto

Questo documento spiega, partendo dalle basi, i concetti e gli strumenti che
useremo per progettare il nostro processore RISC-V e portarlo fino al layout di
un chip. È pensato per essere letto in autonomia, un capitolo alla volta: ogni
capitolo termina con i link alle fonti originali per approfondire.

Non serve leggerlo tutto subito. Per le prossime discussioni sono utili
soprattutto i capitoli **1** (il flusso ASIC), **2.1–2.6** (guida pratica ai
software), **5** (RISC-V) e **6** (la pipeline).

## Indice

1. [Dal VHDL al chip: il flusso ASIC](#1-dal-vhdl-al-chip-il-flusso-asic)
2. [Gli strumenti open source](#2-gli-strumenti-open-source)
3. [Il PDK: la "tecnologia" del chip](#3-il-pdk-la-tecnologia-del-chip)
4. [Le memorie in un chip](#4-le-memorie-in-un-chip)
5. [L'ISA RISC-V](#5-lisa-risc-v)
6. [La pipeline a 5 stadi](#6-la-pipeline-a-5-stadi)
7. [Stile RTL: comportamentale e strutturale](#7-stile-rtl-comportamentale-e-strutturale)
8. [Come verifichiamo il progetto](#8-come-verifichiamo-il-progetto)
9. [Glossario](#9-glossario)
10. [Bibliografia e link](#10-bibliografia-e-link)

Appendice: [Decisioni prese e decisioni aperte](#appendice-decisioni-prese-e-decisioni-aperte)

---

## 1. Dal VHDL al chip: il flusso ASIC

Un **ASIC** (*Application-Specific Integrated Circuit*) è un chip progettato per
uno scopo preciso e fabbricato in fonderia. Al contrario di una FPGA, che è un
chip già esistente e riconfigurabile, un ASIC viene "disegnato" transistor per
transistor (in pratica: porta logica per porta logica) e poi prodotto.

Il **flusso ASIC** è la sequenza di passi che trasforma una descrizione in VHDL
in un file di layout pronto per la fonderia.

> Se hai fatto il progetto MyDLX al Politecnico, hai già percorso questo flusso
> con strumenti commerciali: le cartelle `Architectural_Synthesis` (Synopsys
> Design Compiler) e `Physical_Synthesis` (Cadence Innovus) del vecchio repo
> sono esattamente i passi 3 e 4 qui sotto.

```
 ┌──────────────┐   ┌──────────────┐   ┌──────────────┐   ┌──────────────┐   ┌───────────┐
 │ 1. RTL       │──►│ 2. Verifica  │──►│ 3. Sintesi   │──►│ 4. Place &   │──►│ 5. Sign-  │──► GDS
 │ (VHDL)       │   │ (simulazione)│   │ logica       │   │ Route        │   │ off       │   (tapeout)
 └──────────────┘   └──────────────┘   └──────────────┘   └──────────────┘   └───────────┘
```

### 1.1 RTL (*Register Transfer Level*)
È il codice VHDL che scriviamo: descrive registri e la logica combinatoria tra
un registro e l'altro. È indipendente dalla tecnologia.

### 1.2 Verifica funzionale
Si simula l'RTL con dei **testbench** per controllare che faccia ciò che deve.
È la fase più lunga in un progetto reale: un bug trovato qui costa minuti, un
bug trovato dopo la fabbricazione costa il chip.

### 1.3 Sintesi logica
Un programma (il **sintetizzatore**) traduce l'RTL in una **netlist**: un
elenco di porte logiche reali (NAND, NOR, flip-flop, ...) prese dalla
**libreria di celle standard** della tecnologia scelta, e dei fili che le
collegano. Il sintetizzatore ottimizza per area e velocità, dato un vincolo di
frequenza di clock.

### 1.4 Place & Route (sintesi fisica)
Le celle della netlist vengono disposte fisicamente sul silicio e collegate con
fili di metallo reali. Sotto-passi principali:

| Passo | Cosa fa |
|---|---|
| **Floorplan** | decide le dimensioni del chip, dove vanno i pin e i blocchi grandi (es. memorie) |
| **Power planning** | disegna la rete di alimentazione (VDD/GND) |
| **Placement** | posiziona ogni cella |
| **CTS** (*Clock Tree Synthesis*) | costruisce l'albero che porta il clock a tutti i flip-flop con ritardi bilanciati |
| **Routing** | traccia i fili tra le celle sui vari livelli di metallo |

### 1.5 Sign-off (verifiche finali)

| Verifica | Domanda a cui risponde |
|---|---|
| **STA** (*Static Timing Analysis*) | tutti i percorsi tra flip-flop rispettano il periodo di clock? |
| **DRC** (*Design Rule Check*) | il layout rispetta le regole geometriche della fonderia (distanze, larghezze minime)? |
| **LVS** (*Layout vs Schematic*) | il layout disegnato corrisponde davvero alla netlist? |

Il risultato finale è un file **GDS** (o GDSII): il disegno geometrico di tutti
gli strati del chip. Consegnarlo alla fonderia si chiama **tapeout**.

📖 *Approfondimenti*: Weste & Harris, *CMOS VLSI Design* (cap. 1 e cap. 14 sul
flusso di progetto); la panoramica del flusso nella documentazione di OpenLane
(vedi §10).

---

## 2. Gli strumenti open source

Gli strumenti usati in università (Synopsys, Cadence, Mentor/Siemens) costano
licenze molto care. Da qualche anno esiste una catena completa **gratuita e
open source**, usata anche per chip realmente fabbricati.

| Fase | Commerciale (es. PoliTo) | Open source (nostra scelta) |
|---|---|---|
| Simulazione VHDL | ModelSim / Questa | **GHDL** |
| Visualizzazione forme d'onda | ModelSim | **GTKWave** (o Surfer) |
| Sintesi logica | Synopsys Design Compiler | **Yosys** + plugin **GHDL** |
| Place & Route | Cadence Innovus | **OpenROAD** |
| Analisi di timing | Synopsys PrimeTime | **OpenSTA** (dentro OpenROAD) |
| DRC / LVS | Mentor Calibre | **Magic**, **KLayout**, **Netgen** |
| Orchestrazione del flusso | script TCL scritti a mano | **OpenLane 2** / **LibreLane** |

Alcune note importanti:

- **GHDL** è un simulatore VHDL. Ha anche una funzione di *sintesi*
  (`ghdl --synth`) che traduce il VHDL in una forma che Yosys può leggere.
- **Yosys** è il sintetizzatore; da solo legge solo Verilog. Il **plugin GHDL**
  (`ghdl-yosys-plugin`) gli permette di leggere VHDL. Conseguenza pratica:
  possiamo usare solo il VHDL che `ghdl --synth` sa sintetizzare. Per questo
  faremo una sintesi di prova di ogni blocco appena scritto.
- **OpenROAD** fa floorplan, placement, CTS, routing e timing.
- **OpenLane 2** (e il suo successore **LibreLane**) è un insieme di script che
  esegue tutti questi strumenti in ordine con le impostazioni giuste: si dà in
  ingresso l'RTL e un file di configurazione, e si ottiene il GDS.
- OpenROAD e OpenLane **non girano direttamente su Windows**: si useranno
  tramite **WSL2** (un Linux Ubuntu dentro Windows) o **Docker**. Non serve
  installarli finché non arriviamo alla sintesi fisica.

### 2.1 Guida pratica: i software che usiamo oggi

Di tutta la catena, per ora servono solo questi programmi. Yosys, OpenROAD,
OpenLane e la toolchain GNU RISC-V arriveranno più avanti.

| Software | Versione provata | A cosa ci serve | Come si usa |
|---|---|---|---|
| **GHDL** | 6.0.0 | compilare e simulare il VHDL, controllare che sia sintetizzabile | script `sim/run.ps1` |
| **GTKWave** | 3.3.100 | guardare le forme d'onda | finestra grafica |
| **Quartus II Web Edition** | 13.0 SP1 | vedere lo schematico di un blocco | script `tools/quartus/rtl_view.ps1` |
| **PowerShell** | 5.1 (inclusa in Windows) | lanciare gli script | terminale |
| **Git** | 2.46 | versionare il progetto | terminale |

Quale usare:

| Voglio... | Uso |
|---|---|
| sapere se un blocco funziona | GHDL, con il suo testbench |
| capire *perché* un test fallisce | GTKWave |
| vedere com'è fatto un blocco | Quartus, RTL Viewer |

Tutti i comandi si lanciano dalla **cartella principale del repository**.

### 2.2 PowerShell: se gli script sono bloccati

Windows può rifiutare gli script con il messaggio *"L'esecuzione di script è
disabilitata nel sistema in uso"*. Non è un errore del progetto. Per sbloccarli
solo nel terminale aperto:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
```

Chiudendo il terminale tutto torna come prima. Finché è attivo non c'è
protezione per nessuno script: lanciare solo quelli di cui ci si fida.

### 2.3 GHDL: la simulazione

Installazione:

```powershell
winget install ghdl.ghdl.ucrt64.mcode
```

Uso, sempre tramite il nostro script:

```powershell
.\sim\run.ps1                      # tutti i testbench
.\sim\run.ps1 -Tb tb_regs          # uno solo
.\sim\run.ps1 -Tb tb_regs -Wave    # uno solo, salvando le forme d'onda
```

Lo script esegue tre passi:

1. **analisi** (`ghdl -a`): compila i file nell'ordine di `sim/sources.f`;
2. **elaborazione**: crea le istanze, le collega e applica i generic;
3. **esecuzione**: fa girare il testbench (i passi 2 e 3 sono un solo comando,
   `ghdl --elab-run`).

Come leggere il risultato:

- `tb_regs: PASS (...)`: tutti i controlli sono riusciti;
- `FAIL ...`: riporta valore ottenuto e valore atteso; la simulazione si ferma
  al primo errore.

Un file nuovo va aggiunto a `sim/sources.f`, altrimenti non viene compilato.

GHDL controlla anche se un blocco è sintetizzabile. Dopo aver lanciato
`run.ps1` almeno una volta:

```powershell
ghdl --synth --std=08 --workdir=sim/build "-Psim/build" --work=base_lib reg_n
```

Se il blocco va bene stampa la netlist, altrimenti un errore (per esempio se ha
dedotto un latch). Non è ancora una sintesi su celle reali: quella la farà Yosys.

### 2.4 GTKWave: le forme d'onda

Installazione: non è su winget. Si scarica `gtkwave-3.3.100-bin-win64.zip` da
<https://sourceforge.net/projects/gtkwave/files/gtkwave-3.3.100-bin-win64/>, si
estrae (per esempio in `$HOME\Tools\gtkwave`) e si aggiunge la cartella `bin` al
PATH. I terminali già aperti vanno riavviati.

```powershell
.\sim\run.ps1 -Tb tb_regs -Wave
gtkwave .\sim\build\tb_regs.ghw
```

All'apertura la vista è vuota: i segnali vanno scelti.

1. Nel riquadro **SST** espandere `top` e cliccare sul testbench (`tb_regs`).
2. Nel riquadro **Signals** sotto, **doppio clic** su un segnale per
   aggiungerlo. I vettori (`d`, `q0`, `q1`) vanno prima selezionati nell'albero.
3. Scrivere l'istante finale nel campo **To** (per esempio `60 ns`) e premere
   Invio.
4. Scegliere **Time → Zoom → Zoom Best Fit**.

L'albero SST è la gerarchia del progetto, cioè chi contiene chi:

```
top
└─ tb_regs        il testbench
   ├─ u_reg1      componente: un'istanza di reg_n
   ├─ u_reg0      componente: un'altra istanza di reg_n
   ├─ q1          segnale: uscita di u_reg1
   ├─ q0          segnale: uscita di u_reg0
   └─ d           segnale: ingresso di entrambi
```

| Comando | Effetto |
|---|---|
| clic sulle onde | sposta il marker; i valori compaiono accanto ai nomi |
| Ctrl e `+` / Ctrl e `-` | ingrandisce / rimpicciolisce |
| File → Write Save File | salva i segnali scelti e lo zoom |

Le variabili dei processi (come `exp0` in `tb_regs`) non sono segnali e non
compaiono.

### 2.5 Quartus: lo schematico

Quartus è un software per FPGA: il nostro obiettivo resta un ASIC, lo usiamo
**solo per vedere lo schema** dei blocchi. Lo script trova Quartus tramite la
variabile `QUARTUS_ROOTDIR`, creata dal suo installer.

```powershell
.\tools\quartus\rtl_view.ps1 -Top reg_n -N 8     # entity e generic N
```

1. Quando Quartus si apre, scegliere **Tools → Netlist Viewers → RTL Viewer**.
2. **Doppio clic** su un blocco verde per vederne l'interno.
3. La freccia indietro nella barra riporta al livello superiore.

Conviene usare un `N` piccolo: la struttura è la stessa e lo schema si legge
meglio. Lo schema è quello **prima** dell'ottimizzazione, quindi rispecchia il
VHDL e non le celle finali.

Quartus ha primitive con nomi riservati (`DFF`, `AND2`, `OR2`, `INV`, ...): una
nostra entity con lo stesso nome viene ignorata. Per questo abbiamo `ff_d` e le
porte con prefisso `gate_`.

### 2.6 Giro tipico di lavoro

1. Scrivere il blocco in `rtl/` e il suo testbench in `tb/unit/`.
2. Aggiungere entrambi i file a `sim/sources.f`.
3. Lanciare `run.ps1 -Tb <nome>` e, se fallisce, guardare le forme d'onda.
4. Controllare la sintetizzabilità con `ghdl --synth`.
5. Guardare lo schema in Quartus.
6. Rilanciare tutti i testbench prima del commit.

Tutto ciò che viene generato finisce in `sim/build/`, che è esclusa da git: si
può cancellare in qualsiasi momento.

📖 *Approfondimenti*: documentazione di GHDL, Yosys, OpenROAD, OpenLane 2 (§10).

---

## 3. Il PDK: la "tecnologia" del chip

Il **PDK** (*Process Design Kit*) è il pacchetto che la fonderia fornisce per
progettare con un suo processo produttivo. Contiene:

- le **regole di progetto** (per DRC): distanze e larghezze minime;
- i **modelli elettrici** dei transistor (per le simulazioni analogiche);
- una o più **librerie di celle standard**: porte logiche già disegnate, con
  - la descrizione del comportamento e dei ritardi (file **Liberty**, `.lib`),
    usati da sintesi e STA;
  - la descrizione geometrica astratta (file **LEF**), usata dal place & route;
  - il layout completo (GDS).

Di solito i PDK sono riservati e coperti da accordi di riservatezza. Esistono
però alcuni **PDK aperti**, scaricabili liberamente:

| PDK | Fonderia | Nodo | Note |
|---|---|---|---|
| **sky130** | SkyWater (USA) | 130 nm | il più usato e documentato, molti esempi e memorie disponibili |
| **gf180mcu** | GlobalFoundries | 180 nm | più grande e lento, pensato per microcontrollori semplici |
| **IHP SG13G2** | IHP (Germania) | 130 nm (BiCMOS) | europeo, PDK aperto in rapida crescita |

Il "nodo" (130 nm, 180 nm) indica, semplificando, la dimensione minima dei
transistor: più è piccolo, più il circuito è denso e veloce. Questi nodi sono
vecchi rispetto ai processori commerciali (pochi nm), ma più che adeguati per un
processore didattico.

📖 *Approfondimenti*: documentazione dei PDK sky130, gf180mcu e IHP (§10).

---

## 4. Le memorie in un chip

Il processore ha bisogno di due memorie: una per le **istruzioni** (IMEM) e una
per i **dati** (DMEM). In un ASIC le memorie **non** si sintetizzano con le
porte logiche come il resto: sarebbero enormi. Si usano invece blocchi già
pronti chiamati **macro SRAM**, generati da appositi programmi (per sky130, ad
esempio, OpenRAM o DFFRAM).

### 4.1 Lettura sincrona e asincrona

- **Lettura asincrona**: si presenta l'indirizzo e il dato esce *nello stesso
  ciclo di clock*, dopo un ritardo combinatorio.
- **Lettura sincrona**: l'indirizzo viene campionato sul fronte di clock e il
  dato è disponibile *al ciclo successivo*.

Le SRAM reali sono **sincrone**. Per questo abbiamo scelto la lettura sincrona:
il core che progettiamo funzionerà con memorie realistiche.

```
Lettura sincrona:
 clk      ─┐ ┌─┐ ┌─┐ ┌─┐ ┌─
           └─┘ └─┘ └─┘ └─┘
 addr     ══╳═ A ═╳═ B ═╳═══
 data     ═════╳═ M[A] ═╳═ M[B]
                 ▲ arriva un ciclo dopo
```

Conseguenza: la memoria si comporta come se contenesse già un registro. Questo
influenza il progetto dello stadio di **fetch** (capitolo 6.5).

### 4.2 Le memorie stanno fuori dal core
Il nostro "core" sarà il solo processore, con due **interfacce** verso le
memorie (indirizzo, dati, abilitazioni). Nei testbench modelliamo le memorie in
VHDL; nel flusso ASIC al loro posto metteremo le macro SRAM del PDK.

### 4.3 Il register file
I 32 registri del processore (32 × 32 bit = 1024 bit) sono invece abbastanza
piccoli da essere realizzati con normali flip-flop, sintetizzati insieme al
resto del core.

---

## 5. L'ISA RISC-V

### 5.1 Cos'è un'ISA
L'**ISA** (*Instruction Set Architecture*) è il "contratto" tra software e
hardware: quali istruzioni esistono, come sono codificate in bit, quali registri
ci sono. Il DLX che conosci è un'ISA didattica; **RISC-V** è un'ISA aperta e
libera, nata a Berkeley nel 2010, oggi usata anche industrialmente.

RISC-V è **modulare**: c'è una base obbligatoria e delle estensioni opzionali.

| Nome | Contenuto |
|---|---|
| **RV32I** | base intera a 32 bit: 37 istruzioni utili (aritmetica, logica, shift, confronti, load/store, salti e branch) più `FENCE`, `ECALL`, `EBREAK` |
| **M** | moltiplicazione e divisione intera: `MUL`, `MULH`, `MULHSU`, `MULHU`, `DIV`, `DIVU`, `REM`, `REMU` |
| A, F, D, C, ... | atomiche, virgola mobile, istruzioni compresse a 16 bit... (non le faremo) |

Noi implementiamo **RV32IM** = RV32I + estensione M.

### 5.2 Registri
- 32 registri da 32 bit: `x0` ... `x31`.
- `x0` vale **sempre 0** (le scritture su `x0` vengono ignorate), come R0 nel DLX.
- Più il **PC** (*program counter*), l'indirizzo dell'istruzione corrente.
- Non c'è un registro dei flag (niente bit di carry, zero, overflow): i branch
  confrontano direttamente due registri.

### 5.3 Formati delle istruzioni
Tutte le istruzioni sono lunghe 32 bit. Esistono sei formati:

```
 31        25 24    20 19    15 14  12 11          7 6        0
┌────────────┬────────┬────────┬──────┬─────────────┬──────────┐
│   funct7   │  rs2   │  rs1   │funct3│     rd      │  opcode  │  R  (registro-registro: ADD, SUB, ...)
├────────────┴────────┼────────┼──────┼─────────────┼──────────┤
│     imm[11:0]       │  rs1   │funct3│     rd      │  opcode  │  I  (immediato, load, JALR)
├────────────┬────────┼────────┼──────┼─────────────┼──────────┤
│ imm[11:5]  │  rs2   │  rs1   │funct3│  imm[4:0]   │  opcode  │  S  (store)
├────────────┼────────┼────────┼──────┼─────────────┼──────────┤
│imm[12|10:5]│  rs2   │  rs1   │funct3│ imm[4:1|11] │  opcode  │  B  (branch)
├────────────┴────────┴────────┴──────┼─────────────┼──────────┤
│            imm[31:12]               │     rd      │  opcode  │  U  (LUI, AUIPC)
├─────────────────────────────────────┼─────────────┼──────────┤
│      imm[20|10:1|11|19:12]          │     rd      │  opcode  │  J  (JAL)
└─────────────────────────────────────┴─────────────┴──────────┘
```

Scelte di progetto di RISC-V pensate per semplificare l'hardware (e che ci
torneranno utili):

- `rs1`, `rs2` e `rd` sono **sempre nella stessa posizione**: il register file
  si può leggere prima ancora di sapere che istruzione è.
- Il **bit di segno** dell'immediato è **sempre il bit 31**: l'estensione di
  segno si può iniziare subito.
- Gli immediati dei formati B e J sono "rimescolati" proprio per riutilizzare
  il più possibile gli stessi fili tra un formato e l'altro.

### 5.4 Differenze principali rispetto al DLX

| Aspetto | DLX | RISC-V |
|---|---|---|
| Branch | confronto con zero (`BEQZ`, `BNEZ`) | confronto tra due registri (`BEQ`, `BLT`, `BGEU`, ...) |
| Costanti grandi | `LHI` | `LUI` (e `AUIPC`, relativo al PC) |
| Salto con link | `JAL` scrive sempre in R31 | `JAL rd` / `JALR rd` scrivono nel registro scelto |
| Immediati | campo contiguo | campo "rimescolato" nei formati S, B, J |
| Moltiplicazione | opzionale/non standard | estensione M standardizzata |

### 5.5 Dal programma ai bit
Per eseguire un programma sul nostro processore serve trasformarlo in codice
macchina. Useremo la **toolchain GNU RISC-V** (`riscv-none-elf-gcc`): compila
C e assembly e produce un file **ELF**. Con un piccolo script lo convertiremo
in un file **`.hex`** (una parola esadecimale per riga) che i testbench caricano
nella memoria simulata.

📖 *Approfondimenti*: la specifica ufficiale (Volume I, capitoli "RV32I" e
"M"); il libro di Patterson & Hennessy, edizione RISC-V, capitolo 2; la
"RISC-V Reader" di Patterson & Waterman (§10).

---

## 6. La pipeline a 5 stadi

### 6.1 L'idea
Eseguire un'istruzione richiede più passi. In una **pipeline** questi passi
sono svolti da stadi diversi, separati da registri, così che istruzioni diverse
avanzino contemporaneamente, come in una catena di montaggio. Con 5 stadi, a
regime, si completa un'istruzione per ciclo.

| Stadio | Nome | Cosa fa |
|---|---|---|
| **IF** | *Instruction Fetch* | legge l'istruzione dalla IMEM all'indirizzo PC, calcola PC+4 |
| **ID** | *Instruction Decode* | decodifica, legge `rs1`/`rs2` dal register file, genera l'immediato |
| **EX** | *Execute* | ALU, calcolo indirizzi, confronto dei branch, mul/div |
| **MEM** | *Memory* | load e store sulla DMEM |
| **WB** | *Write Back* | scrive il risultato in `rd` |

```
ciclo:     1    2    3    4    5    6    7
istr. 1    IF   ID   EX   MEM  WB
istr. 2         IF   ID   EX   MEM  WB
istr. 3              IF   ID   EX   MEM  WB
```

### 6.2 Gli hazard
Un **hazard** è una situazione in cui la pipeline non può procedere
normalmente. Ce ne sono tre tipi.

**Hazard sui dati**: un'istruzione ha bisogno del risultato di una precedente
che non l'ha ancora scritto.
```
add x1, x2, x3     # x1 è pronto alla fine di EX...
sub x4, x1, x5     # ...ma sub lo vuole all'inizio del suo EX
```
- **Forwarding** (o *bypass*): invece di aspettare che `x1` sia scritto nel
  register file, si preleva il valore direttamente dai registri di pipeline
  EX/MEM o MEM/WB e lo si porta all'ingresso della ALU. Risolve quasi tutti i
  casi senza perdere cicli.
- **Caso load-use**: dopo una `lw`, il dato arriva solo alla fine di MEM;
  un'istruzione che lo usa subito dopo deve aspettare **un ciclo** (*stall*).
  Lo rileva l'unità di **hazard detection**.

**Hazard di controllo**: dopo un branch, non si sa quale istruzione prendere
finché il branch non è risolto. Le istruzioni già caricate "sulla strada
sbagliata" vanno annullate (**flush**).
- Se il branch è risolto in **EX**: si perdono 2 cicli quando è preso.
- Se è risolto in **ID**: se ne perde 1, ma servono un comparatore e il
  forwarding anche in ID (è la scelta che avevi fatto in MyDLX).
- **Branch prediction**: si "indovina" in anticipo se il branch sarà preso e
  dove salterà (con una tabella chiamata **BTB**, *Branch Target Buffer*, e
  contatori saturanti, di solito a 2 bit; in MyDLX erano a 3). Se la previsione è giusta non si perde nulla.

**Hazard strutturali**: due istruzioni vogliono la stessa risorsa nello stesso
ciclo. Li evitiamo per costruzione con memorie istruzioni e dati separate
(**architettura Harvard**) e un register file con 2 porte di lettura e 1 di
scrittura.

### 6.3 Stall e flush
- **Stall**: si "congelano" PC e i primi registri di pipeline per un ciclo e si
  inserisce una **bolla** (un'istruzione nulla, NOP) nello stadio successivo.
- **Flush**: si trasformano in bolle le istruzioni già caricate che non
  dovevano essere eseguite.

### 6.4 Istruzioni multiciclo (estensione M)
Una divisione a 32 bit fatta in un solo ciclo sarebbe enorme e lentissima. Di
solito il divisore è **iterativo**: calcola un bit per ciclo, ~32 cicli. Nel
frattempo la pipeline va fermata (stall). La moltiplicazione può invece essere
fatta in 1 ciclo o in più stadi; è un compromesso tra area e frequenza.

### 6.5 Effetto della memoria sincrona sul fetch
Con la IMEM sincrona l'indirizzo va presentato alla memoria **un ciclo prima**
di quando serve l'istruzione: in pratica il registro interno della memoria fa
da registro di pipeline IF/ID per l'istruzione. Questo richiede attenzione in
caso di stall (la memoria deve "tenere" l'uscita) e di flush (l'istruzione già
letta va scartata). Lo progetteremo insieme nel dettaglio.

📖 *Approfondimenti*: Patterson & Hennessy, edizione RISC-V, capitolo 4
(soprattutto 4.6–4.9 su pipeline e hazard); Harris & Harris, edizione RISC-V,
capitolo 7.

---

## 7. Stile RTL: comportamentale e strutturale

Lo stesso sommatore si può descrivere in due modi.

**Comportamentale**: si scrive *cosa* calcolare, e il sintetizzatore sceglie
come realizzarlo.
```vhdl
sum <= std_logic_vector(unsigned(a) + unsigned(b));
```

**Strutturale**: si descrive *come* è fatto, istanziando e collegando blocchi
più piccoli (full adder, reti di propagate/generate, ...), come nel P4 adder di
MyDLX.

| | Comportamentale | Strutturale |
|---|---|---|
| Quantità di codice | poca | molta |
| Leggibilità | alta | più bassa |
| Controllo su area e timing | lo decide il sintetizzatore | lo decide il progettista |
| Valore didattico | basso | alto |

Abbiamo scelto uno **stile misto**: comportamentale di default, strutturale per
i blocchi più interessanti o critici per il timing (candidati: sommatore,
shifter, moltiplicatore, divisore). Un bonus: potremo sintetizzare entrambe le
versioni e confrontarne area e timing.

### 7.1 VHDL-2008 in breve
Rispetto al VHDL-93 visto in università, alcune comodità che useremo:

| Costrutto | Esempio | A cosa serve |
|---|---|---|
| `process (all)` | `process (all) begin ... end process;` | lista di sensibilità automatica, niente latch per dimenticanza |
| `to_hstring` | `report to_hstring(x);` | stampa un vettore in esadecimale nei testbench |
| `std.env.finish` | `std.env.finish;` | termina la simulazione in modo pulito |
| tipi record | `type ctrl_t is record ... end record;` | raggruppare i segnali di controllo che avanzano nella pipeline |
| enum | `type alu_op_t is (ALU_ADD, ALU_SUB, ...);` | codici leggibili invece di vettori di bit |

---

## 8. Come verifichiamo il progetto

- **Testbench self-checking**: il testbench non si limita a generare stimoli da
  guardare a occhio nelle forme d'onda; confronta da solo le uscite con i
  valori attesi e alla fine dice `PASS` o `FAIL`. Così si possono rilanciare
  tutti i test in un attimo dopo ogni modifica (*regressione*).
- **Vettori diretti**: casi scritti a mano, soprattutto i casi limite
  (overflow, numeri negativi, shift di 0 e 31...).
- **Test casuali con modello di riferimento**: migliaia di ingressi casuali,
  confrontati con un modello scritto in modo diverso dall'RTL.
- **Test di sistema**: il processore completo esegue programmi veri; alla fine
  si controllano registri o memoria.
- **riscv-arch-test**: la suite ufficiale di test di conformità RISC-V. Passarla
  significa che il processore implementa l'ISA correttamente.
- **Forme d'onda**: quando un test fallisce, si apre il file `.ghw` con GTKWave
  per vedere cosa è successo ciclo per ciclo.

---

## 9. Glossario

| Termine | Significato |
|---|---|
| **ASIC** | chip progettato per uno scopo specifico e fabbricato in fonderia |
| **BTB** | *Branch Target Buffer*: tabella che memorizza dove saltano i branch già visti |
| **CTS** | *Clock Tree Synthesis*: costruzione della rete di distribuzione del clock |
| **DRC** | controllo delle regole geometriche del layout |
| **ELF** | formato dei file eseguibili prodotti dal compilatore |
| **Flush** | annullamento di istruzioni già entrate nella pipeline |
| **Forwarding** | inoltro di un risultato direttamente a chi lo usa, senza passare dal register file |
| **GDS** | file del layout finale del chip |
| **Hazard** | situazione che impedisce alla pipeline di avanzare normalmente |
| **ISA** | insieme delle istruzioni e delle regole visibili al software |
| **LEF / Liberty** | file che descrivono geometria / temporizzazione delle celle standard |
| **LVS** | controllo che il layout corrisponda alla netlist |
| **Macro** | blocco già progettato (es. una SRAM) inserito come "scatola chiusa" |
| **MPW / shuttle** | fabbricazione condivisa: più progetti sullo stesso wafer per dividere i costi |
| **Netlist** | elenco di porte logiche e collegamenti prodotto dalla sintesi |
| **PDK** | kit della fonderia: regole, modelli, librerie di celle |
| **RTL** | descrizione a livello di registri e logica tra di essi |
| **SRAM** | memoria statica ad accesso casuale |
| **STA** | analisi statica dei tempi: verifica che il clock sia rispettato |
| **Stall** | blocco temporaneo della pipeline |
| **Tapeout** | consegna del progetto finito alla fonderia |
| **WSL2** | sottosistema Linux di Windows |

---

## 10. Bibliografia e link

> Il repository è pubblico: i libri e gli altri materiali protetti da copyright
> non vanno versionati. Le copie personali si possono tenere in `docs/private/`,
> che è esclusa da git.

### Libri
- D. A. Patterson, J. L. Hennessy, *Computer Organization and Design — RISC-V
  Edition*, Morgan Kaufmann. **Il riferimento principale** per ISA e pipeline
  (capitoli 2 e 4).
- S. Harris, D. Harris, *Digital Design and Computer Architecture — RISC-V
  Edition*, Morgan Kaufmann. Ottimo per il collegamento tra RTL e processore
  (capitolo 7 sulla microarchitettura).
  - Sito degli autori (slide, figure, codice HDL, laboratori, errata):
    <https://pages.hmc.edu/harris/ddca/ddcarv.html>
  - Pagina dell'editore:
    <https://shop.elsevier.com/books/digital-design-and-computer-architecture/harris/9780128200643>
- D. Patterson, A. Waterman, *The RISC-V Reader*. Breve guida all'ISA.
- N. Weste, D. Harris, *CMOS VLSI Design*, Pearson. Per il flusso ASIC e il
  progetto fisico.

### RISC-V
- Specifiche ufficiali: <https://riscv.org/specifications/ratified/>
  (Volume I, *Unprivileged ISA*)
- Le stesse specifiche, consultabili online: <https://docs.riscv.org/reference/home/index.html>
- Suite di test di conformità: <https://github.com/riscv-non-isa/riscv-arch-test>
- Toolchain GNU precompilata (xPack): <https://xpack-dev-tools.github.io/riscv-none-elf-gcc-xpack/>

### Simulazione e sintesi
- GHDL: <https://ghdl.github.io/ghdl/>
- GTKWave: <https://gtkwave.github.io/gtkwave/>
- Quartus II 13.0 SP1: schematici tramite RTL Viewer (§2.5)
- Yosys: <https://yosyshq.net/yosys/>
- Plugin GHDL per Yosys: <https://github.com/ghdl/ghdl-yosys-plugin>

### Flusso fisico
- OpenROAD: <https://theopenroadproject.org/>
- OpenLane 2: <https://openlane2.readthedocs.io/>
- LibreLane: <https://github.com/librelane/librelane>

### PDK aperti
- SkyWater sky130: <https://skywater-pdk.readthedocs.io/>
- GlobalFoundries gf180mcu: <https://gf180mcu-pdk.readthedocs.io/>
- IHP SG13G2: <https://github.com/IHP-GmbH/IHP-Open-PDK>

### Fabbricazione a basso costo
- Tiny Tapeout: <https://tinytapeout.com/> (progetti piccoli, costo contenuto)

---

## Appendice: decisioni prese e decisioni aperte

### Prese

| Tema | Decisione |
|---|---|
| ISA | RISC-V RV32IM |
| Microarchitettura | pipeline in-order a 5 stadi con forwarding e hazard detection |
| ↳ riferimento | Harris & Harris, RISC-V Edition, cap. 7 (adattato alle memorie sincrone) |
| ↳ branch | risolti in EX, non in ID come in MyDLX |
| ↳ register file | un solo fronte di clock, con bypass interno WB → ID |
| ↳ indirizzo DMEM | inviato a fine EX, dato disponibile in MEM |
| Branch prediction | BTB come in MyDLX: 32 entry, completamente associativo, sostituzione FIFO, contatori saturanti; aggiunto dopo il forwarding e l'unità M |
| Cache | L1 istruzioni e L1 dati separate (non presenti in MyDLX), aggiunte dopo il BTB |
| Linguaggio | VHDL-2008 (solo costrutti sintetizzabili da `ghdl --synth`) |
| Simulazione | GHDL + GTKWave |
| Programmi di test | toolchain GNU RISC-V → ELF → `.hex` |
| Flusso | ASIC con soli strumenti open source |
| Stile RTL | misto: comportamentale di default, strutturale per i blocchi scelti |
| Memorie | lettura sincrona, fuori dal core; interfaccia `valid`/`ready` fin dalla prima versione |
| Workflow git | GitFlow locale (`main`, `develop`, `feature/*`, `release/*`, `hotfix/*`), merge `--no-ff`, niente PR |
| Lingua | commit, codice e documentazione tecnica in inglese; questa guida in italiano |
| Libreria di porte (`gates_lib`) | una entity per operatore N ingressi → 1 uscita (AND, OR, XOR, NAND, NOR, XNOR) |
| ↳ struttura | piramide di porte a 2 ingressi, costruita in modo iterativo (`generate` per livello) |
| ↳ NAND/NOR/XNOR | piramide AND/OR/XOR + NOT finale |
| ↳ organizzazione | libreria VHDL separata `gates_lib` in `rtl/lib/gates/` |
| ↳ verifica | testbench esaustivo (tutte le 2^N combinazioni, N = 1..12) |
| Libreria di componenti base (`base_lib`) | flip-flop, registri, multiplexer, decoder, comparatore di uguaglianza e sommatori in `rtl/lib/base/`, strutturali sopra `gates_lib` |
| Reset | asincrono attivo basso, con rilascio sincronizzato da `rst_sync`; mai pilotato da logica combinatoria |
| Enable e clear dei registri | sincroni, dentro `ff_d`; il clear ha priorità (enable = stall, clear = flush); niente clock gating scritto a mano |

### Aperte (le discutiamo una alla volta)

- Obiettivo finale: GDS per studio, oppure tapeout reale?
- PDK: sky130, IHP SG13G2 o gf180mcu?
- Frequenza di clock obiettivo
- BTB: contatori a 2 o 3 bit; quali salti inserire (`JAL`, `JALR`)
- Cache: dimensione, linea, associatività, politica di scrittura (proposta in `architecture.md`)
- Organizzazione dei segnali di controllo lungo la pipeline
- Moltiplicatore e divisore: struttura e numero di cicli
- Quali blocchi descrivere in stile strutturale
- Gestione di `ECALL`, `EBREAK` ed eccezioni

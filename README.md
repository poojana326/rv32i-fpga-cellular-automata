# Single-Cycle RV32I RISC-V SoC & Interactive 1D Cellular Automaton on FPGA

A custom **32-bit single-cycle RISC-V (`RV32I`) processor and Memory-Mapped I/O (MMIO) SoC** written in SystemVerilog, synthesized and deployed on a **Digilent Nexys 4 (Xilinx Artix-7 `xc7a100tcsg324-1`)** FPGA, running an interactive **16-cell 1D Cellular Automaton game** in bare-metal RISC-V machine code.

---

## Key Highlights

- **Full Single-Cycle RV32I Microarchitecture:** Implements R-type, I-type, Load/Store (`LW`/`SW`), all 6 signed/unsigned conditional branches (`BEQ`, `BNE`, `BLT`, `BGE`, `BLTU`, `BGEU`), upper-immediate instructions (`LUI`, `AUIPC`), and direct/indirect jumps (`JAL`, `JALR`).
- **Memory-Mapped I/O (MMIO) Subsystem:** Word-aligned address decoding bridging instruction ROM, distributed data RAM, 16 slide switches, 5 directional push-buttons, 16 user LEDs, and an 8-digit time-multiplexed 7-segment hexadecimal display driver.
- **Bare-Metal Interactive Firmware:** 96-instruction RISC-V program implementing toroidal (wrap-around) Wolfram Elementary Cellular Automata (Rule 30, Rule 170, Rule 110, Rule 56) with software rising-edge button detection, live rule switching, single-stepping, auto-play timer control, and generation tracking.
- **Self-Checking Verification & EDA Automation:** SystemVerilog unit & SoC-level assertion testbenches (`tb/`) paired with a reproducible Vivado batch Tcl flow (`scripts/build.tcl`).

---

## System Architecture

```mermaid
flowchart LR
    subgraph Core["RISCV_MMC (Single-Cycle RV32I Core)"]
        PC["ProgramCounter"] --> ADD4["PC + 4 / Target Mux"]
        PC --> DEC["Decoder & PC_Logic"]
        DEC --> EXT["Immediate Extend (I/S/B/U/J)"]
        DEC --> RF["RegFile (32 x 32-bit)"]
        RF --> ALU["32-bit ALU + Flags {eq, lt, ltu}"]
        EXT --> ALU
        ALU --> WB["Writeback Mux (ALU / MEM / PC+4)"]
        WB --> RF
        ALU --> PCL["Branch / Jump Resolution"]
        PCL --> ADD4
        ADD4 --> PC
    end

    subgraph SoC["TOP_MMC (SoC Memory & MMIO Bus)"]
        IROM["Instruction ROM (256 x 32b)"]
        DRAM["Distributed Data RAM (256 x 32b)"]
        SW["16x Slide Switches (0x2404)"]
        BTN["5x Push Buttons (0x2408)"]
        LED["16x User LEDs (0x2400)"]
        SSEG["8-Digit 7-Seg Driver (0x2418)"]
    end

    PC -->|PC| IROM
    IROM -->|instr| DEC
    ALU -->|mem_addr| DRAM
    ALU -->|mem_addr| LED
    ALU -->|mem_addr| SSEG
    DRAM -->|mem_read_data| WB
    SW -->|mem_read_data| WB
    BTN -->|mem_read_data| WB
```

---

## Supported RV32I Instruction Set

| Format | Opcode | Instructions Supported | Datapath Operation |
| :--- | :---: | :--- | :--- |
| **R-Type** | `0x33` | `ADD`, `SUB`, `SLL`, `SLT`, `SLTU`, `XOR`, `SRL`, `SRA`, `OR`, `AND` | `rd <- rs1 op rs2` |
| **I-Type (ALU)** | `0x13` | `ADDI`, `SLLI`, `SLTI`, `SLTIU`, `XORI`, `SRLI`, `SRAI`, `ORI`, `ANDI` | `rd <- rs1 op sext(imm12)` |
| **I-Type (Load)** | `0x03` | `LW` | `rd <- MEM[rs1 + sext(imm12)]` |
| **S-Type (Store)** | `0x23` | `SW` | `MEM[rs1 + sext(imm12)] <- rs2` |
| **B-Type (Branch)** | `0x63` | `BEQ`, `BNE`, `BLT`, `BGE`, `BLTU`, `BGEU` | `if (cond) PC <- PC + sext(imm13)` |
| **U-Type** | `0x37`, `0x17` | `LUI`, `AUIPC` | `rd <- imm20 << 12` (+ `PC` for `AUIPC`) |
| **J-Type / I-Jump** | `0x6F`, `0x67` | `JAL`, `JALR` | `rd <- PC + 4; PC <- target` |

---

## Memory & MMIO Address Map

| Address Range | Access | Peripheral / Region | Description |
| :--- | :---: | :--- | :--- |
| `0x0000_0000 - 0x0000_03FC` | R | Instruction ROM | 256 x 32-bit words (`AA_IROM.mem`); out-of-range returns `0xBAAAAAAD` |
| `0x0000_2000 - 0x0000_23FC` | R/W | Data Memory (DRAM) | 256 x 32-bit words (`AA_DMEM.mem`); stores 4 Wolfram rule lookup tables |
| `0x0000_2400` | W | User LEDs (`led[15:0]`) | Displays live 16-cell automaton bitvector |
| `0x0000_2404` | R | Slide Switches (`sw[15:0]`) | 16-bit initial cell seed (`sw[15:14]` also selects initial rule `0..3`) |
| `0x0000_2408` | R | Push Buttons (`[4:0]`) | `{27'b0, btnC, btnU, btnL, btnR, btnD}` |
| `0x0000_2418` | W | 7-Segment Display (`seg`, `an`) | `{16'b0, rule_id[3:0], generation_count[11:0]}` in hexadecimal |

---

## FPGA Post-Place & Route PPA Summary

Synthesized, placed, and routed on **Xilinx Artix-7 (`xc7a100tcsg324-1`, speed grade `-1`)** in Xilinx Vivado:

| Metric Category | Resource / Parameter | Result | Available / Target | Utilization / Slack |
| :--- | :--- | :---: | :---: | :---: |
| **Area (Logic)** | Slice LUTs (Total) | **589** | 63,400 | **0.93%** |
| | — LUT as Logic | 413 | 63,400 | 0.65% |
| | — LUT as Distributed RAM | 176 | 19,000 | 0.93% |
| **Area (Sequential)** | Slice Flip-Flops | **112** | 126,800 | **0.09%** |
| | Latches Inferred | **0** | — | Clean combinational decode |
| | F7 / F8 Multiplexers | 68 / 32 | 31,700 / 15,850 | 0.21% / 0.20% |
| | Block RAM / DSP48E1 | 0 / 0 | 135 / 240 | 0.00% |
| **Timing (100 MHz)** | System Clock (`sys_clk_pin`) | **10.000 ns** | 100.00 MHz (CPU @ 6.25 MHz) | **WNS: +8.434 ns / WHS: +0.247 ns** |
| **Power (Routed)** | Total On-Chip Power | **110 mW** | `Tj = 25.5 °C` | **13 mW Dynamic / 97 mW Static** |
| | — Supply Rail Current | `Vccint` (1.0V): 28 mA | `Vccaux` (1.8V): 18 mA | `Vcco33` (3.3V LVCMOS33): 4 mA |

---

## Interactive 1D Cellular Automaton Game Controls

The firmware ([firmware/cellular_automata.s](firmware/cellular_automata.s)) evolves a 16-cell circular ring across `led[15:0]` using one of four Wolfram Elementary Cellular Automaton lookup tables stored in data memory:
- **Rule 0 (`0x2000`):** Wolfram **Rule 30** (class-3 chaotic / pseudo-random patterns)
- **Rule 1 (`0x2020`):** Wolfram **Rule 170** (directional shift wave)
- **Rule 2 (`0x2040`):** Wolfram **Rule 110** (class-4 localized structures, Turing-complete)
- **Rule 3 (`0x2060`):** Wolfram **Rule 56** (propagating gliders)

| Board Control | Function |
| :--- | :--- |
| `sw[15:0]` | Sets the 16-bit seed pattern (`sw[15:14]` also picks the startup rule on reset) |
| `btnU` (Up) | **Single-Step:** Advances the cellular automaton by exactly 1 generation |
| `btnL` (Left) | **Play / Pause:** Toggles continuous evolution (`50,000`-loop software delay per step) |
| `btnR` (Right) | **Next Rule:** Cycles live through Rules `0 -> 1 -> 2 -> 3 -> 0` |
| `btnD` (Down) | **Reload Seed:** Reloads `sw[15:0]` onto the grid and clears the generation counter |
| `btnC` (Center) | **Soft Reset:** Reloads both seed and startup rule from `sw[15:0]` |
| `btnCpuReset` | **Hardware Reset:** Active-low synchronous CPU reset (`PC <- 0x0000_0000`) |

---

## Repository Structure

```text
.
├── rtl/
│   ├── Top_MMC.sv            # FPGA top-level SoC wrapper (ROM, RAM, MMIO, clock divider)
│   ├── RISCV_MMC.sv          # Single-cycle RV32I processor core
│   ├── Decoder.sv            # Main control & ALU opcode/funct decoder
│   ├── ALU.sv                # 32-bit 10-op ALU with signed/unsigned comparison flags
│   ├── Extend.sv             # Immediate sign-extender (I, S, B, U, J formats)
│   ├── PC_Logic.sv           # Branch condition evaluator & next-PC selector
│   ├── ProgramCounter.sv     # Parameterized 32-bit program counter register
│   ├── RegFile.sv            # 32 x 32-bit dual-read, single-write register file
│   └── SevenSegDecoder.sv    # Time-multiplexed 8-digit 7-segment display controller
├── firmware/
│   ├── cellular_automata.s   # Documented RV32I assembly source for the 1D CA game
│   ├── AA_IROM.mem           # Assembled 32-bit hex instruction ROM image
│   └── AA_DMEM.mem           # Initial data RAM image containing 4 Wolfram rule LUTs
├── tb/
│   ├── tb_decoder_extend.sv  # Self-checking unit testbench for RV32I decode & immediates
│   └── tb_riscv_selfcheck.sv # End-to-end self-checking SoC + firmware assertion testbench
├── constraints/
│   └── Nexys4_Master.xdc     # Pinout & 100 MHz LVCMOS33 constraints for Nexys 4 (Artix-7)
└── scripts/
    └── build.tcl             # Automated Vivado batch build & PPA reporting script
```

---

## Building & Running Simulation

### Automated Batch Build (Xilinx Vivado)
Run synthesis, place-and-route, PPA report generation, and bitstream creation from the project root:
```bash
vivado -mode batch -source scripts/build.tcl
```
Generated bitstreams and post-route reports (`utilization_placed.rpt`, `timing_summary_routed.rpt`, `power_routed.rpt`) are written to `build/`.

### RTL Verification
In Vivado GUI or batch mode, run `tb_decoder_extend` for instruction decode verification or `tb_riscv_selfcheck` (which sets `SIMULATION = 1` to bypass the hardware clock divider) to execute self-checking assertions verifying boot MMIO initialization, toroidal Rule 30 cellular evolution (`0x0001 -> 0x8003`), and live rule switching.

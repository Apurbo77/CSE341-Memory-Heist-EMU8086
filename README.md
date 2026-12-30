<h1 align="center"><img src="docs/images/banner.svg" width="100%" alt="Memory Heist"></h1>

<p align="center">
  <img src="docs/images/cpu.svg" alt="8086 CPU">
  <img src="docs/images/lang.svg" alt="Assembly">
  <img src="docs/images/os.svg" alt="DOS">
  <img src="docs/images/version.svg" alt="Version 4.4">
</p>

<p align="center">
  <strong>Four corrupted words. Three lives. Twenty-five moves.</strong><br>
  Repair a 4×4 memory grid in EMU8086, then take on two tougher levels.
</p>

<p align="center">
  <a href="#quick-start">Run the game</a> ·
  <a href="#memory-map">Play a puzzle</a> ·
  <a href="#controls">Controls</a> ·
  <a href="#levels">Levels</a> ·
  <a href="#inside-the-game">How it works</a> ·
  <a href="#contributors">Team</a> ·
  <a href="./Memory-Heist.docx.pdf">Report</a>
</p>

## Gameplay

![Level 1 gameplay showing a checkpoint, an XOR repair, a restore and two recovered words](docs/images/gameplay.gif)

Watch offset `02h` turn cyan, then red again when the checkpoint is restored. The second pass ends with two repaired words and **200 points**.

<details>
<summary>View still frames and replay the sequence</summary>

| [Opening board](docs/images/start.png) | [Two repairs](docs/images/recovered.png) |
| --- | --- |
| ![Initial board with 25 moves](docs/images/start.png) | ![Recovered words at 02h and 0Ch](docs/images/recovered.png) |

From a fresh game, press `P → 3 → R → 3 → S → D → 3`. The GIF and stills show the text buffer from an EMU8086 build running in Unicorn, with the characters rendered in a modern monospace font.

</details>

## Quick start

1. Clone or download this repository and open [CSE341_07_Group04.asm](./CSE341_07_Group04.asm) in EMU8086.
2. Select **Emulate**, then **Run**. The game starts in level 1 with offset `0002h` selected.
3. Press the key for your [first repair](#first-repair) or click the corresponding instruction button. A correct result turns the word cyan.
4. Follow the **TGT** field for each red word. Press **P** before exploring unfamiliar cells. Some green cells hide traps.

The puzzles on this page reveal answers when clicked. The full game runs in EMU8086.

## Features

| Game mechanic | What you can do |
| --- | --- |
| Memory recovery | Use arithmetic and bitwise instructions to match a 16-bit target. |
| Register mode | Experiment with AX, BX, CX and DX, then store the result when ready. |
| Live flags | Watch ZF, CF, SF and OF after an operation. |
| Checkpoints | Save up to three snapshots and restore the most recent one first. |
| Address locks | Calculate a physical address to uncover a repair or earn bonus points. |

## Memory map

Pick a **red word** for a repair puzzle or a **yellow lock** for an address challenge. The labels are hexadecimal byte offsets. Green cells can hide traps.

| +00 | +02 | +04 | +06 |
| :---: | :---: | :---: | :---: |
| 🟩 00 | [🟥 02](#first-repair) | 🟩 04 | 🟩 06 |
| [🟨 08](#bonus-lock) | 🟩 0A | [🟥 0C](#second-repair) | 🟩 0E |
| 🟩 10 | 🟩 12 | [🟨 14](#address-challenge) | [🟥 16](#third-repair) |
| [🟥 18](#fourth-repair) | 🟩 1A | 🟩 1C | 🟩 1E |

### First repair

Try the opening move right here. You're in **MEM** mode with the second word selected. Which instruction turns `00A5h` into `005Ah` in one move? **Expand your choice** to check it.

`AX = 00A5h` · `BX = 00FFh` · `CX = 000Fh` · `DX = 0001h`

<details>
<summary>1 · ADD with CX</summary>

`00A5h + 000Fh = 00B4h`. The target is smaller. Try an instruction that flips bits.

</details>

<details>
<summary>3 · XOR with BX</summary>

**Recovered! +100 points.** The mask `00FFh` flips just the low byte. The high byte stays zero.

```text
      00000000 10100101    00A5h
 XOR  00000000 11111111    00FFh
      -----------------
      00000000 01011010    005Ah
```

Try the same mask on `0055h`. Can you predict the result before you press the key?

</details>

<details>
<summary>5 · NOT</summary>

`NOT 00A5h = FF5Ah`. The low byte matches, but NOT flips all 16 bits. Look for a mask that leaves the high byte alone.

</details>

### Second repair

At `0Ch`, turn `0055h` into `00AAh`. Which register holds the mask that flips the low byte?

<details>
<summary>Reveal the register and instruction</summary>

BX starts at `00FFh`. In MEM mode, press **3** for `0055h XOR 00FFh = 00AAh`.

</details>

### Third repair

At `16h`, the word is `0012h`. Predict the result of pressing **3** with the default operands.

<details>
<summary>Check the result</summary>

`0012h XOR 00FFh = 00EDh`. The low byte changes from `00010010` to `11101101`.

</details>

### Fourth repair

At `18h`, turn `003Ch` into `0033h`. Which bits should flip?

<details>
<summary>Show a register-mode solution</summary>

Only the lowest four bits change, so use CX's default value of `000Fh`. Starting in MEM mode on this word, press `E → 6 → L → H → 3 → K` to load AX, XOR it with CX and store the result.

</details>

### Bonus lock

In level 1, what physical address corresponds to `1000:0008`?

<details>
<summary>Check the address</summary>

`1000h × 10h + 0008h = 10008h`. Solving this optional lock earns **25 points**.

</details>

[Return to the map](#memory-map) · [Try the level 3 lock](#address-challenge)

## Controls

Click a cell to select it or use the keyboard. The on-screen buttons also support operations, checkpoints, unlocking and quitting.

| Key | Action |
| --- | --- |
| **W A S D** | Move up, left, down or right |
| **1 2 3 4 5** | ADD, SUB, XOR, AND or NOT, respectively |
| **E** | Switch between memory and register modes |
| **P / R** | Save a checkpoint (PUSH) or restore the latest one (POP) |
| **U** | Unlock a yellow cell. Choose **1–3** or press **Esc** to cancel |
| **Q** | Quit the mission |

<details>
<summary><strong>MEM mode</strong> · Change a red word directly</summary>

AX follows the selected word. ADD, SUB and AND use CX. XOR uses BX. NOT flips the selected word's 16 bits.

| Key | Action |
| --- | --- |
| **B / C** | Copy AX into BX or CX |
| **M / N** | Write BX or CX into the selected red word |
| **T** | Reset BX to `00FFh`, CX to `000Fh` and DX to `0001h` |

</details>

<details>
<summary><strong>REG mode</strong> · Calculate in registers before writing to memory</summary>

Press **E** to enter REG mode. Moving across the grid now preserves all four registers. Choose a destination and a source, then use **1–5** to update the destination. NOT uses only the destination.

| Register | AX | BX | CX | DX |
| --- | --- | --- | --- | --- |
| Destination | **6** | **7** | **8** | **9** |
| Source | **F** | **G** | **H** | **J** |

- **L** loads the selected unlocked word into the destination.
- **V** copies the source into the destination (MOV).
- **K** writes the destination to the selected red word.

**Try it on the opening word** — press `E → 6 → L → G → 3`. Compare AX with TGT, then press `K` to commit the repair. This uses two moves, one for XOR and one for the store.

</details>

## Levels

Each level starts with **3 HP**, **3 restores** and space for **3 checkpoints**. Restoring consumes the newest checkpoint first. Running out of HP or moves ends the mission.

| Level | Segment | Moves | Repairs | Required lock offsets |
| --- | --- | ---: | ---: | --- |
| 1 | `1000h` | 25 | 4 | Both optional |
| 2 | `2000h` | 18 | 5 | `0014h` |
| 3 | `2FFFh` | 15 | 6 | `0008h` and `0014h` |

- 🟥 **Corrupt** — match TGT to turn the word 🟦 **cyan** and earn **100 points**.
- 🟨 **Locked** — a required lock turns red when solved. An optional lock awards **25 points** immediately.
- 🟩 **Green** — safe words and hidden traps look alike. Selecting a trap turns it 🟪 **magenta** and costs **1 HP and 1 move** the first time.

## Address challenge

You're at level 3's second lock, `2FFF:0014`. Which physical address opens it? Each submitted answer costs one move in the game.

<details>
<summary>Show a hint</summary>

Multiply the segment by `10h` (16 decimal), then add the byte offset. The offset is already in bytes.

</details>

<details>
<summary>30002h</summary>

Two bytes short. That is the preceding word at offset `0012h`. Try adding the entire offset again.

</details>

<details>
<summary>30004h</summary>

**Unlocked.** `2FFFh × 10h = 2FFF0h`, then `2FFF0h + 0014h = 30004h`. The cell turns red. It still needs a repair.

</details>

<details>
<summary>30014h</summary>

This would work for segment `3000h`. The actual segment starts 16 bytes earlier.

</details>

## Inside the game

[Assembly source](./CSE341_07_Group04.asm) · [Project report (PDF)](./Memory-Heist.docx.pdf)

| What to explore | Where to start |
| --- | --- |
| Initial grid, hidden traps and targets | [Memory tables](./CSE341_07_Group04.asm#L102-L107) |
| How a repair earns points | [STORE_RESULT](./CSE341_07_Group04.asm#L904-L925) |
| Saving and restoring game state | [OP_PUSH_CHK and OP_POP_CHK](./CSE341_07_Group04.asm#L1121-L1199) |
| How the game handles a physical address wider than 16 bits | [MAKE_CHOICES](./CSE341_07_Group04.asm#L1614-L1655) |
| Register operations and CPU flags | [REG_ALU](./CSE341_07_Group04.asm#L1739-L1773) and [UPDATE_FLAGS](./CSE341_07_Group04.asm#L872-L903) |

### Game loop

```mermaid
flowchart TD
    A[Initialize level] --> B[Read keyboard or mouse]
    B --> C[Apply action and refresh display]
    C --> D{Quit requested?}
    D -->|Yes| Q[Exit]
    D -->|No| E{All repairs complete?}
    E -->|No| F{HP and moves left?}
    F -->|Yes| B
    F -->|No| G[Mission failed]
    E -->|Yes| H{Level 3?}
    H -->|Yes| I[Victory]
    H -->|No| J[Advance one level]
    J --> A
```

### Learning outcomes

- **Bit masks** — compare XOR with NOT and explain why only one keeps the high byte unchanged in the opening puzzle.
- **Flags** — distinguish unsigned carry from signed overflow by comparing CF and OF after addition.
- **Segmented addressing** — convert a segment and byte offset to a physical address and trace the carry into DX.
- **Stack order** — save two different board states and predict which one POP restores first.
- **Text-mode graphics** — trace how a row and column become a video-memory offset using `row × 160 + column × 2`.

## Contributors

**BRAC University · CSE341 Microprocessors · Section 07 · Group 04**

| Team member | Responsibilities from the [project report](./Memory-Heist.docx.pdf) |
| --- | --- |
| Apurbo Kumar Bhaket | Interface, grid navigation, mouse controls and address decoding |
| MD. Fahim Abdullah Kayfe Khan | Corrupted word recovery, registers and memory operations |
| Tasmim Ratri | Checkpoints, traps, levels and scoring |

---

<p align="center">
  <code>&gt; MEMORY HEIST v4.4</code><br>
  <a href="#top">Back to top ↑</a> · <a href="#memory-map">Replay the puzzles</a> · <a href="./CSE341_07_Group04.asm">View source</a>
</p>

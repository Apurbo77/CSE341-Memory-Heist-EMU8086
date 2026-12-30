# Memory Heist

**v4.4 · 8086 Assembly · EMU8086**

BRAC University · CSE341 Microprocessors · Section 07 · Group 04

Repair a 4×4 grid of 16-bit words before you run out of moves or HP. Each red word has a target value. Pick an instruction, watch the registers and flags change, and uncover the locks that stand between you and the next level.

[Play a puzzle](#first-repair) · [Run the game](#quick-start) · [Controls](#controls) · [Levels](#levels) · [Try a lock](#address-challenge) · [Explore the code](#inside-the-game)

## First repair

Try the opening move right here. You're in **MEM** mode with the second word selected. Which instruction turns `00A5h` into `005Ah` in one move? **Expand your choice** to check it.

```text
 LEVEL 1     HP  3     MOVES  25     RECOVERED  0/4

  0010   [00A5]   0022    0000       AX  00A5
  LOCK    0044    0055    0066       BX  00FF
  0077    0000    LOCK    0012       CX  000F
  003C    0088    0000    0001       DX  0001

 SELECTED  1000:0002                 TGT 005A
```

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

## Quick start

1. Clone or download this repository and open [CSE341_07_Group04.asm](./CSE341_07_Group04.asm) in EMU8086.
2. Select **Emulate**, then **Run**. The game starts in level 1 with offset `0002h` selected.
3. Press the key for your [first repair](#first-repair) or click the corresponding instruction button. A correct result turns the word cyan.
4. Follow the **TGT** field for each red word. Press **P** before exploring unfamiliar cells. Some green cells hide traps.

The puzzles on this page reveal answers when clicked. The full game runs in EMU8086.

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

[Back to top ↑](#memory-heist)

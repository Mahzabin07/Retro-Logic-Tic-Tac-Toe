# Retro-Logic Tic-Tac-Toe – 8051 Handheld Game

A retro-style **handheld Tic-Tac-Toe game** for the **AT89C51 (8051) microcontroller**, written entirely in **8051 Assembly Language** and simulated in **Proteus**.
You play **X** against a rule-based **AI (O)**. Moves are entered on a keypad, and the board and result are shown on a **16×4 character LCD (LM041L)**.

📄 **Project report:** [4705_cep_261201_012700.pdf](4705_cep_261201_012700.pdf)

## Features

- **Player vs AI:** you are **X**, and the microcontroller replies instantly as **O**.
- **Keypad input:** keys **1–9** map to the nine board cells. All other keys are ignored.
- **Move validation:** pressing an occupied cell is ignored, and the game waits for a free cell.
- **Debounced keypad scanning:** each key press is confirmed twice, and the game waits for the key to be released.
- **Win and draw detection:** all 8 lines (3 rows, 3 columns, 2 diagonals) are checked from a lookup table.
- **LCD display:** a title on line 1 and the board on lines 2–4. At the end the title is replaced by `X WINS!`, `O WINS!` or `DRAW!`.

## How to play

Press the key for the cell you want:

```
 1 | 2 | 3
---+---+---
 4 | 5 | 6
---+---+---
 7 | 8 | 9
```

1. Power on. The LCD shows `TIC TAC TOE` and an empty board.
2. Press **1–9** to place your **X**.
3. The AI immediately places its **O**, and the board updates.
4. Play continues until someone completes a line or all 9 cells are filled.
5. Press **Reset** to start a new game.

## AI strategy

The AI checks the following rules in order and plays the first one that applies:

1. **Win:** complete a line where it already has two **O**s.
2. **Block:** block a line where you have two **X**s.
3. **Centre:** take cell 5.
4. **Corner:** take cell 1, 3, 7 or 9.
5. **Any:** take the first free cell.

The same `FIND_LINE` routine handles both *win* and *block*, depending on whether it is called with `O` or `X`. A rule-based AI is used instead of minimax to keep the code small for the AT89C51's 4 KB ROM.

## Hardware

| Component | Details |
|---|---|
| Microcontroller | AT89C51 (8051, 4 KB ROM, 128 B RAM) |
| Clock | 12 MHz crystal with 2 × 22 pF capacitors |
| Reset | RC power-on reset circuit |
| Input | Push-button keypad (keys 1–9) scanned as a row/column matrix |
| Pull-ups | 10 kΩ resistor pack (RESPACK-8) on the keypad columns |
| Display | LM041L 16×4 character LCD in 8-bit mode |
| Power | 2 × AA batteries (as proposed in the report) |

### Pin connections

| Pin(s) | Connected to |
|---|---|
| P1.0 – P1.7 | LCD data D0–D7 |
| P0.0 | LCD RS |
| P0.1 | LCD RW |
| P0.2 | LCD EN |
| P3.0 – P3.3 | Keypad rows (outputs, driven low one at a time) |
| P2.0 – P2.3 | Keypad columns (inputs with 10 kΩ pull-ups) |

## Software design

### Program flow

```
START → initialise ports → LCD_INIT → show title → clear board
  └─► MAIN_LOOP
        DISPLAY_BOARD
        PLAYER_INPUT   (wait for key 1–9 on an empty cell, place X)
        CHECK_GAME     → game over? → GAME_OVER
        AI_MOVE        (place O)
        CHECK_GAME     → game over? → GAME_OVER
        repeat
```

### Memory map (internal RAM)

| Address | Name | Content |
|---|---|---|
| `50H–58H` | `BOARD` | 9 cells: `' '` empty, `'X'` or `'O'` (stored as ASCII so they can be sent straight to the LCD) |
| `61H` | `MOVES` | Number of moves played (9 means a draw if nobody has won) |
| `62H` | `STATE` | 0 = playing, 1 = X wins, 2 = O wins, 3 = draw |
| `63H` | `TEMP` | Mark being checked by the win and AI routines |
| `64H` | `INDEX` | Selected cell index (0–8) |
| `68H` | `KEY_TEMP` | Last key read, used for debouncing |
| `70H` | – | Stack pointer start |

### Main routines

| Routine | Purpose |
|---|---|
| `KEYPAD_SCAN` | Drives each row low and reads the columns; returns 1–9, or `FFH` if no key is pressed |
| `PLAYER_INPUT` | Debounces the key, checks that the cell is empty, places X and waits for release |
| `AI_MOVE` | Chooses and places the AI's O using the priority rules above |
| `FIND_LINE` | Finds a line with two given marks and an empty third cell, and fills it with O |
| `CHECK_GAME` / `CHECK_WIN` | Checks all 8 lines in `WIN_TABLE` for X or O, then checks for a draw |
| `DISPLAY_BOARD` | Draws the 3×3 board on LCD lines 2–4 in the format `X\|O\|X` |
| `GAME_OVER` | Shows the result on line 1 and stops |
| `LCD_INIT`, `LCD_CMD`, `LCD_DATA`, `LCD_STRING` | Low-level LCD driver |

## Running the simulation

1. **Build the HEX file.** In **Keil µVision**, create a project for the **AT89C51**, add `cep.asm`, tick *Options → Output → Create HEX File*, and click **Build**. This produces `cep.hex`.
2. **Open the Proteus project.** Open `New-Project.pdsprj` in **Proteus 8**.
3. **Load the program.** Double-click the AT89C51, set **Program File** to your `cep.hex`, and check that **Clock Frequency** is 12 MHz. The project still points to the HEX file's location on the computer where it was created, so this step is required.
4. **Run** the simulation and press keys 1–9 to play.

## Power and cost (from the report)

| Item | Value |
|---|---|
| Average current | ≈ 18 mA |
| Battery life | About 110–140 hours on 2 × AA (2000–2500 mAh) |
| Prototype cost | ≈ 496.70 BDT |

## Limitations and future work

- The AI is rule-based rather than minimax, so it can be beaten.
- After a game ends, a reset is needed to play again.
- There is no sound.
- The report also describes a **Player vs Player** mode with a mode-selection menu. This firmware version includes Player vs AI only.
- Possible upgrades include a minimax AI, a buzzer, score tracking in EEPROM, a graphical display and a turn timer.

## Repository contents

| File | Description |
|---|---|
| `cep.asm` | Complete 8051 assembly source code |
| `New-Project.pdsprj` | Proteus simulation project (schematic) |
| `4705_cep_261201_012700.pdf` | Project report: architecture, I/O selection, hardware and software design, AI, power and cost analysis |

Complex Engineering Problem (CEP), Department of Electrical and Electronic Engineering, Islamic University of Technology (IUT)

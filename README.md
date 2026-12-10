# Brave Fencer Musashi – Practice Patch

A practice patch for **Brave Fencer Musashi (USA)** on PlayStation, made for speedrun practice. It adds an in-game practice menu, on-screen displays (position, speed, ground, RNG, EXP, SWS RNG, controller input), area and boss restarts, partial save states (not full emulator save states), and position save/load.

This repository contains two patches, each with the **complete source** needed to rebuild it from scratch:

- **Practice Patch**, the main patch: **v1.0.17** (with the INPUT display) and **v1.0.14** (without it), each with the Practice menu on **L3** or on **L1+L3**.
- **[Collision Viewer v0.6](#collision-viewer)**, a separate research tool that draws the game's collision geometry and hitboxes.

The two are separate patches. Apply only one of them.

It does not contain the game. You need your own copy of the original disc.

## Download

| Patch | File |
|---|---|
| Practice Patch **v1.0.17**, with INPUT display, menu on L3 | [`patches/BFM_Practice_v1.0.17.xdelta`](patches/BFM_Practice_v1.0.17.xdelta) |
| Practice Patch **v1.0.17**, with INPUT display, menu on **L1+L3** | [`patches/BFM_Practice_v1.0.17_MenuL1L3.xdelta`](patches/BFM_Practice_v1.0.17_MenuL1L3.xdelta) |
| Practice Patch **v1.0.14**, without INPUT display, menu on L3 | [`patches/BFM_Practice_v1.0.14.xdelta`](patches/BFM_Practice_v1.0.14.xdelta) |
| Practice Patch **v1.0.14**, without INPUT display, menu on **L1+L3** | [`patches/BFM_Practice_v1.0.14_MenuL1L3.xdelta`](patches/BFM_Practice_v1.0.14_MenuL1L3.xdelta) |
| Collision Viewer **v0.6** | [`patches/BFM_CollisionView_v0.6.xdelta`](patches/BFM_CollisionView_v0.6.xdelta) |

v1.0.17 is v1.0.14 plus the INPUT option. In each version, the two variants differ only in the button that opens the Practice menu. Older versions are kept in [`patches/older/`](patches/older/) (Practice v1.0.13).

## Required original file

Apply the patch to **Track 1** of the Redump-style BIN/CUE dump of *Brave Fencer Musashi (USA)*:

| | |
|---|---|
| File | `Brave Fencer Musashi (Track 1).bin` |
| Size | 364,846,944 bytes |
| SHA-1 | `b44f0f0a19936f23b26188b658e13201a6a9c211` |
| MD5 | `838e9ecf8b4e4810f3f82228b40e77d8` |
| CRC32 | `C238191B` |

Patched result SHA-1:

| Patch | SHA-1 of the patched Track 1 |
|---|---|
| Practice v1.0.17 | `81f690aa1450a73ad9bd708b2012b7890be448b9` |
| Practice v1.0.17, menu on L1+L3 | `ffe6454ab35a8f8b5b27899c338a3bd72cee11b5` |
| Practice v1.0.14 | `493ffdb566b44ce546d04893d190066045aab271` |
| Practice v1.0.14, menu on L1+L3 | `5c7e183375c55219a8eb0ce73478e76d3c0a87c0` |
| Practice v1.0.13 (older) | `58390d42c6d531f502e212156eaa18eb35f445df` |
| Collision Viewer v0.6 | `1e7ee89e0546ddc3dadcf80f980f892cd41487e9` |

Tracks 2–4 (audio) and the `.cue` are **not** modified; keep them next to the patched Track 1.

## How to patch

1. Check that your Track 1 matches the SHA-1 above.
2. Apply the `.xdelta` to Track 1 with any xdelta3 tool:
   - Web: [Rom Patcher JS](https://www.marcrobledo.com/RomPatcher.js/)
   - Windows: Delta Patcher / xdeltaUI
   - Command line: `xdelta3 -d -s "Brave Fencer Musashi (Track 1).bin" BFM_Practice_v1.0.17.xdelta "Brave Fencer Musashi (Track 1).bin.new"`
3. Replace (or rename) Track 1 with the patched file so the `.cue` still points to it, and load the `.cue` in your emulator.

## Controls (v1.0.14 and v1.0.17)

| Combo | Action |
|---|---|
| **L3** (**L1 + L3** in the L1+L3 variant) | Open / close the Practice menu (ignored while the game's START pause menu is open) |
| **L1 + SELECT** | Restart the current area from the entrance you used (in a boss fight: restart the fight) |
| **L1 + START** | Save state to the selected slot |
| **R3** | Load the selected slot |
| **L2 + START** | Quick save status |
| **L2 + SELECT** | Quick load status |
| **R1 + START** | Save position |
| **R1 + SELECT** | Load position |

Inside the menu: **Up/Down** move the cursor, **Cross** (or **Left/Right**) toggles or activates the selected row, and **Circle** or **Triangle** close the menu.

### What a save state stores

Each slot stores the area/scene, position, camera, HP/BP, items, flags and RNG. Loading a slot reloads the area. In a boss room, and in rooms whose intro event always plays, the room restarts from its intro with the saved HP/BP/items.

## Practice menu

| Item | Description |
|---|---|
| POS | Show Musashi's position |
| SPD | Show horizontal and vertical speed (vertical is 0 on the ground) |
| GND | Show the last safe ground position |
| RNG | Show RNG |
| EXP | Show level and EXP for Body, Mind, Fusion and Lumina, e.g. `BODY LV12 5/487` (`MAX` at the level cap) |
| SWS RNG | Show `SWS RNG b (nn)`: b is bit 0x40 of the frame counter, nn is the frames until it flips |
| INPUT | v1.0.17 only. Show the controller input at the top right: each button's label appears while it is held, and the left analog stick appears as a 3×3 grid with its X/Y values while it is moved |
| SAVE 1 / SAVE 2 | Save state to slot 1 / 2 |
| LOAD 1 / LOAD 2 | Load state from slot 1 / 2 |
| SLOT | Select the slot used by the combos (`SLOT 1` / `SLOT 2`) |
| DEBUG | Open the game's leftover CHECK LIST debug menu ⚠️ |
| TITLE | Return to the title screen |

> ⚠️ **Warning:** the DEBUG menu is a leftover from development. Using it may crash or freeze the game.

The loading screen says **NOW PRACTICING...** so you can tell at a glance that the patch is applied.

## Compatibility

- **Tested:** Beetle PSX (Mednafen PSX core), DuckStation.
- **Not tested yet:** real hardware.

## Changes in v1.0.17

- **New INPUT option** in the Practice menu (below SWS RNG): shows the buttons you are holding and the left analog stick at the top right of the screen. v1.0.14 stays available for anyone who prefers the patch without it.

## Changes in v1.0.14

- **Position load fix:** R1+SELECT now restores all the saved player model values. Before, one of them was reset (normally to 0) instead of restored. See [the details](docs/practice/MEMORY_MAP.md#5-fixed-in-v1014-position-save-word-posloadfix).
- **New variant** with the Practice menu on L1+L3 instead of L3, so L3 alone stays free.

## Collision Viewer

A separate patch that draws the collision geometry of the current room over the game: floors, walls, ceilings, object boxes and Musashi, plus the sword hitbox and enemy attacks. It is a research tool for routing and glitch hunting. It **cannot be combined** with the Practice Patch, because both use the same free memory.

| Combo | Action |
|---|---|
| **L1 + SELECT** | Turn the viewer on and open its menu (the same combo, L3 or Triangle closes the menu) |
| **L3** (menu closed) | Toggle the viewer on/off |
| **R3** (menu closed) | Change the drawing radius (2 → 3 → 1) |

Menu rows: FLOORS, WALLS, CEILINGS, OBJECTS, MUSASHI, SWORD, ATTACKS, RADIUS, FILL. Up/Down move. On the first seven rows, Cross toggles the layer and Left/Right change its colour. On RADIUS and FILL, Cross/Left/Right change the value. Boss attacks use their own code, so ATTACKS does not show them.

It works with 2 MB RAM. With an emulator's 8 MB RAM option it uses larger drawing buffers. It is meant for emulators, not real hardware.

## Building from source

Everything needed to rebuild every patch from a clean Track 1 is here, and the results are byte-identical to the releases:

```
python3 tools/build.py "Brave Fencer Musashi (Track 1).bin" --patch practice --xdelta               # v1.0.17
python3 tools/build.py "Brave Fencer Musashi (Track 1).bin" --patch practice-l1l3 --xdelta          # v1.0.17, menu on L1+L3
python3 tools/build.py "Brave Fencer Musashi (Track 1).bin" --patch practice-v1.0.14 --xdelta
python3 tools/build.py "Brave Fencer Musashi (Track 1).bin" --patch practice-v1.0.14-l1l3 --xdelta
python3 tools/build.py "Brave Fencer Musashi (Track 1).bin" --patch practice-v1.0.13 --xdelta
python3 tools/build.py "Brave Fencer Musashi (Track 1).bin" --patch collision --xdelta
```

It needs Python 3 and the [armips](https://github.com/Kingcom/armips) assembler. See [docs/BUILDING.md](docs/BUILDING.md).

| Path | Contents |
|---|---|
| [`src/practice/main.asm`](src/practice/main.asm) | All the Practice Patch code: every change to the executable as commented MIPS assembly (armips). One source for every Practice version and variant. |
| [`src/collision/main.asm`](src/collision/main.asm) | All the Collision Viewer code, in the same format |
| [`assets/practice/loading_text.txt`](assets/practice/loading_text.txt) | The "NOW PRACTICING..." texture rows |
| [`tools/build.py`](tools/build.py) | Builds either patch from the original Track 1 and checks its SHA-1 |
| [`tools/render_loading_text.py`](tools/render_loading_text.py) | Draws the loading-screen text rows (only needed to change the text) |
| [`docs/practice/MEMORY_MAP.md`](docs/practice/MEMORY_MAP.md) | Practice: hook points, every code cave used and why it is safe, free space left, RAM used, the v1.0.14 fix |
| [`docs/practice/HOW_IT_WORKS.md`](docs/practice/HOW_IT_WORKS.md) | Practice: how each feature works and where its code is |
| [`docs/collision/MEMORY_MAP.md`](docs/collision/MEMORY_MAP.md) | Collision Viewer: hooks (including the runtime overlay hooks), caves, data, RAM, 8 MB detection, controls |
| [`docs/BUILDING.md`](docs/BUILDING.md) | Requirements, build steps, and rules for changing the code |
| [`reference/`](reference/) | The original development scripts of each patch, a second way to build the same results |

Reports and suggestions to improve the Practice Patch are welcome in [Issues](../../issues).

## Credits

- **[BFM-decomp](https://github.com/Druthulu/BFM-decomp)** by Druthulu, the Brave Fencer Musashi decompilation. Its symbols and decompiled code were used to understand the game's memory, find unused functions for the code caves, and name the game routines and variables in the docs.

## Legal

Brave Fencer Musashi is © Square. This project is an unofficial fan patch and distributes no game data: only the new code, the new texture rows, and the patch. Do not ask for or share ROMs here.

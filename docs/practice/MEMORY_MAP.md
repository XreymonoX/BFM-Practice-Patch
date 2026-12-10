# Memory map (v1.0.14)

Target: *Brave Fencer Musashi* (USA, SLUS-007.26). Main executable `SLUS_007.26`: 0x800 byte header, loaded at **0x80010000**, 0x64800 bytes (ends at 0x80074800). File offset = RAM address − 0x8000F800.

The Practice Patch changes **1616 words** of the executable (1633 in the L1+L3 menu variant) and **11 texture rows** in four data files. Nothing else on the disc changes. No file changes size or position.

v1.0.14 differs from v1.0.13 in one word (the fix in section 5). The L1+L3 variant adds a hook at 0x800289AC–0x800289B3 (inside the PadHook cave) and 17 words at 0x8004AE70–0x8004AEAB (see 2.2). The source builds all three with `.if PRACTICE_V1013` / `.if MENU_L1L3`.

All the code is in [`src/practice/main.asm`](../../src/practice/main.asm). It is ordered by address and has the same sections as this document.

## 1. Hook points in live game code

There are only two changes outside the code caves:

| Address | Original | Patched | Purpose |
|---|---|---|---|
| 0x80010604 | `jal 0x80015498` | `jal 0x8002C410` (PracticeFrame) | Per-frame Practice entry in the main loop: menu, HUD and hotkeys. 0x80015498 is still reached through the tail jump at 0x800389C8. |
| 0x80018E9C | first 2 words of the pad-read routine | `j 0x80028694` (PadHook) + `nop` | Pad hook: L3 menu, button combos, and masking so combo buttons never reach the game. It ends by jumping back to 0x80018EA4. |

## 2. Code caves (free space in the executable)

Every cave is an original game function that is overwritten in full. To check that a function is safe to reuse, every `jal`/`j` target and every pointer constant (direct words and `lui`+`addiu`/`ori` pairs) was scanned in the EXE and in **every overlay**, including the LZSS-compressed ones. A zero-filled area in the EXE is **not** assumed to be free: many are buffers the game fills at run time (see "Regions that look free but are not" below).

### 2.1 Base Practice regions (the earliest Practice code; later versions patch inside them)

| Range | Original contents | Safety | Practice use |
|---|---|---|---|
| 0x800193B8–0x8001971B | 1 game function | no references | Save-state combos (L1+START / R3) and the position save/load code (buffer at 0x801FC000) |
| 0x8001C448–0x8001C80F | 7 game functions | 0x8001C448 is called from an overlay; it is kept as the Practice save/load entry | Slot copy (SAVE/LOAD), the load sequencer at 0x8001C570, the table of the 14 regions copied per slot at 0x8001C6FC (sizes at 0x8001C734), menu strings, and the load transition at 0x8001C7FC |
| 0x80028694–0x80028A2F | 1 game function | no references | PadHook body: menu input, combos, input masking, L3 handling, position save/load |
| 0x8002C410–0x8002C8BB | 1 game function | called every frame from overlays; kept as the per-frame entry (PracticeFrame) | Menu, HUD text, hotkeys, SlotWriteSync at 0x8002C870 |
| 0x8002D678–0x8002D7F3 | 2 game functions | no references | LoadFade (freezes camera and actor during the fade-in) at 0x8002D768, PracticeInit at 0x8002D7C4 |
| 0x80038958–0x80038A57 | 2 game functions | no references | LoadDecide at 0x800389D0 (full restore or keep the room's own start), LoadSync, RedoAsRestart at 0x80038A38 |

### 2.2 Caves added in v1.0.x

| Range used / whole dead span | Original contents | Practice use |
|---|---|---|
| 0x80016C28–0x80016E73 / –0x80016EAF | 2 unreferenced functions (0x80016C28, 0x80016D78) | LoadRestart (0x80016C28) with display blanking, blank-counter reset (0x80016D54), SPD vertical speed 0 on the ground (0x80016D60), L3 ignored in the pause menu (0x80016D8C), EventRestartWatch (0x80016DB0) |
| 0x8004A794–0x8004A8FF / –0x8004AA17 | 2 unreferenced GPU library functions (GsPrstF3LFG + neighbour) | SWS RNG HUD, menu row and toggle (v1.0.9) |
| 0x8004ACCC–0x8004AE6B / –0x8004AF5B | 2 unreferenced GTE helper functions (GsPrstF4LFG + neighbour) | Menu order NAV/YP and its tables at 0x8004AD4C / 0x8004AD5C (v1.0.10), event-camera load fix at 0x8004AD70 (v1.0.11), room-restart list at 0x8004AE18 (v1.0.12), blank-frame limiter at 0x8004AE38 (v1.0.13); L1+L3 menu check at 0x8004AE70–0x8004AEAB (v1.0.14 MenuL1L3 variant only) |
| 0x80059074–0x80059233 | 2 unreferenced debug functions (DumpDrawEnv, DumpDispEnv) | EXP display text routine, and the name and offset tables at 0x80059204 (v1.0.8) |
| 0x80059E6C–0x80059F87 | 1 unreferenced function (DrawOTagEnv) | EXP HUD line, menu text and toggle (v1.0.8) |

### 2.3 Free space still available

These parts of the caves are not used by v1.0.14. They still hold the original (unreferenced) code, so new code can go there:

| Range | Size |
|---|---|
| 0x80016E74–0x80016EAF | 60 bytes |
| 0x8004A900–0x8004AA17 | 280 bytes |
| 0x8004AE6C–0x8004AF5B | 240 bytes (0x8004AEAC–0x8004AF5B, 176 bytes, in the L1+L3 variant) |
| 0x800591D0–0x80059203 | 52 bytes |
| 0x80059218–0x80059233 | 28 bytes |
| 0x80059F44–0x80059F87 | 68 bytes |

The base regions in 2.1 are practically full (1–9 words left each).

### 2.4 Regions that look free but are not

| Range | Why it cannot be used |
|---|---|
| 0x8006B144–0x8006B543 | `_spu_zerobuf`, the zero buffer that the sound library sends to the SPU by DMA. Early Practice versions kept code here. v0.10.6 moved that code out, and the buffer is zero again. |
| 0x80063548–0x800636D3 | `D_80063548`, a `GsCOORDINATE2` of the graphics library, filled at run time |
| 0x8008C000–0x8008FFFF | Used by Practice before v0.10.6. It collides with sound buffers, so `reloc_mods` moved it to 0x801F9000 (below). v1.0.14 does not reference it. |

## 3. RAM used by Practice (outside the executable)

In normal play the game never writes 0x801F9000–0x801FF9FF. That area is zero up to the stack, which reaches down to about 0x801FFA20.

| Range | Use |
|---|---|
| 0x801F9000–0x801F97FF | Save-state slot 0 (SAVE 1 / LOAD 1) |
| 0x801F9800–0x801F9FFF | Save-state slot 1 (SAVE 2 / LOAD 2). SLOT picks which slot L1+START / R3 use. Each slot holds the 14 game regions listed at 0x8001C6FC. |
| 0x801FB000–0x801FB3F3 | Practice state block (register `s0` in most routines): +0 menu open, +1 cursor, +2 HUD toggles, +3 slot, +4/+8/+0xB/+0xC/+0x10 pad and edge state, +0xE load pending, +0xF valid-slot bits, +0x50/+0x54 base fields, +0x7C magic `'PRAC'`, +0x80 17 text slots × 48 bytes, +0x3B0 text slot pointers |
| 0x801FBA00 | Load wait counter |
| 0x801FBA01 | Load sync flag |
| 0x801FBA02 | Display-blank counter |
| 0x801FBA04 | Event watch counter (v1.0.6) |
| 0x801FBA05 | Blank-frame limiter (v1.0.13) |
| 0x801FBFE0–0x801FBFEF | Extra quick-save words |
| 0x801FC000–0x801FC2E9 | Position save/load buffer: magic `'POS1'`, 0x2B8 bytes of the player block, checksum |

Hardware: during loads the code writes 0x03000001 / 0x03000000 to GP1 (0x1F801814) to blank and unblank the display. The scratchpad (0x1F800000–0x1F8003FF) is not used.

### Game addresses the patch reads or writes

| Address | Meaning |
|---|---|
| 0x800B99DA | Frame counter (u16). SWS RNG shows bit 0x40 of it. |
| 0x800B99DE | Game mode |
| 0x800B99F0 | Game sub-mode (8 = fade-in, 9 = in play) |
| 0x800B9A08 | Current zone |
| 0x800B9A13 | Active game menu |
| 0x800B9A15 | START pause menu open |
| 0x800A4F50 | HUD state (45 = HUD fully shown) |
| 0x80126B58 | Player actor (position at +0x98, speeds at +0x2E/+0x36, ground flag at +0x122) |
| 0x80126948 | Camera head (copied on load) |
| 0x8017BE60 | Event camera handler (v1.0.11 checks for it) |
| 0x80078E50 | Last zone-transition record (used by Restart) |
| 0x800AE6BE | Entrance index of the current zone |

## 4. Data files (loading screen text)

"NOW LOADING..." becomes "NOW PRACTICING..." (since v1.0.5). The text is part of an **uncompressed** 4bpp texture (rows 442–452, 64 bytes per row) that the game stores 9 times:

| File | Copies | Sectors changed (LBA) |
|---|---|---|
| MAIN.CD | 3 | 504, 591, 1676–1677, 1919–1920, 2011–2012 |
| SC01.CD | 1 | 8470–8471 |
| SC03.CD | 1 | 86101–86102 |
| SC07.CD | 2 | 149063–149064, 149971–149972 |

[`assets/practice/loading_text.txt`](../../assets/practice/loading_text.txt) lists every replaced row: its file, offset, the SHA-1 of the original row (the build checks it) and the new bytes. [`tools/render_loading_text.py`](../../tools/render_loading_text.py) draws the rows from a string. With "NOW PRACTICING..." it gives exactly the rows in the asset.

## 5. Fixed in v1.0.14: position save word (PosLoadFix)

From v0.10.6 to v1.0.13, the relocation of the Practice RAM missed one delay-slot store:

- At **0x80028974**, position save (R1+START) stored the 5th of the 5 saved player model words (model +0x34..+0x44) with `sw t6,-0x1010(t4)` (t4 = 0x80200000), i.e. to **0x801FEFF0**.
- Position load (R1+SELECT, at 0x800196C4) reads that word back from **0x801FBFF0**, which was never written. So every position load wrote a stale value (normally 0) into model +0x44.
- 0x801FEFF0 is unused, so nothing else was corrupted.

v1.0.14 changes that one word to `sw t6,-0x4010(t4)` (immediate 0xEFF0 → 0xBFF0), so the word is stored at 0x801FBFF0 and restored correctly. `--patch practice-v1.0.13` still builds the old behaviour, to reproduce the previous release.

# Collision Viewer v0.6 – memory map

**Standalone patch.** It is built directly on the original Track 1 (SHA-1 `b44f0f0a19936f23b26188b658e13201a6a9c211`). Patched SHA-1: `1e7ee89e0546ddc3dadcf80f980f892cd41487e9`.

It is a research/emulator tool and is **not meant for real hardware**. Its 8 MB path needs an emulator with 8 MB RAM; the 2 MB path also works.

It **cannot be combined with the Practice patch** as it is:
- Both use the same EXE caves: 0x8001C448–0x8001C80F, 0x80016C28–0x80016EAF, 0x8004A794…, 0x8004ACCC…, 0x80059074…, 0x80059E6C….
- Both use the same upper-RAM area: 0x801F9000–0x801FE3FF.
- Both hook the pad routine.

## Source and build

All the code is in [`src/collision/main.asm`](../../src/collision/main.asm), ordered by address with the same sections as this document. Build it from the repository root:

```
python3 tools/build.py "Brave Fencer Musashi (Track 1).bin" --patch collision --xdelta
```

The result is bit-exact with the release (`1e7ee89e…`). See [BUILDING.md](../BUILDING.md). Only EXE sectors change: there are no changes to MAIN.CD, SC0x.CD or any other file.

The original development generator is in [`reference/collision-python-generator/`](../../reference/collision-python-generator/). It is a second, independent way to build the same patch.

## Hook points in live game code
| Address | Original | Patched | Purpose |
|---|---|---|---|
| 0x800108C8 | `jal DrawOTag (0x80059CF4)` in the main loop | `jal MAIN (0x80016B60)` | Each frame, MAIN adds the collision primitives to the ordering table, then tail-jumps to DrawOTag |
| 0x800189F0 | `jal 0x80018E9C` (pad update) inside 0x800189A8 | `jal PADF` | Calls the original pad update, then clears the game's pad edge/held words (+0x32, +0x3A) while the viewer menu is open |

### Runtime overlay hooks
These are written into RAM each frame by HINS. Nothing on disc is changed.

| Overlay function | Original prologue (checked before patching) | Redirected to |
|---|---|---|
| 0x80135888 (segment vs box test, enemy attacks on Musashi) | `27BDFFB0 AFB3003C` | HK1 (0x8004CE04) |
| 0x8012D664 (sphere test) | `27BDFFD0 AFB10024` | HK2 |

HINS writes `J`+`NOP` only when the prologue matches, then calls BIOS FlushCache (A0:44). HK1 and HK2 re-run the two overwritten prologue instructions and jump back to function+8.

## EXE code caves and data
Every region below is an original game function that is replaced in full or in part. Each one was checked by scanning every `jal`/`j` target and pointer constant (direct words and `lui`+`addiu`/`ori` pairs) in the EXE and in all overlays, decompressed ones included. Unless noted, no references were found.

| Range | Original function(s) | Contents in v0.6 |
|---|---|---|
| 0x80016110–0x8001621B | 1 function (to 0x80016223) | code: POLY part B |
| 0x80016B60–0x80016E87 | 3 functions (to 0x80016EAF) | code: MAIN, BSEL (buffer select), INIT, INP (input), label/menu helpers; the tail is used for split code |
| 0x8001C448–0x8001C80F | 7 functions | code: GP (GTE vertex projection) + split-code fragment 0x8001C4C4–0x8001C80F. The scan found 2 jal-shaped words to 0x8001C448 in data files (`1.4`, `FILE_006`). The Practice patch also replaces this function, and it was never observed to run |
| 0x8001F980–0x8001F9D7 | 1 function (0x8001F97C–0x8001F9F7) | code: MARK (Musashi marker) |
| 0x8002F12C–0x8002F20F | 3 functions | code: POLY part C |
| 0x80035210–0x8003526F | 1 function | code: SEG (line/segment emit) |
| 0x80037EA0–0x80037F0B | 1 function | code: GSAVE (save 11 GTE control registers) |
| 0x800462E0–0x8004634B | 1 function | code: GRST (restore GTE) |
| 0x8004A794–0x8004AA13 | 2 functions | code: split fragment |
| 0x8004ACCC–0x8004AF53 | 2 functions | code: split fragment |
| 0x8004B1F8–0x8004B4C3 | 2 functions | code: split fragment |
| **0x8004B7E0–0x8004B7FF** | start of 1 function (0x8004B7E0–0x8004B9AB) | **data**: palette, 8 × RGB words: green, light blue, red, magenta, yellow, orange, white, cyan. The rest of DATA (to 0x8004BACC) is unused |
| 0x8004BD38–0x8004BFBB | 2 functions | code: split fragment |
| 0x8004C2A0–0x8004C2E3 | 1 function | code: split fragment |
| **0x8004C7EC–0x8004CAD3** | 2 functions | **data**: LBL label table (u16 offsets + polyline glyph streams) for FLOORS, WALLS, CEILINGS, OBJECTS, MUSASHI, SWORD, ATTACKS, RADIUS, FILL, `>`, 1, 2, 3 |
| 0x8004CE04–0x8004CF2F | 1 function (to 0x8004CFEB) | code: HK1/HK2 overlay hooks (fixed address, so HINS can build the J words) |
| 0x80052E68–0x80052EC7 | 1 function | code: GCAM (load camera matrix into GTE) |
| 0x80052F38–0x80052F8F | 1 function | code: CSIG (collision-header signature, invalidates the cache on room change) |
| 0x8005897C–0x80058A2B | 2 functions | code: VERT part 2 |
| 0x80058B94–0x80058BEF | 1 function | code: SEG part 2 |
| 0x80059074–0x800591FB | 2 functions | code: POLY part A (dedupe, cache lookup) |
| 0x8005991C–0x800599B7 | 1 function | code: POLY part D (projection) |
| 0x80059E70–0x80059F67 | 1 function (0x80059E6C–0x80059F87) | code: VERT part 1 (plane intersection) |
| 0x8005A468–0x8005A507 | 3 functions | code: CROSS (cross product) |
| 0x8005A590–0x8005A5E3 | 2 functions | code: MARK part 2 |

Code that does not fit in one cave (object boxes, menu, HIT/sword/attack drawing, HINS) is split across the free fragments, with `J` trampolines between them. In `src/collision/main.asm` these are ordinary jumps between the fragments.

## RAM used
The clean game leaves 0x801F9000–0x801FF9FF at zero in normal play; the stack is near 0x801FFA20 and above.

| Range | Use |
|---|---|
| 0x801F9800–0x801FB07F | BUF0: GPU primitive buffer (0x1880), 2 MB mode, even frames |
| 0x801FB080–0x801FC8FF | BUF1: GPU primitive buffer (0x1880), 2 MB mode, odd frames |
| 0x801FC900–0x801FCFFF | VARS (see below) |
| 0x801FD000–0x801FE3FF | CACHE: 256 slots × 32 bytes of projected polygon data, keyed by polygon index, cleared on room change |
| 0x80200000–0x8020FFFF / 0x80210000–0x8021FFFF | 8 MB mode: primitive buffers of 64 KB each, double-buffered |

The `BUF`/`BUFEND` constants (0x801FA000–0x801FB800) are left over from older versions and are unused in v0.6.

VARS layout:

| Offset | Field |
|---|---|
| +0 | mode on/off |
| +1 | radius |
| +2 | previous pad |
| +8/+4 | buffer pointer/end |
| +0xC | OT |
| +0x20–0x4B | saved GTE control registers |
| +0x4C | menu open |
| +0x4D | cursor |
| +0x4E | layer bits |
| +0x4F | fill |
| +0x54–0x1EF | maths scratch |
| +0x1F0 | magic `CLV8` (0x38564C43) |
| +0x1F4–0x1FB | colour index per row |
| +0x200 | 512-byte cell bitmap |
| +0x400–0x6FF | hit recorder (HN/HF/HT/HT2/HN2/HB, records HR/HR2, sword display HS/HD) |

**8 MB detection (BSEL):**
- BSEL compares the words at 0x80000080/0x80000084 with 0x80200080/0x80200084. With 2 MB RAM, 0x80200000 mirrors 0x80000000, so the words match and the 2 MB buffers are used. If they differ, the 8 MB buffers are used.
- The buffer is picked by OT parity (bit 0x4000 of the OT address).
- BSEL also skips a frame whose OT already links into its own buffers.

No scratchpad is used.

## Controls

The viewer is off at boot.

- **L1+SELECT** (press together) turns the viewer on and opens the menu. The same combo, **L3** or **Triangle** closes the menu.
- With the menu closed, **L3** toggles the viewer on/off and **R3** cycles the radius (2 → 3 → 1).
- While the menu is open, game input is hidden.

Menu rows, in order:

| Row | Default colour |
|---|---|
| FLOORS | green |
| WALLS | light blue |
| CEILINGS | red |
| OBJECTS | magenta |
| MUSASHI | yellow |
| SWORD | cyan |
| ATTACKS | orange |
| RADIUS | – |
| FILL | – |

In the menu:
- Up/Down move the cursor.
- On rows 1–7, Cross toggles the layer and Left/Right cycle its colour through the 8-colour palette.
- On RADIUS, Cross/Left/Right cycle the radius 1/2/3.
- On FILL, they toggle filled polygons.

SWORD draws the sword hit segments (base point 0x801270A8 to each active point at 0x80126AF0) and keeps them for 3 frames. ATTACKS draws the enemy segment/sphere attacks that tested against Musashi (sphere radius r+0x20), with a 1024-unit length filter.

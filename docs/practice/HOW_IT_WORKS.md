# How the patch works

An overview of each feature and where its code lives. Addresses are RAM addresses. Labels are the ones in [`src/practice/main.asm`](../../src/practice/main.asm). For the memory layout, see [MEMORY_MAP.md](MEMORY_MAP.md).

## Entry points

The game calls Practice code from exactly two places:

- **PracticeFrame** (0x8002C410), every frame, from the main loop hook at 0x80010604. It only acts in gameplay (zone ≥ 0x1000 and game mode 0xB). It draws the menu and the HUD lines and runs the hotkey actions.
- **PadHook** (0x80028694), from the pad-read hook at 0x80018E9C. It reads the raw pad state before the game sees it, detects L3 and the combos, and removes the combo buttons from the input the game gets. Then it continues in the original routine at 0x80018EA4.

**PracticeInit** (0x8002D7C4) sets up the state block at 0x801FB000 the first time: it zeroes it and writes the magic `'PRAC'` at +0x7C.

## Practice menu (L3)

- The state block holds menu open (+0), cursor (+1), HUD toggle bits (+2) and selected slot (+3).
- The cursor stores the *logical* row (0–12, or 0–13 with INPUT). Since v1.0.10, **Menu_Nav** and **Menu_RowY** map it to the display order POS, SPD, GND, RNG, EXP, SWS RNG, (INPUT,) SAVE 1, LOAD 1, SAVE 2, LOAD 2, SLOT, DEBUG, TITLE. INPUT exists only in the `INPUT_DISPLAY` builds (v1.0.15+). They use the tables at 0x8004AD4C (logical → display) and 0x8004AD5C (display → logical). This way the handler of each row did not have to change.
- Text is built in 17 slots of 48 bytes at 0x801FB080 (pointers at 0x801FB3B0).
- **L3PauseGuard** (v1.0.4): L3 does nothing while the game's START pause menu is open (0x800B9A15 ≠ 0).
- **MenuL1L3** (v1.0.14 L1+L3 variant only, 0x8004AE70): the menu toggles only when L1 and L3 are both held and one of them was pressed this frame, and not in the START pause menu. The pad hook at 0x800289AC jumps there before the normal L3 toggle.
- **DEBUG** switches the game mode to the leftover CHECK LIST debug menu with the game's own mode-change function.

## HUD lines

| Line | Source | Code |
|---|---|---|
| POS | Player actor position (0x80126BF0) | PracticeFrame |
| SPD | Horizontal internal speed (negated) and vertical speed. Since v1.0.3, vertical is 0 while on the ground (actor+0x122 bit 0). | PracticeFrame, SpdOnGround |
| GND | Last safe ground position | PracticeFrame |
| RNG | Game RNG | PracticeFrame |
| EXP | `BODY LV12 5/487` for BODY/MIND/FUS/LUM. Shows `MAX` at the level cap. | Exp_Text, Exp_Hud (0x80059074, 0x80059E6C) |
| SWS RNG | `SWS RNG b (nn)`: b = bit 0x40 of the frame counter 0x800B99DA, nn = 64 − (frame & 63) frames until it flips | Sws_Hud, Sws_Text (0x8004A794) |
| INPUT (v1.0.15–v1.0.17) | Top right, 4 lines laid out like the controller. A button's label (L2, L1, R1, R2, U, SL, ST, T, L, R, L3, R3, S, O, D, X) appears only while it is held, read from the game pad word 0x80078DC2. Under it, the left analog stick: a 3×3 grid with `O` at the stick direction and the X / Y values (centred on 0, up and right positive). It is shown only outside a small dead zone. | Input_Hud + Input_Table (0x8004A900), Stick (0x800301C8) |

## Save states (L1+START / R3, SAVE n / LOAD n)

- **Save** copies the 14 game regions listed in the table at 0x8001C6FC (sizes at 0x8001C734) into a 0x800-byte slot at 0x801F9000 + slot × 0x800. They are the area/scene, position, camera, HP/BP, items, flags and RNG.
- **Load** is not instant. It reuses the game's own zone-loading sequence:
  1. It marks a load as pending (+0xE) and starts the game's zone transition to the saved zone (**LoadSequencer** at 0x8001C570, **LoadTransition** at 0x8001C7FC).
  2. While the zone loads, **LoadRestart** (0x80016C28) blanks the display through GP1, so the jump is not visible.
  3. During the fade-in (sub-mode 8), **LoadFade** (0x8002D768) holds the camera and the player at the saved spot.
  4. **LoadDecide** (0x800389D0) then picks one of two paths:
     - Normal room: a **full restore** of the slot.
     - Boss room, a room whose intro event always plays (the list at **RoomRestartList**, 0x8004AE18, currently zone 0x308E), or HUD not shown: the room keeps its own start, so the fight or cutscene starts from the beginning, with the saved HP/BP/items.
  5. **EventRestartWatch** (v1.0.6): if a room event starts within 60 frames after a full restore, the load is redone as a restart.
  6. **CamFix** (v1.0.11): if the slot was saved while the event camera handler (0x8017BE60) was still active, the room's own camera is used instead. This fixes the frozen camera after a cutscene.
  7. **BlankLimiter** (v1.0.13): the display is blanked only for the first 6 frames of the fade-in. Rooms that restart are not blanked at all.

## Restart (L1+SELECT)

It reloads the current zone through the entrance used to enter it. The entrance index is at 0x800AE6BE, and the last transition record is at 0x80078E50. **LoadEntranceStub** (0x8002884C) only uses that record when it belongs to the current zone. Loads use the same check.

## Quick status (L2+START / L2+SELECT)

They use the game's own status backup: HP, BP, items and flags, but not the position. Quick load only works in the zone where you saved.

## Position (R1+START / R1+SELECT)

They copy 0x2B8 bytes of the player block, plus the last safe ground position, to the `'POS1'` buffer at 0x801FC000, with a checksum. Position load only works in the same zone, and it also works while climbing or hanging from a wall. Before v1.0.14 one of the saved model words was not restored; see [MEMORY_MAP.md](MEMORY_MAP.md#5-fixed-in-v1014-position-save-word-posloadfix).

## Loading screen

The "NOW LOADING..." texture rows become "NOW PRACTICING..." in all 9 copies on the disc. See `assets/practice/loading_text.txt`.

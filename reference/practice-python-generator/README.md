# Original Python generator (history)

These scripts generated the patch during development, before the code was turned into the armips source in `src/practice/main.asm`. They are kept because their comments explain why each v1.0.x change exists. They also give a second, independent build that produces the same results.

```
python3 rebuild.py "Brave Fencer Musashi (Track 1).bin" out.bin                 # v1.0.17 (INPUT display)
python3 rebuild.py "Brave Fencer Musashi (Track 1).bin" out.bin v1.0.17-l1l3    # v1.0.17, menu on L1+L3
python3 rebuild.py "Brave Fencer Musashi (Track 1).bin" out.bin v1.0.14
python3 rebuild.py "Brave Fencer Musashi (Track 1).bin" out.bin v1.0.14-l1l3
python3 rebuild.py "Brave Fencer Musashi (Track 1).bin" out.bin v1.0.13
# each prints SHA-1 ... OK
```

It uses only the Python standard library. It needs `../../assets/practice/loading_text.txt` and `../../tools/build.py`, so run it from inside a full copy of this repository.

| File | What it is |
|---|---|
| `base_v1008_exe_patch.json` | The base Practice code (versions up to v1.0.8), as 1119 executable words (address → little-endian word). Its original build scripts are not available. `src/practice/main.asm` contains the same code as disassembled source. |
| `reloc_mods.json` | 58 words from v0.10.6 that move the Practice RAM from 0x8008C000 to 0x801F9000 and take the code out of `_spu_zerobuf`. |
| `mk1023_portable.py` | v1.0.1–v1.0.13 code, written with the small encoders in `asm1.py`. It runs the `*_add.py` files in this order: `exp_add` (v1.0.8 EXP), `sws_add` (v1.0.9 SWS RNG), `reorder_add` (v1.0.10 menu order), `fix_add` (v1.0.11 event camera), `room_add` (v1.0.12 room restart list), `blk_add` (v1.0.13 blank limiter). Each one adds to the `code` dict and to the `over` dict; `over` is applied last and wins. Then it runs the extras that `rebuild.py` names in `BFM_EXTRA`. |
| `qfix_add.py` | v1.0.14 PosLoadFix: the one-word fix at 0x80028974 |
| `l3l1_add.py` | v1.0.14 variant: the Practice menu toggles with L1+L3 |
| `inp_add.py` | v1.0.15–v1.0.16 INPUT button display and menu row (needs the 14-row menu order, which `mk1023_portable.py` sets before `reorder_add.py`) |
| `stk_add.py` | v1.0.17 left analog stick in the INPUT display |
| `asm1.py`, `build.py`, `ecc.py` | MIPS instruction encoders, EXE address → disc sector writer, Mode 2 Form 1 EDC/ECC |
| `rebuild.py` | Runs all of the above for the chosen version and checks the SHA-1 |
| `v1013_exe_patch_flat.json` | Every executable word that v1.0.13 changes (1616 words), for cross-checking |

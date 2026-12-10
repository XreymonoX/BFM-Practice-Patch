# Original Python generator (history)

These scripts generated the patch during development, before the code was turned into the armips source in `src/practice/main.asm`. They are kept because their comments explain why each v1.0.x change exists. They also give a second, independent build that produces the same result.

```
python3 rebuild_v1013.py "Brave Fencer Musashi (Track 1).bin" out.bin
# SHA-1 58390d42c6d531f502e212156eaa18eb35f445df OK
```

It uses only the Python standard library. It needs `../../assets/practice/loading_text.txt` and `../../tools/build.py`, so run it from inside a full copy of this repository.

| File | What it is |
|---|---|
| `base_v1008_exe_patch.json` | The base Practice code (versions up to v1.0.8), as 1119 executable words (address → little-endian word). Its original build scripts are not available. `src/practice/main.asm` contains the same code as disassembled source. |
| `reloc_mods.json` | 58 words from v0.10.6 that move the Practice RAM from 0x8008C000 to 0x801F9000 and take the code out of `_spu_zerobuf`. |
| `mk1023_portable.py` | v1.0.1–v1.0.13 code, written with the small encoders in `asm1.py`. It runs the `*_add.py` files in this order: `exp_add` (v1.0.8 EXP), `sws_add` (v1.0.9 SWS RNG), `reorder_add` (v1.0.10 menu order), `fix_add` (v1.0.11 event camera), `room_add` (v1.0.12 room restart list), `blk_add` (v1.0.13 blank limiter). Each one adds to the `code` dict and to the `over` dict; `over` is applied last and wins. |
| `asm1.py`, `build.py`, `ecc.py` | MIPS instruction encoders, EXE address → disc sector writer, Mode 2 Form 1 EDC/ECC |
| `rebuild_v1013.py` | Runs all of the above and checks the SHA-1 |
| `v1013_exe_patch_flat.json` | Every executable word that v1.0.13 changes (1616 words), for cross-checking |

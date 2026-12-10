# Original Python generator for the Collision Viewer (history)

These are the scripts that generated the Collision Viewer during development, before its code became the armips source in `src/collision/main.asm`. Running `mkcol9.py` is a second, independent way to build the same patch:

```
python3 mkcol9.py "Brave Fencer Musashi (Track 1).bin" out.bin      # optional 3rd arg: default radius (2)
```

It prints the words used in each code cave and writes `out.bin`. Its SHA-1 is `1e7ee89e0546ddc3dadcf80f980f892cd41487e9`. It uses only the Python standard library.

| File | What it is |
|---|---|
| `mkcol9.py` | The v0.6 generator: a small MIPS assembler with labels, automatic `mult`/`div` hazard padding, and code splitting across caves |
| `glyphs.py` | Polyline glyphs for the menu labels |
| `build.py`, `ecc.py` | EXE address → disc sector writer, Mode 2 Form 1 EDC/ECC |
| `mkcol8.py`, `gen9.py` | History only: `gen9.py` made `mkcol9.py` by applying text edits to the v0.5.1 generator `mkcol8.py`. They still contain the paths of the development machine. |

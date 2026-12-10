# Building from source

The repository holds two independent patches for the same game, each built from a clean Track 1:

| `--patch` | Release | Source | Patched Track 1 SHA-1 |
|---|---|---|---|
| `practice` (default) | Practice Patch v1.0.17 (INPUT display) | `src/practice/main.asm` + `assets/practice/loading_text.txt`, `INPUT_DISPLAY=1` | `81f690aa1450a73ad9bd708b2012b7890be448b9` |
| `practice-l1l3` | Practice Patch v1.0.17, menu on L1+L3 | same source, `INPUT_DISPLAY=1 MENU_L1L3=1` | `ffe6454ab35a8f8b5b27899c338a3bd72cee11b5` |
| `practice-v1.0.14` | Practice Patch v1.0.14 | same source, all flags 0 | `493ffdb566b44ce546d04893d190066045aab271` |
| `practice-v1.0.14-l1l3` | Practice Patch v1.0.14, menu on L1+L3 | same source, `MENU_L1L3=1` | `5c7e183375c55219a8eb0ce73478e76d3c0a87c0` |
| `practice-v1.0.13` | Practice Patch v1.0.13 (older) | same source, `PRACTICE_V1013=1` | `58390d42c6d531f502e212156eaa18eb35f445df` |
| `collision` | Collision Viewer v0.6 | `src/collision/main.asm` | `1e7ee89e0546ddc3dadcf80f980f892cd41487e9` |

With the sources as they are in this repository, each build is **byte-identical** to its release. The five Practice builds come from the same source: `tools/build.py` passes `-definelabel PRACTICE_V1013 0|1`, `-definelabel MENU_L1L3 0|1` and `-definelabel INPUT_DISPLAY 0|1` to armips. The input must be the original `Brave Fencer Musashi (Track 1).bin` (USA), SHA-1 `b44f0f0a19936f23b26188b658e13201a6a9c211`.

The Practice Patch and the Collision Viewer use the same free regions and cannot be applied together.

## Requirements

- **Python 3.8+** (standard library only).
- **[armips](https://github.com/Kingcom/armips)**, the assembler. It was tested with armips v0.11.0 built from source (commit `62adab4`):
  ```
  git clone --recursive https://github.com/Kingcom/armips.git
  cd armips && mkdir build && cd build && cmake -DCMAKE_BUILD_TYPE=Release .. && make
  ```
  Then put `armips` in your `PATH`, or pass `--armips /path/to/armips`, or set `ARMIPS=/path/to/armips`.
- Optional: **xdelta3**, to create the `.xdelta` file.

## Build

From the repository root:

```
python3 tools/build.py "path/to/Brave Fencer Musashi (Track 1).bin" --patch practice --xdelta
python3 tools/build.py "path/to/Brave Fencer Musashi (Track 1).bin" --patch practice-l1l3 --xdelta
python3 tools/build.py "path/to/Brave Fencer Musashi (Track 1).bin" --patch practice-v1.0.14 --xdelta
python3 tools/build.py "path/to/Brave Fencer Musashi (Track 1).bin" --patch practice-v1.0.14-l1l3 --xdelta
python3 tools/build.py "path/to/Brave Fencer Musashi (Track 1).bin" --patch practice-v1.0.13 --xdelta
python3 tools/build.py "path/to/Brave Fencer Musashi (Track 1).bin" --patch collision --xdelta
```

Output (Practice):

```
input  SHA-1 b44f0f0a19936f23b26188b658e13201a6a9c211
texture rows 99
sectors changed 32
output SHA-1 81f690aa1450a73ad9bd708b2012b7890be448b9 -> build/practice/Brave Fencer Musashi (Track 1).bin
OK: identical to the released Practice Patch v1.0.17 (INPUT display)
patch build/practice/practice.xdelta
```

What `tools/build.py` does:

1. Checks the SHA-1 of the input.
2. Reads the ISO 9660 file system and extracts `SLUS_007.26` to `build/`.
3. Runs `armips src/<patch>/main.asm` (with the variant's `-definelabel` values), which patches `build/SLUS_007.26` in place.
4. Writes the executable back into its sectors.
5. Practice only: applies the 99 texture rows in `assets/practice/loading_text.txt` to MAIN.CD, SC01.CD, SC03.CD and SC07.CD. It checks the original bytes of every row first.
6. Recomputes the EDC/ECC of every changed Mode 2 Form 1 sector.
7. Checks the SHA-1 of the result.

The `.xdelta` that `--xdelta` creates may differ byte for byte from the files in `patches/`, because xdelta3 output depends on its version and settings. What matters is the SHA-1 of the patched Track 1.

## Changing a patch

1. Edit `src/<patch>/main.asm`. Put new code in free space listed in its memory map ([Practice](practice/MEMORY_MAP.md#23-free-space-still-available), [Collision Viewer](collision/MEMORY_MAP.md)), and new variables in unused bytes of its RAM areas.
2. Build with `--no-verify`, because the SHA-1 will no longer match the release:
   ```
   python3 tools/build.py "Brave Fencer Musashi (Track 1).bin" --patch practice --no-verify --xdelta
   ```
3. Test in an emulator.

Rules to keep in mind (the R3000 does not protect you from these):

- **Branch delay slot:** the instruction after every branch or jump always runs.
- **Load delay slot:** the result of `lw`/`lh`/`lb` is not available to the next instruction. Put a `nop` or an unrelated instruction between them.
- `mult`/`div` results are read with `mfhi`/`mflo`. Do not start another `mult`/`div` in the two instructions after an `mfhi`/`mflo`.
- GTE (COP2) instructions are written as `.word` with the command in the comment.
- The executable must keep its size (0x64800 bytes). `tools/build.py` stops if it changes.
- armips writes exactly what is in the source. It does not reorder instructions or insert `nop`s.

## Alternative builds (history)

The Python scripts that generated each patch during development are kept in `reference/`. They are an independent second way to build the same results:

```
python3 reference/practice-python-generator/rebuild.py "Brave Fencer Musashi (Track 1).bin" out.bin [v1.0.13|v1.0.14|v1.0.14-l1l3|v1.0.17|v1.0.17-l1l3]
python3 reference/collision-python-generator/mkcol9.py "Brave Fencer Musashi (Track 1).bin" out.bin
```

See [practice-python-generator](../reference/practice-python-generator/README.md) and [collision-python-generator](../reference/collision-python-generator/README.md).

#!/usr/bin/env python3
"""Build a BFM patch (Practice Patch or Collision Viewer) from a clean copy of
Brave Fencer Musashi (USA) Track 1.

Usage:
    python3 tools/build.py "path/to/Brave Fencer Musashi (Track 1).bin" [--patch practice|practice-l1l3|practice-v1.0.14|practice-v1.0.14-l1l3|practice-v1.0.13|collision]
                           [-o out.bin] [--armips PATH] [--xdelta] [--no-verify]

Steps (all done here, nothing else is needed but Python 3 and armips):
  1. Check the SHA-1 of the input Track 1.
  2. Read the ISO 9660 file system and extract SLUS_007.26 (the main executable) to build/.
  3. Run armips on src/<patch>/main.asm (with the variant's -definelabel values),
     which patches build/SLUS_007.26 in place.
  4. Write the patched executable back into the disc image.
  5. Practice only: apply the "NOW PRACTICING..." loading-screen texture rows from
     assets/practice/loading_text.txt to MAIN.CD, SC01.CD, SC03.CD and SC07.CD
     (raw 4bpp texture data, not compressed).
  6. Recompute EDC/ECC of every changed Mode 2 Form 1 sector.
  7. Check the SHA-1 of the result and, with --xdelta, create the .xdelta patch with xdelta3.
"""
import argparse, hashlib, os, shutil, struct, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SS = 2352              # raw sector size (Mode 2)
UD = 24                # offset of the 2048-byte user data in a Mode 2 Form 1 sector
ORIG_SHA1 = 'b44f0f0a19936f23b26188b658e13201a6a9c211'
ORIG_SIZE = 364846944
PATCHES = {
    # name: (assembler source, armips -definelabel values, texture rows or None,
    #        SHA-1 of the patched Track 1, release name)
    'practice':              ('src/practice/main.asm', {'PRACTICE_V1013': 0, 'MENU_L1L3': 0, 'INPUT_DISPLAY': 1},
                              'assets/practice/loading_text.txt',
                              '81f690aa1450a73ad9bd708b2012b7890be448b9', 'Practice Patch v1.0.17 (INPUT display)'),
    'practice-l1l3':         ('src/practice/main.asm', {'PRACTICE_V1013': 0, 'MENU_L1L3': 1, 'INPUT_DISPLAY': 1},
                              'assets/practice/loading_text.txt',
                              'ffe6454ab35a8f8b5b27899c338a3bd72cee11b5', 'Practice Patch v1.0.17 (INPUT display, menu on L1+L3)'),
    'practice-v1.0.14':      ('src/practice/main.asm', {'PRACTICE_V1013': 0, 'MENU_L1L3': 0, 'INPUT_DISPLAY': 0},
                              'assets/practice/loading_text.txt',
                              '493ffdb566b44ce546d04893d190066045aab271', 'Practice Patch v1.0.14'),
    'practice-v1.0.14-l1l3': ('src/practice/main.asm', {'PRACTICE_V1013': 0, 'MENU_L1L3': 1, 'INPUT_DISPLAY': 0},
                              'assets/practice/loading_text.txt',
                              '5c7e183375c55219a8eb0ce73478e76d3c0a87c0', 'Practice Patch v1.0.14 (menu on L1+L3)'),
    'practice-v1.0.13':      ('src/practice/main.asm', {'PRACTICE_V1013': 1, 'MENU_L1L3': 0, 'INPUT_DISPLAY': 0},
                              'assets/practice/loading_text.txt',
                              '58390d42c6d531f502e212156eaa18eb35f445df', 'Practice Patch v1.0.13'),
    'collision':             ('src/collision/main.asm', {}, None,
                              '1e7ee89e0546ddc3dadcf80f980f892cd41487e9', 'Collision Viewer v0.6'),
}

# ---------------------------------------------------------------- EDC / ECC (Mode 2 Form 1)
EDC = []
for i in range(256):
    e = i
    for _ in range(8):
        e = (e >> 1) ^ (0xD8018001 if e & 1 else 0)
    EDC.append(e)
FF = [0] * 256; FB = [0] * 256
for i in range(256):
    j = (i << 1) ^ (0x11D if i & 0x80 else 0)
    FF[i] = j & 0xFF; FB[i ^ (j & 0xFF)] = i

def _edc(d):
    e = 0
    for b in d:
        e = (e >> 8) ^ EDC[(e ^ b) & 0xFF]
    return e

def _ecc_pq(sec, major_count, minor_count, major_mult, minor_inc, dest):
    size = major_count * minor_count
    for major in range(major_count):
        idx = (major >> 1) * major_mult + (major & 1); a = 0; b = 0
        for _ in range(minor_count):
            t = sec[0xC + idx]; idx += minor_inc
            if idx >= size: idx -= size
            a ^= t; b ^= t; a = FF[a]
        a = FB[FF[a] ^ b]
        sec[dest + major] = a; sec[dest + major + major_count] = a ^ b

def fix_sector(sec):
    """Recompute EDC and ECC of a raw Mode 2 Form 1 sector (bytearray of 2352)."""
    struct.pack_into('<I', sec, 0x818, _edc(sec[0x10:0x818]))
    hdr = bytes(sec[0xC:0x10]); sec[0xC:0x10] = b'\0\0\0\0'   # ECC is computed with a zero header
    _ecc_pq(sec, 86, 24, 2, 86, 0x81C)
    _ecc_pq(sec, 52, 43, 86, 88, 0x81C + 0xAC)
    sec[0xC:0x10] = hdr

# ---------------------------------------------------------------- ISO 9660
def read_user(img, lba, n=1):
    return b''.join(img[(lba + i) * SS + UD:(lba + i) * SS + UD + 2048] for i in range(n))

def iso_files(img):
    """Return {NAME: (lba, size)} for the files in the root directory."""
    pvd = read_user(img, 16)
    rlba, rsize = struct.unpack_from('<I', pvd, 156 + 2)[0], struct.unpack_from('<I', pvd, 156 + 10)[0]
    data = read_user(img, rlba, (rsize + 2047) // 2048)
    out = {}; p = 0
    while p < len(data):
        l = data[p]
        if l == 0:
            p = (p // 2048 + 1) * 2048; continue
        e = data[p:p + l]
        name = e[33:33 + e[32]].decode('latin1').split(';')[0]
        out[name] = (struct.unpack_from('<I', e, 2)[0], struct.unpack_from('<I', e, 10)[0])
        p += l
    return out

def write_file(img, lba, data, touched):
    """Write file bytes into the user data of consecutive sectors starting at lba."""
    for i in range(0, len(data), 2048):
        s = lba + i // 2048; chunk = data[i:i + 2048]; o = s * SS + UD
        if img[o:o + len(chunk)] != chunk:
            img[o:o + len(chunk)] = chunk; touched.add(s)

def patch_file_bytes(img, lba, off, data, touched):
    for k, byte in enumerate(data):
        fo = off + k; s = lba + fo // 2048; o = s * SS + UD + fo % 2048
        if img[o] != byte:
            img[o] = byte; touched.add(s)

def file_bytes(img, lba, off, n):
    return bytes(img[(lba + (off + k) // 2048) * SS + UD + (off + k) % 2048] for k in range(n))

# ---------------------------------------------------------------- main
def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('track1', help='clean "Brave Fencer Musashi (Track 1).bin"')
    ap.add_argument('--patch', choices=sorted(PATCHES), default='practice')
    ap.add_argument('-o', '--out', help='default: build/<patch>/Brave Fencer Musashi (Track 1).bin')
    ap.add_argument('--armips', default=os.environ.get('ARMIPS', 'armips'))
    ap.add_argument('--xdelta', action='store_true', help='also create build/<patch>/<patch>.xdelta with xdelta3')
    ap.add_argument('--no-verify', action='store_true', help='do not stop if the result SHA-1 differs (for modified sources)')
    args = ap.parse_args()
    asm, defs, rows_file, result_sha1, release = PATCHES[args.patch]
    outdir = os.path.join(ROOT, 'build', args.patch)
    args.out = args.out or os.path.join(outdir, 'Brave Fencer Musashi (Track 1).bin')

    img = bytearray(open(args.track1, 'rb').read())
    h = hashlib.sha1(img).hexdigest()
    print('input  SHA-1', h)
    if len(img) != ORIG_SIZE or h != ORIG_SHA1:
        sys.exit('This is not the expected clean Track 1 (SHA-1 %s).' % ORIG_SHA1)

    files = iso_files(img)
    build = os.path.join(ROOT, 'build'); os.makedirs(build, exist_ok=True)
    touched = set()

    # 1. executable: extract, assemble, write back
    lba, size = files['SLUS_007.26']
    exe = os.path.join(build, 'SLUS_007.26')
    open(exe, 'wb').write(read_user(img, lba, (size + 2047) // 2048)[:size])
    armips = shutil.which(args.armips) or args.armips
    cmd = [armips]
    for k, v in defs.items():
        cmd += ['-definelabel', k, str(v)]
    r = subprocess.run(cmd + [asm], cwd=ROOT)
    if r.returncode:
        sys.exit('armips failed')
    new = open(exe, 'rb').read()
    if len(new) != size:
        sys.exit('the executable changed size (%d -> %d); the disc layout cannot hold that' % (size, len(new)))
    write_file(img, lba, new, touched)

    # 2. loading-screen texture rows (Practice only)
    n = 0
    for line in (open(os.path.join(ROOT, rows_file)) if rows_file else []):
        line = line.split('#')[0].strip()
        if not line:
            continue
        name, off, osha, rowhex = line.split()
        flba, _ = files[name]; off = int(off, 16)
        if hashlib.sha1(file_bytes(img, flba, off, 64)).hexdigest() != osha:
            sys.exit('unexpected original texture data in %s at 0x%X' % (name, off))
        patch_file_bytes(img, flba, off, bytes.fromhex(rowhex), touched); n += 1
    print('texture rows', n)

    # 3. EDC/ECC
    for s in sorted(touched):
        sec = bytearray(img[s * SS:(s + 1) * SS]); fix_sector(sec); img[s * SS:(s + 1) * SS] = sec
    print('sectors changed', len(touched))

    os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
    open(args.out, 'wb').write(img)
    h = hashlib.sha1(img).hexdigest()
    print('output SHA-1', h, '->', args.out)
    if h == result_sha1:
        print('OK: identical to the released %s' % release)
    elif not args.no_verify:
        sys.exit('SHA-1 differs from the released %s (%s). Use --no-verify if you changed the sources.' % (release, result_sha1))

    if args.xdelta:
        os.makedirs(outdir, exist_ok=True)
        p = os.path.join(outdir, args.patch + '.xdelta')
        subprocess.run(['xdelta3', '-f', '-e', '-9', '-s', args.track1, args.out, p], check=True)
        print('patch', p)

if __name__ == '__main__':
    main()

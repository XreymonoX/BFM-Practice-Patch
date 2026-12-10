#!/usr/bin/env python3
"""Rebuild a BFM Practice Track 1 from the original (NTSC-U SLUS-00726) Track 1 BIN.
usage: python3 rebuild.py "Brave Fencer Musashi (Track 1).bin" out.bin [v1.0.13|v1.0.14|v1.0.14-l1l3|v1.0.17|v1.0.17-l1l3]   (default v1.0.17)
Steps: 1) base practice EXE words (inherited v0.10.x/v1.0.8 code, base_v1008_exe_patch.json)
       2) mk1023_portable.py: relocation (reloc_mods.pkl) + all v1.0.x code, applied on top
       3) 'Now Practicing' loading texture from ../../assets/practice/loading_text.txt (11 rows x 64 bytes, 9 uncompressed copies in MAIN/SC01/SC03/SC07.CD)
       EDC/ECC is regenerated for every touched Mode 2 Form 1 sector."""
import sys,os,json,hashlib,subprocess,struct
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
from build import apply
from ecc import fix_m2f1
src,dst=sys.argv[1],sys.argv[2]
VARIANT=sys.argv[3] if len(sys.argv)>3 else 'v1.0.17'
EXTRA,OUT_SHA1={'v1.0.13':('', '58390d42c6d531f502e212156eaa18eb35f445df'),
                'v1.0.14':('qfix_add', '493ffdb566b44ce546d04893d190066045aab271'),
                'v1.0.14-l1l3':('qfix_add,l3l1_add', '5c7e183375c55219a8eb0ce73478e76d3c0a87c0'),
                'v1.0.17':('qfix_add,inp_add,stk_add', '81f690aa1450a73ad9bd708b2012b7890be448b9'),
                'v1.0.17-l1l3':('qfix_add,inp_add,stk_add,l3l1_add', 'ffe6454ab35a8f8b5b27899c338a3bd72cee11b5')}[VARIANT]
os.environ['BFM_EXTRA']=EXTRA
ORIG_SHA1='b44f0f0a19936f23b26188b658e13201a6a9c211'
h=hashlib.sha1(open(src,'rb').read()).hexdigest(); assert h==ORIG_SHA1,('unexpected source BIN',h)
base=json.load(open(HERE+'/base_v1008_exe_patch.json'))
tmp=dst+'.base.bin'
apply(src,tmp,[(int(a,16),bytes.fromhex(w)) for a,w in base.items()])
subprocess.check_call([sys.executable,HERE+'/mk1023_portable.py',dst+'.exe',tmp])
os.remove(tmp)
data=bytearray(open(dst+'.exe.bin','rb').read()); os.remove(dst+'.exe.bin')
# loading texture: same data as tools/build.py (assets/loading_text.txt holds the new rows at fixed offsets)
import importlib.util as _u; _sp=_u.spec_from_file_location('topbuild',os.path.join(HERE,'..','..','tools','build.py')); top=_u.module_from_spec(_sp); _sp.loader.exec_module(top)
img=bytearray(data); files=top.iso_files(img); touched=set(); n=0
for line in open(os.path.join(HERE,'..','..','assets','practice','loading_text.txt')):
    line=line.split('#')[0].strip()
    if not line: continue
    name,off,osha,rowhex=line.split(); flba,_=files[name]
    top.patch_file_bytes(img,flba,int(off,16),bytes.fromhex(rowhex),touched); n+=1
assert n==99,n
data=img
for s in touched:
    sec=bytearray(data[s*2352:(s+1)*2352]); fix_m2f1(sec); data[s*2352:(s+1)*2352]=sec
open(dst,'wb').write(data)
h=hashlib.sha1(data).hexdigest(); print('SHA-1',h,'OK' if h==OUT_SHA1 else 'MISMATCH (expected %s)'%OUT_SHA1)
sys.exit(0 if h==OUT_SHA1 else 1)

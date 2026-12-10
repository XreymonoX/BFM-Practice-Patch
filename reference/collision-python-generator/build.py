import sys,struct,hashlib; sys.path.insert(0,__import__('os').path.dirname(__import__('os').path.abspath(__file__))); from ecc import fix_m2f1
EXE_LBA=24; SS=2352
def addr2off(a): return a-0x80010000+0x800
def apply(src,dst,mods):
    data=bytearray(open(src,'rb').read())
    touched=set()
    for a,b in mods:
        o=addr2off(a)
        for i,x in enumerate(b):
            fo=o+i; sec=EXE_LBA+fo//2048
            data[sec*SS+24+fo%2048]=x; touched.add(sec)
    for sec in touched:
        s=bytearray(data[sec*SS:(sec+1)*SS]); fix_m2f1(s); data[sec*SS:(sec+1)*SS]=s
    open(dst,'wb').write(data)
    return sorted(touched)
def jal(t): return struct.pack('<I',0x0C000000|((t>>2)&0x3FFFFFF))
def words(*ws): return b''.join(struct.pack('<I',w) for w in ws)

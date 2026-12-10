# CD-ROM Mode 2 Form 1 EDC/ECC
EDC=[0]*256
for i in range(256):
    e=i
    for _ in range(8): e=(e>>1)^(0xD8018001 if e&1 else 0)
    EDC[i]=e
FF=[0]*256; FB=[0]*256
for i in range(256):
    j=(i<<1)^(0x11D if i&0x80 else 0); FF[i]=j&0xFF; FB[i^j&0xFF]=i
def edc(d):
    e=0
    for b in d: e=(e>>8)^EDC[(e^b)&0xFF]
    return e
def ecc_pq(sec, major_count, minor_count, major_mult, minor_inc, dest):
    size=major_count*minor_count
    for major in range(major_count):
        idx=(major>>1)*major_mult+(major&1); a=0; b=0
        for minor in range(minor_count):
            t=sec[0xC+idx]; idx+=minor_inc
            if idx>=size: idx-=size
            a^=t; b^=t; a=FF[a]
        a=FB[FF[a]^b]
        sec[dest+major]=a; sec[dest+major+major_count]=a^b
def fix_m2f1(sec):
    import struct
    struct.pack_into('<I',sec,0x818,edc(sec[0x10:0x818]))
    hdr=bytes(sec[0xC:0x10]); sec[0xC:0x10]=b'\0\0\0\0'
    ecc_pq(sec,86,24,2,86,0x81C)
    ecc_pq(sec,52,43,86,88,0x81C+0xAC)
    sec[0xC:0x10]=hdr

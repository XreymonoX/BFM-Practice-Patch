# v1.0.8: EXP display (Body/Mind/Fus/Lum: level, exp / exp for next level)
v1,a2_,a3_,t8_,t9_,s1,s2,s3,s4=3,6,7,24,25,17,18,19,20
ADDU=lambda d,a_,b_:R(a_,b_,d,0x21)
OR=lambda d,a_,b_:R(a_,b_,d,0x25)
SLL=lambda d,t,sh:R(0,t,d,(sh<<6))
DIVU=lambda a_,b_:R(a_,b_,0,0x1B)
MFHI=lambda d:R(0,0,d,0x10); MFLO=lambda d:R(0,0,d,0x12)
JR=lambda r_:R(r_,0,0,8)
HI=lambda a_:((a_+0x8000)>>16)&0xFFFF
def asm2(base,prog):
    lab={}; pc=base
    for x in prog:
        if isinstance(x,str): lab[x]=pc
        else: pc+=4
    out=[]; pc=base
    for x in prog:
        if isinstance(x,str): continue
        if isinstance(x,tuple) and len(x)==2:
            t_=lab[x[1]] if isinstance(x[1],str) else x[1]
            out.append(j(t_) if x[0]=='j' else jal(t_))
        elif isinstance(x,tuple):
            op,rs_,rt_,lb=x; out.append(br(op,rs_,rt_,pc,lab[lb]))
        else: out.append(x)
        pc+=4
    return out,lab
EXPT=0x80059074
NAMES=0x80059204; OFFS=NAMES+16
expt,_=asm2(EXPT,[
  I(15,0,t0,HI(NAMES)), I(9,t0,t0,NAMES&0xFFFF), SLL(t1,a0,2), ADDU(t0,t0,t1), I(35,t0,t2,0), 0, I(43,a1,t2,0),
  I(15,0,t3,0x8008), SLL(t1,a0,3), ADDU(t3,t3,t1), I(35,t3,t4,-0x711C), I(35,t3,t5,-0x7118),
  I(9,0,t6,0x20), I(40,a1,t6,4), I(40,a1,t6,9), I(9,0,t6,0x4C), I(40,a1,t6,5), I(9,0,t6,0x56), I(40,a1,t6,6),
  I(9,t4,t7,1), I(9,0,t8_,10), DIVU(t7,t8_), MFLO(t9_), MFHI(t6), I(9,t6,t6,0x30), I(40,a1,t6,8),
  (4,t9_,0,'W1'), I(9,0,t6,0x20), I(9,t9_,t6,0x30),
  'W1', I(40,a1,t6,7),
  I(11,t4,t6,29), (4,t6,0,'MAX'), I(15,0,t0,HI(OFFS)),
  I(9,t0,t0,OFFS&0xFFFF), ADDU(t0,t0,a0), I(36,t0,t6,0), SLL(t1,t4,4), ADDU(t1,t1,t6), I(15,0,t0,0x8006), ADDU(t0,t0,t1), I(37,t0,a2_,0x38F8),
  I(9,0,t6,0x20), I(40,a1,t6,10), I(40,a1,t6,11), I(40,a1,t6,12), I(40,a1,t6,13),
  I(9,a1,a3_,13), OR(v0,t5,0),
  'L1', DIVU(v0,t8_), MFHI(t6), MFLO(v0), I(9,t6,t6,0x30), I(40,a3_,t6,0), (5,v0,0,'L1'), I(9,a3_,a3_,-1),
  I(9,0,t6,0x2F), I(40,a1,t6,14),
  OR(v0,a2_,0), OR(v1,0,0),
  'L2', DIVU(v0,t8_), MFLO(v0), I(9,v1,v1,1), (5,v0,0,'L2'), 0,
  I(9,a1,a3_,14), ADDU(a3_,a3_,v1), I(40,a3_,0,1), OR(v0,a2_,0),
  'L3', DIVU(v0,t8_), MFHI(t6), MFLO(v0), I(9,t6,t6,0x30), I(40,a3_,t6,0), (5,v0,0,'L3'), I(9,a3_,a3_,-1),
  JR(ra), 0,
  'MAX', I(9,0,t6,0x20), I(40,a1,t6,10), I(9,0,t6,0x4D), I(40,a1,t6,11), I(9,0,t6,0x41), I(40,a1,t6,12),
  I(9,0,t6,0x58), I(40,a1,t6,13), JR(ra), I(40,a1,0,14)])
print('EXPT words',len(expt)); assert EXPT+4*len(expt)<=NAMES
put(EXPT,expt)
put(NAMES,[struct.unpack('<I',b)[0] for b in (b'BODY',b'MIND',b'FUS ',b'LUM ',bytes([0,4,12,8]))])
assert OFFS+4<=0x80059234
B2=0x80059E6C
b2,L2=asm2(B2,[
  'EXPH', I(36,s0,t0,0), I(9,s1,t1,-4), (5,t0,0,'RM'), I(11,t1,t1,4),
  (4,t1,0,'RM'), I(36,s0,t2,2), 0, I(12,t2,t2,0x10), (4,t2,0,'RM'), I(9,s1,a0,-4),
  ('jal',EXPT), OR(a1,s3,0), I(15,0,s4,8), OR(s4,s4,s2), ('j',0x8002C5D8), I(9,s2,s2,10),
  'RM', ('jal',0x8002C670), 0, ('j',0x8002C628), 0,
  'MTXT', I(9,0,t0,12), (5,a0,t0,'MT0'), I(15,0,t1,0x2020),
  I(13,t1,t1,0x2020), I(43,a1,t1,0), I(36,s0,t2,1), I(9,0,t3,11), (5,t2,t3,'MT1'), I(9,0,t3,0x2D), I(40,a1,t3,0),
  'MT1', I(15,0,t1,0x2050), I(13,t1,t1,0x5845), I(43,a1,t1,4),
  I(36,s0,t2,2), I(15,0,t0,0x8002), I(12,t2,t2,0x10),
  (4,t2,0,'MT2'), I(35,t0,t1,-14424), I(35,t0,t1,-14420),
  'MT2', 0, I(43,a1,t1,8), JR(ra), I(40,a1,0,12),
  'MT0', ('j',0x8001C648), 0,
  'DISP', I(9,0,t0,11), (5,a0,t0,'DP0'), I(36,s0,t1,2), 0, I(14,t1,t1,0x10), JR(ra), I(40,s0,t1,2),
  'DP0', ('j',0x8001C448), 0])
print('B2 words',len(b2)); assert B2+4*len(b2)<=0x80059F88
put(B2,b2)
over={0x8002C48C:I(11,t4,t6,12), 0x8002C490:I(9,0,t4,11), 0x8002C4D8:jal(L2['DISP']),
      0x8002C5A8:I(9,s1,a0,-3), 0x8002C5B4:jal(L2['MTXT']), 0x8002C620:j(L2['EXPH'])}

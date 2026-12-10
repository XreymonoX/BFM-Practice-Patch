import sys,struct; HERE=__import__('os').path.dirname(__import__('os').path.abspath(__file__)); sys.path.insert(0,HERE)
from build import apply
# ---------------- tiny assembler ----------------
zero,at,v0,v1,a0,a1,a2,a3=0,1,2,3,4,5,6,7
t0,t1,t2,t3,t4,t5,t6,t7=8,9,10,11,12,13,14,15
s0,s1,s2,s3,s4,s5,s6,s7=16,17,18,19,20,21,22,23
t8,t9,sp,fp,ra=24,25,29,30,31
def I(op,rs,rt,imm): return (op<<26)|(rs<<21)|(rt<<16)|(imm&0xFFFF)
def R(rs,rt,rd,sh,fn): return (rs<<21)|(rt<<16)|(rd<<11)|(sh<<6)|fn
ADDIU=lambda rt,rs,i:I(9,rs,rt,i); SLTI=lambda rt,rs,i:I(10,rs,rt,i); SLTIU=lambda rt,rs,i:I(11,rs,rt,i)
ANDI=lambda rt,rs,i:I(12,rs,rt,i); ORI=lambda rt,rs,i:I(13,rs,rt,i); LUI=lambda rt,i:I(15,0,rt,i)
LB=lambda rt,o,b:I(32,b,rt,o); LH=lambda rt,o,b:I(33,b,rt,o); LW=lambda rt,o,b:I(35,b,rt,o)
LBU=lambda rt,o,b:I(36,b,rt,o); LHU=lambda rt,o,b:I(37,b,rt,o)
SB=lambda rt,o,b:I(40,b,rt,o); SH=lambda rt,o,b:I(41,b,rt,o); SW=lambda rt,o,b:I(43,b,rt,o)
ADDU=lambda d,a,b:R(a,b,d,0,0x21); SUBU=lambda d,a,b:R(a,b,d,0,0x23); AND=lambda d,a,b:R(a,b,d,0,0x24)
OR=lambda d,a,b:R(a,b,d,0,0x25); SLT=lambda d,a,b:R(a,b,d,0,0x2A); SLTU=lambda d,a,b:R(a,b,d,0,0x2B)
SLL=lambda d,t,s:R(0,t,d,s,0); SRL=lambda d,t,s:R(0,t,d,s,2); SRA=lambda d,t,s:R(0,t,d,s,3)
SLLV=lambda d,t,s:R(s,t,d,0,4)
JR=lambda r:R(r,0,0,0,8)
MOVE=lambda d,s:OR(d,s,0)
NOP=0
def MUL(d,a,b): return [R(a,b,0,0,0x18), R(0,0,d,0,0x12)]
def DIV(d,a,b): return [R(a,b,0,0,0x1A), R(0,0,d,0,0x12)]
def ismd(x): return isinstance(x,int) and (x>>26)==0 and (x&0x3F) in (0x18,0x19,0x1A,0x1B)
def ismf(x): return isinstance(x,int) and (x>>26)==0 and (x&0x3F) in (0x10,0x12) and x!=0
def fixhaz(p):
    out=[]
    for x in p:
        if ismd(x):
            real=[y for y in out if not isinstance(y,str)][-2:]
            for k,y in enumerate(real):
                if ismf(y):
                    out.extend([NOP]*(k+1)); break
        out.append(x)
    return out

def LI(r,v):
    v&=0xFFFFFFFF
    if v<0x8000 or v>=0xFFFF8000: return [ADDIU(r,0,v)]
    if v&0xFFFF==0: return [LUI(r,v>>16)]
    return [LUI(r,v>>16), ORI(r,r,v&0xFFFF)]
def B(op,rs,rt,lab): return ('br',op,rs,rt,lab)
BEQ=lambda a,b,l:B(4,a,b,l); BNE=lambda a,b,l:B(5,a,b,l)
BLEZ=lambda a,l:B(6,a,0,l); BGTZ=lambda a,l:B(7,a,0,l)
def BLTZ(a,l): return ('br1',a,0,l)
def BGEZ(a,l): return ('br1',a,1,l)
J=lambda l:('j',l); JAL=lambda l:('jal',l)
LABELS={}
def flat(p):
    for x in p:
        if isinstance(x,list): yield from flat(x)
        else: yield x
def asm(base,prog):
    prog=fixhaz(list(flat(prog))); pc=base
    for x in prog:
        if isinstance(x,str): LABELS[x]=pc
        else: pc+=4
    return (base,prog)
def link(block):
    base,prog=block; out=[]; pc=base
    for x in prog:
        if isinstance(x,str): continue
        if isinstance(x,tuple):
            if x[0]=='br': _,op,rs,rt,l=x; t=LABELS[l]; assert -0x8000<=((t-pc-4)>>2)<0x8000, ('branch range',hex(pc),l); out.append((op<<26)|(rs<<21)|(rt<<16)|(((t-pc-4)>>2)&0xFFFF))
            elif x[0]=='br1': _,rs,rt,l=x; t=LABELS[l]; assert -0x8000<=((t-pc-4)>>2)<0x8000, ('branch range',hex(pc),l); out.append((1<<26)|(rs<<21)|(rt<<16)|(((t-pc-4)>>2)&0xFFFF))
            else:
                t=LABELS[x[1]] if isinstance(x[1],str) else x[1]
                out.append((0x08000000 if x[0]=='j' else 0x0C000000)|((t>>2)&0x3FFFFFF))
        else: out.append(x)
        pc+=4
    return base,out
SRLV=lambda d,t,s:R(s,t,d,0,6)
XOR_=lambda d,a,b:R(a,b,d,0,0x26)
def MFC2(rt,rd): return (0x12<<26)|(0<<21)|(rt<<16)|(rd<<11)
def CFC2(rt,rd): return (0x12<<26)|(2<<21)|(rt<<16)|(rd<<11)
def MTC2(rt,rd): return (0x12<<26)|(4<<21)|(rt<<16)|(rd<<11)
def CTC2(rt,rd): return (0x12<<26)|(6<<21)|(rt<<16)|(rd<<11)
RTPS=0x4A180001
# ---------------- layout ----------------
VARS=0x801FC900
BUF=0x801FA000; BUFEND=0x801FB800
BUF0=0x801F9800; BSZ=0x1880; BUF1=BUF0+BSZ; V_END=4
assert BUF1+BSZ<=VARS if "VARS" in dir() else True
CACHE=0x801FD000   # 256 slots x 32 bytes -> 0x801FE400
CAM=0x800AE688; HADDR=0x80126950; CTXP=0x80126CF4; MPOS=0x80126BF0; PAD=0x80078DC2
DRAWOTAG=0x80059CF4; HOOK=0x800108C8
RAD=int(sys.argv[3]) if len(sys.argv)>3 else 2
COL_FLOOR=0x00FF00; COL_CEIL=0x4040FF; COL_WALL=0xFFA000
V_MODE,V_PREV,V_PTR,V_OT0,V_P1,V_P2,V_P4,V_P5=0,2,8,0xC,0x10,0x14,0x18,0x1C
V_GS=0x20   # 11 saved gte ctrl words 0x20..0x4B
V_MENU,V_CUR,V_LAY,V_FILL,V_CI=0x4C,0x4D,0x4E,0x4F,0x1F4
NROW=9; MX0=-152; MY0=-108
NLAY=7
V_HN,V_HF,V_HT,V_HT2,V_HN2,V_HB,V_HR,V_HR2,V_HS,V_HD=0x400,0x404,0x405,0x406,0x408,0x410,0x440,0x540,0x640,0x660
SWB=0x801270A8; SWP=0x80126AF0; PMODEL=0x80126B78
T_SEG=0x80135888; T_SPH=0x8012D664
DATA=0x8004B7E0; DATA_END=0x8004BACC
NOR=lambda d,a,b:R(a,b,d,0,0x27)
XORI=lambda rt,rs,i:I(14,rs,rt,i)
PALRGB=[(0,255,0),(0,160,255),(255,64,64),(255,0,255),(255,255,0),(255,128,0),(255,255,255),(0,255,255)]
PALW=[(b<<16)|(g<<8)|r for r,g,b in PALRGB]
import glyphs
LBLB=glyphs.table(['FLOORS','WALLS','CEILINGS','OBJECTS','MUSASHI','SWORD','ATTACKS','RADIUS','FILL','>','1','2','3'])
PAL=DATA; LBL=0x8004c7ec
DATAB=b''.join(w.to_bytes(4,'little') for w in PALW)
assert DATA+len(DATAB)<=DATA_END
assert LBL+len(LBLB)<=0x8004cad8
def PALC(dst,idxreg,tmp):   # dst = PAL[idxreg] (idxreg clobbered)
    return [NOP, SLL(idxreg,idxreg,2), LI(tmp,PAL), ADDU(idxreg,idxreg,tmp), LW(dst,0,idxreg), NOP]

V_M,V_COL,V_NRM,V_DW=0x54,0x58,0x60,0xA0
V_X1,V_X2,V_X3,V_V,V_S,V_SV,V_CX0,V_HDR,V_SG0,V_SG1,V_MAGIC,V_BM=0xC0,0xCC,0xD8,0xE4,0x160,0x180,0x110,0x114,0x118,0x11C,0x1F0,0x200
def VBASE(r): return [LUI(r,VARS>>16), ORI(r,r,VARS&0xFFFF)]
GREGS=[0,1,2,3,4,5,6,7,24,25,26]
# ---------------- MAIN ----------------
main=asm(0x80016B60,[
 'MAIN', ADDIU(sp,sp,-64), SW(ra,60,sp), SW(a0,56,sp),
 SW(s0,16,sp),SW(s1,20,sp),SW(s2,24,sp),SW(s3,28,sp),SW(s4,32,sp),SW(s5,36,sp),SW(s6,40,sp),SW(s7,44,sp),
 VBASE(s0),
 LW(t0,V_MAGIC,s0), LI(t1,0x38564C43), BEQ(t0,t1,'M_OK'), NOP,
 SW(t1,V_MAGIC,s0), SW(0,0,s0), JAL('INIT'), SW(0,V_HDR,s0),
 'M_OK', SW(a0,56,sp), JAL('INP'), NOP, LW(a0,56,sp),
 'M_NOP', LBU(t4,V_MODE,s0), NOP, BEQ(t4,0,'M_DONE'), NOP,
 ADDIU(t0,a0,-0x3FFC), SW(t0,V_OT0,s0), JAL('BSEL'), NOP, BEQ(v0,0,'M_DONE'), NOP, JAL('HINS'), NOP,
 LBU(t0,V_MENU,s0), NOP, BEQ(t0,0,'M_NM'), NOP, JAL('MENUD'), NOP, 'M_NM',
 # collision header from Musashi
 LUI(t0,(CTXP+0x8000)>>16), LW(t0,CTXP&0xFFFF,t0), NOP, SRL(t1,t0,24), ADDIU(t2,0,0x80), BNE(t1,t2,'M_DONE'), NOP,
 LW(s1,0x20,t0), NOP, SRL(t1,s1,24), BNE(t1,t2,'M_DONE'), NOP,
 JAL('HCHK'), MOVE(a0,s1), BEQ(v0,0,'M_DONE'), NOP,
 LW(t1,0xC,s1), NOP, SW(t1,V_P1,s0), LW(t1,0x10,s1), NOP, SW(t1,V_P2,s0),
 LW(t1,0x18,s1), NOP, SW(t1,V_P4,s0), LW(t1,0x1C,s1), NOP, SW(t1,V_P5,s0),
 JAL('CSIG'), NOP,
 # clear bitmap (512 bytes)
 ADDIU(t0,s0,V_BM), ADDIU(t1,0,128),
 'M_BM', SW(0,0,t0), ADDIU(t1,t1,-1), BNE(t1,0,'M_BM'), ADDIU(t0,t0,4),
 JAL('GSAVE'), NOP, LBU(t0,V_LAY,s0), NOP, ANDI(t0,t0,16), BEQ(t0,0,'M_NMK'), NOP, LBU(t0,V_CI+4,s0)]+PALC(t0,t0,t1)+[SW(t0,V_COL,s0), JAL('MARK'), NOP, 'M_NMK', JAL('HIT'), NOP,
 # radius: byte 0->2, 1->3, 2->1
 LBU(a3,1,s0), NOP, ADDIU(a3,a3,1),
 LUI(t0,(MPOS+0x8000)>>16), LH(t1,MPOS&0xFFFF,t0), LH(t2,(MPOS+4)&0xFFFF,t0), LI(t3,0x8000),
 ADDU(t1,t1,t3), SRA(t1,t1,7), ANDI(t1,t1,0x1FF), ADDU(t2,t2,t3), SRA(t2,t2,7), ANDI(t2,t2,0x1FF),
 LHU(t3,0,s1), LHU(t4,2,s1), SUBU(t1,t1,t3), SUBU(t2,t2,t4),
 LHU(t5,4,s1), LHU(t6,6,s1), ADDIU(t5,t5,-1), ADDIU(t6,t6,-1),
 SUBU(t7,t1,a3), BGEZ(t7,'M_A1'), NOP, MOVE(t7,0), 'M_A1', SW(t7,V_CX0,s0),
 ADDU(s5,t1,a3), SLT(t8,t5,s5), BEQ(t8,0,'M_A2'), NOP, MOVE(s5,t5), 'M_A2',
 SUBU(s2,t2,a3), BGEZ(s2,'M_A3'), NOP, MOVE(s2,0), 'M_A3',
 ADDU(s4,t2,a3), SLT(t8,t6,s4), BEQ(t8,0,'M_LZ'), NOP, MOVE(s4,t6),
 'M_LZ', SLT(t8,s4,s2), BNE(t8,0,'M_OB'), NOP, LW(s3,V_CX0,s0), NOP,
 'M_LX', SLT(t8,s5,s3), BNE(t8,0,'M_NZ'), NOP,
 LHU(t0,4,s1), NOP, MUL(t1,s2,t0), ADDU(t1,t1,s3), SLL(t1,t1,2), LW(t2,8,s1), NOP, ADDU(t2,t2,t1),
 LHU(t3,0,t2), LHU(s7,2,t2), ORI(t4,0,0xFFFF), BEQ(t3,t4,'M_NX'), LW(t5,0x14,s1), SLTIU(t8,s7,129), BNE(t8,0,'M_CN'), ADDU(s6,t5,t3), ADDIU(s7,0,128), 'M_CN',
 'M_LE', BEQ(s7,0,'M_NX'), NOP, LHU(a0,0,s6), JAL('POLY'), NOP, BEQ(v0,0,'M_END'), ADDIU(s6,s6,2),
 J('M_LE'), ADDIU(s7,s7,-1),
 'M_NX', J('M_LX'), ADDIU(s3,s3,1),
 'M_NZ', J('M_LZ'), ADDIU(s2,s2,1),
 'M_OB', LBU(t0,V_LAY,s0), NOP, ANDI(t0,t0,8), BEQ(t0,0,'M_END'), NOP, JAL('OBJ'), NOP,
 'M_END', JAL('GRST'), NOP,
 'M_DONE', SW(0,V_HN,s0), LW(s0,16,sp),LW(s1,20,sp),LW(s2,24,sp),LW(s3,28,sp),LW(s4,32,sp),LW(s5,36,sp),LW(s6,40,sp),LW(s7,44,sp),
 LW(a0,56,sp), LW(ra,60,sp), J(DRAWOTAG), ADDIU(sp,sp,64),
])
# ---------------- POLY A: dedupe, cache lookup, fill on miss ----------------
polya=asm(0x80059074,[
 'POLY', ADDIU(sp,sp,-40), SW(ra,36,sp), SW(s0,16,sp), SW(s1,20,sp), SW(s2,24,sp), SW(s3,28,sp),
 VBASE(s0),
 SRL(t0,a0,15), ANDI(t1,a0,0x7FFF), SLTIU(t2,t1,2048), BEQ(t2,0,'P_NB'), SLL(t3,t0,8),
 SRL(t4,t1,3), ADDU(t3,t3,t4), ADDU(t3,t3,s0), LBU(t5,V_BM,t3), ANDI(t6,t1,7), ADDIU(t7,0,1), SLLV(t7,t7,t6),
 AND(t8,t5,t7), BNE(t8,0,'PA_RET1'), OR(t5,t5,t7), SB(t5,V_BM,t3),
 'P_NB',
 SRL(t2,a0,8), ADDU(t2,t2,a0), ANDI(t2,t2,0xFF), SLL(t2,t2,5), LI(t3,CACHE), ADDU(s3,t2,t3),
 LHU(t2,0,s3), ADDIU(t3,a0,1), ANDI(t3,t3,0xFFFF), BEQ(t2,t3,'P_HIT'), NOP,
 SH(t3,0,s3),
 BEQ(t0,0,'P_TRI'), NOP,
 LW(t2,V_P5,s0), ADDIU(t3,0,22), MUL(t4,t1,t3), ADDU(s1,t2,t4), J('P_LD'), ADDIU(s2,0,4),
 'P_TRI', LW(t2,V_P4,s0), ADDIU(t3,0,18), MUL(t4,t1,t3), ADDU(s1,t2,t4), ADDIU(s2,0,3),
 'P_LD', SW(s2,V_M,s0), SB(s2,2,s3), SB(0,4,s3),
 ADDIU(t9,s2,1), ADDIU(t0,s1,2), ADDIU(t1,s0,V_NRM), ADDIU(t2,s0,V_DW), LW(t7,V_P2,s0), LW(t8,V_P1,s0),
 'P_PL', LH(t3,0,t0), LH(t4,2,t0), SLL(t3,t3,3), ADDU(t3,t3,t7), LH(t5,0,t3), LH(t6,2,t3), SW(t5,0,t1), SW(t6,4,t1),
 LH(t5,4,t3), SLL(t4,t4,2), SW(t5,8,t1), ADDU(t4,t4,t8), LW(t5,0,t4), ADDIU(t0,t0,4), SRA(t5,t5,12), SW(t5,0,t2),
 ADDIU(t1,t1,12), ADDIU(t9,t9,-1), BNE(t9,0,'P_PL'), ADDIU(t2,t2,4),
 # kind by plane normal y: 0 floor, 1 wall, 2 ceiling
 LW(t0,V_NRM+4,s0), ADDIU(t1,0,0), SLTI(t2,t0,-2048), BNE(t2,0,'P_KS'), NOP,
 ADDIU(t1,0,1), SLTI(t2,t0,2049), BNE(t2,0,'P_KS'), NOP, ADDIU(t1,0,2),
 'P_KS', SB(t1,3,s3),
 J('P_FV'), MOVE(s1,0),
 'P_HIT', J('P_HB'), NOP,
 'PA_RET1', J('P_RET1'), NOP,
])
# ---------------- POLY B: vertex fill loop, hit path, project ----------------
polyb=asm(0x80016110,[
 'P_FV', JAL('VERT'), MOVE(a0,s1), BEQ(v0,0,'P_VI'), SLL(t0,s1,1),
 ADDU(t0,t0,s1), SLL(t0,t0,1), ADDU(t2,t0,s3), LW(t3,V_V,s0), LW(t4,V_V+4,s0), LW(t5,V_V+8,s0), SH(t3,6,t2), SH(t4,8,t2), SH(t5,10,t2),
 LBU(t0,4,s3), ADDIU(t1,0,1), SLLV(t1,t1,s1), OR(t0,t0,t1), SB(t0,4,s3),
 'P_VI', ADDIU(s1,s1,1), BNE(s1,s2,'P_FV'), NOP,
 'P_HB', LBU(s2,2,s3), LBU(t0,3,s3), LBU(t1,V_LAY,s0), NOP, SRLV(t1,t1,t0), ANDI(t1,t1,1), BEQ(t1,0,'P_RET1'), ADDU(t1,s0,t0),
 LBU(t1,V_CI,t1)]+PALC(t1,t1,t2)+[
 'P_CS', SW(t1,V_COL,s0), MOVE(s1,0),
 'P_PJ', LBU(t0,4,s3), NOP, SRLV(t0,t0,s1), ANDI(t0,t0,1), ADDU(t1,s0,s1), BEQ(t0,0,'P_PN'), SB(0,V_SV,t1),
 SLL(t0,s1,1), ADDU(t0,t0,s1), SLL(t0,t0,1), ADDU(a1,t0,s3), JAL('GP'), MOVE(a0,s1),
 'P_PN', ADDIU(s1,s1,1), BNE(s1,s2,'P_PJ'), NOP,
 J('P_EM'), NOP,
 'P_RET1', J('P_RET'), ADDIU(v0,0,1),
 'P_RET0', MOVE(v0,0),
 'P_RET', LW(ra,36,sp), LW(s0,16,sp), LW(s1,20,sp), LW(s2,24,sp), LW(s3,28,sp), JR(ra), ADDIU(sp,sp,40),
])
# ---------------- POLY C: emit polyline (all vertices valid) ----------------
polyc=asm(0x8002F12C,[
 'P_EM', MOVE(t0,0), MOVE(t1,0),
 'E_C', ADDU(t2,s0,t0), LBU(t2,V_SV,t2), ADDIU(t0,t0,1), ADDU(t1,t1,t2), BNE(t0,s2,'E_C'), NOP,
 BEQ(t1,0,'P_RET1'), NOP,
 LW(t4,V_PTR,s0), LW(t5,V_END,s0), NOP, ADDIU(t5,t5,-64), SLTU(t6,t5,t4), BNE(t6,0,'P_RET0'), NOP,
 LW(t5,V_OT0,s0), LW(t8,V_COL,s0), LW(t6,0,t5), LI(t7,0x00FFFFFF),
 BEQ(t1,s2,'PC_FULL'), NOP, J('E_LINES'), NOP, 'PC_FULL',
 AND(t9,t6,t7), ADDIU(t3,s2,3), SLL(t3,t3,24), OR(t9,t9,t3), SW(t9,0,t4), LUI(t3,0x4800), OR(t3,t8,t3), SW(t3,4,t4),
 MOVE(t0,0), ADDIU(t1,t4,8),
 'E_PV', SLL(t2,t0,2), ADDU(t2,t2,s0), LW(t2,V_S,t2), ADDIU(t0,t0,1), SW(t2,0,t1), BNE(t0,s2,'E_PV'), ADDIU(t1,t1,4),
 LW(t2,V_S,s0), LI(t3,0x55555555), SW(t2,0,t1), SW(t3,4,t1), ADDIU(t1,t1,8),
 AND(t9,t4,t7), LUI(t3,0xFF00), AND(t6,t6,t3), OR(t6,t6,t9), SW(t6,0,t5), SW(t1,V_PTR,s0), J('FILLP'), NOP,
])
# ---------------- POLY D: separate lines when some vertex is off-screen ----------------
polyd=asm(0x8005991C,[
 'E_LINES', MOVE(t0,0), LUI(t3,0x4000), OR(t8,t8,t3),
 'E_L', ADDIU(t1,t0,1), BNE(t1,s2,'E_L1'), NOP, MOVE(t1,0), 'E_L1',
 ADDU(t2,s0,t0), LBU(t2,V_SV,t2), ADDU(t3,s0,t1), LBU(t3,V_SV,t3), BEQ(t2,0,'E_LN'), NOP, BEQ(t3,0,'E_LN'), NOP,
 AND(t9,t6,t7), LUI(t2,0x0300), OR(t9,t9,t2), SW(t9,0,t4), SW(t8,4,t4),
 SLL(t2,t0,2), ADDU(t2,t2,s0), LW(t2,V_S,t2), SLL(t3,t1,2), ADDU(t3,t3,s0), LW(t3,V_S,t3), SW(t2,8,t4), SW(t3,12,t4),
 AND(t9,t4,t7), LUI(t2,0xFF00), AND(t6,t6,t2), OR(t6,t6,t9), ADDIU(t4,t4,16),
 'E_LN', ADDIU(t0,t0,1), BNE(t0,s2,'E_L'), NOP,
 'E_ST', SW(t6,0,t5), J('P_RET1'), SW(t4,V_PTR,s0),
])
# ---------------- GP: project cached vertex a1 -> S[a0], SV[a0] (GTE RTPS) ----------------
gp=asm(0x8001C448,[
 'GP', LH(t0,6,a1), LH(t1,8,a1), LH(t2,10,a1), ANDI(t0,t0,0xFFFF), SLL(t1,t1,16), OR(t0,t0,t1),
 MTC2(t0,0), MTC2(t2,1), NOP, NOP, RTPS,
 MFC2(t0,14), MFC2(t1,19), CFC2(t2,31), VBASE(t9), LUI(t3,0x2), ORI(t3,t3,0x6000), AND(t2,t2,t3), BNE(t2,0,'G_BAD'),
 SLTI(t1,t1,32), BNE(t1,0,'G_BAD'), SLL(t2,a0,2), ADDU(t2,t2,t9), SW(t0,V_S,t2), ADDU(t2,t9,a0), ADDIU(t3,0,1), JR(ra), SB(t3,V_SV,t2),
 'G_BAD', JR(ra), NOP,
])
def gsave():
    p=['GSAVE']+VBASE(t9)
    regs=GREGS; p+=[CFC2(t0,regs[0])]
    for i in range(1,len(regs)):
        p+=[CFC2(t1 if i%2 else t0,regs[i]), SW(t0 if i%2 else t1,V_GS+4*(i-1),t9)]
    last=len(regs)-1; p+=[NOP, SW(t1 if last%2 else t0,V_GS+4*last,t9), J('GCAM'), NOP]
    return p
gsv=asm(0x80037EA0,gsave())
gcam=asm(0x80052E68,[
 'GCAM', LUI(t8,(CAM+0x8000)>>16), ADDIU(t8,t8,CAM&0xFFFF),
 LW(t0,0,t8), LW(t1,4,t8), CTC2(t0,0), LW(t0,8,t8), CTC2(t1,1), LW(t1,12,t8), CTC2(t0,2), LW(t0,16,t8), CTC2(t1,3),
 LW(t1,20,t8), CTC2(t0,4), LW(t0,24,t8), CTC2(t1,5), LW(t1,28,t8), CTC2(t0,6), LUI(t0,(HADDR+0x8000)>>16), CTC2(t1,7),
 LW(t0,HADDR&0xFFFF,t0), CTC2(0,24), CTC2(0,25), CTC2(t0,26), JR(ra), NOP,
])
def grst():
    p=['GRST']+VBASE(t9)+[LW(t0,V_GS,t9)]
    for i in range(1,len(GREGS)):
        p+=[LW(t1 if i%2 else t0,V_GS+4*i,t9), CTC2(t0 if i%2 else t1,GREGS[i-1])]
    last=len(GREGS)-1; p+=[NOP, CTC2(t1 if last%2 else t0,GREGS[last]), JR(ra), NOP]
    return p
grs=asm(0x800462E0,grst())
csig=asm(0x80052F38,['CSIG',
 # cache signature: header ptr + first two words
 LW(t0,V_HDR,s0), LW(t1,0,s1), LW(t2,4,s1), LW(t3,V_SG0,s0), LW(t4,V_SG1,s0),
 BNE(t0,s1,'C_CC'), NOP, BNE(t1,t3,'C_CC'), NOP, BEQ(t2,t4,'C_RET'), NOP,
 'C_CC', SW(s1,V_HDR,s0), SW(t1,V_SG0,s0), SW(t2,V_SG1,s0),
 LI(t0,CACHE), ADDIU(t1,0,256),
 'C_CCL', SW(0,0,t0), ADDIU(t1,t1,-1), BNE(t1,0,'C_CCL'), ADDIU(t0,t0,32),
 'C_RET', JR(ra), NOP,
])

MK=0x130; MR=40; MH=120; COL_MARK=0x00FFFF
mark=asm(0x8001F97C,[
 'MARK', ADDIU(sp,sp,-32), SW(ra,28,sp), SW(s0,16,sp),
 VBASE(s0), LUI(t0,(MPOS+0x8000)>>16), LH(t1,MPOS&0xFFFF,t0), LH(t2,(MPOS+2)&0xFFFF,t0), LH(t3,(MPOS+4)&0xFFFF,t0),
 ADDIU(t4,t1,-MR), SH(t4,MK+0,s0), SH(t2,MK+2,s0), SH(t3,MK+4,s0),
 ADDIU(t4,t1,MR), SH(t4,MK+6,s0), SH(t2,MK+8,s0), SH(t3,MK+10,s0),
 SH(t1,MK+12,s0), SH(t2,MK+14,s0), ADDIU(t4,t3,-MR), SH(t4,MK+16,s0),
 J('MARK2'), NOP,
])
mark2=asm(0x8005A590,[
 'MARK2', SH(t1,MK+18,s0), SH(t2,MK+20,s0), ADDIU(t4,t3,MR), SH(t4,MK+22,s0),
 SH(t1,MK+24,s0), SH(t2,MK+26,s0), SH(t3,MK+28,s0),
 SH(t1,MK+30,s0), ADDIU(t4,t2,-MH), SH(t4,MK+32,s0), SH(t3,MK+34,s0),
 JAL('SEG'), ADDIU(a1,s0,MK-6),
 JAL('SEG'), ADDIU(a1,s0,MK+12-6),
 JAL('SEG'), ADDIU(a1,s0,MK+24-6),
 LW(ra,28,sp), LW(s0,16,sp), JR(ra), ADDIU(sp,sp,32),
])
# SEG(a1 = point A minus 6; point B follows at +6): project both, emit yellow line
seg=asm(0x80035210,[
 'SEG', ADDIU(sp,sp,-24), SW(ra,20,sp), SW(a1,16,sp),
 JAL('GP'), MOVE(a0,0), LW(a1,16,sp), ADDIU(a0,0,1), JAL('GP'), ADDIU(a1,a1,6),
 VBASE(t9), LBU(t0,V_SV,t9), LBU(t1,V_SV+1,t9), LW(ra,20,sp), BEQ(t0,0,'S_RET'), NOP, BEQ(t1,0,'S_RET'), NOP,
 LW(a1,V_S,t9), LW(a2,V_S+4,t9), J('LINE'), ADDIU(sp,sp,24),
 'S_RET', JR(ra), ADDIU(sp,sp,24),
])
seg2=asm(0x80058B94,[
 'LINE', LW(t4,V_PTR,t9), LW(t5,V_OT0,t9), LI(t7,0x00FFFFFF), LW(t6,0,t5), LW(t8,V_COL,t9),
 AND(t0,t6,t7), LUI(t3,0x0300), OR(t0,t0,t3), SW(t0,0,t4), LUI(t3,0x4000), OR(t8,t8,t3), SW(t8,4,t4), SW(a1,8,t4), SW(a2,12,t4),
 AND(t0,t4,t7), LUI(t3,0xFF00), AND(t6,t6,t3), OR(t6,t6,t0), SW(t6,0,t5), ADDIU(t4,t4,16), JR(ra), SW(t4,V_PTR,t9),
])

# ---------------- object collision boxes ----------------
POOL0=0x801202A0; POOL1=0x80126720; PLAYER=0x80126B58
COL_OBJ=0xFF00FF; COL_PLY=0x00FFFF; V_M3=0x190
MVMVA_NONE=0x4A486012; MVMVA_TR=0x4A480012

# ---- hooks placed at a fixed address so the installer can build J words ----
hooks=asm(0x8004ce04,[
 # segment-vs-box test (func_80135888): record segment a2->a3 when the target is Musashi's box list
 'HK1', ADDIU(sp,sp,-0x50), SW(s3,0x3C,sp),
 LUI(t0,PMODEL>>16), LW(t0,PMODEL&0xFFFF,t0), NOP, BNE(a0,t0,'HK1X'), NOP,
 VBASE(t1), LW(t2,V_HN,t1), NOP, SLTIU(t3,t2,16), BEQ(t3,0,'HK1X'), SLL(t3,t2,4), ADDU(t3,t3,t1),
 SH(0,V_HR,t3), LH(t4,0,a2), LH(t5,2,a2), LH(t6,4,a2), SH(t4,V_HR+4,t3), SH(t5,V_HR+6,t3), SH(t6,V_HR+8,t3),
 LH(t4,0,a3), LH(t5,2,a3), LH(t6,4,a3), SH(t4,V_HR+10,t3), SH(t5,V_HR+12,t3), SH(t6,V_HR+14,t3),
 LH(t7,V_HR+4,t3), NOP, SUBU(t7,t4,t7), ADDIU(t7,t7,1024), SLTIU(t7,t7,2048), BEQ(t7,0,'HK1X'),
 LH(t7,V_HR+6,t3), NOP, SUBU(t7,t5,t7), ADDIU(t7,t7,1024), SLTIU(t7,t7,2048), BEQ(t7,0,'HK1X'),
 LH(t7,V_HR+8,t3), NOP, SUBU(t7,t6,t7), ADDIU(t7,t7,1024), SLTIU(t7,t7,2048), BEQ(t7,0,'HK1X'), NOP,
 ADDIU(t2,t2,1), SW(t2,V_HN,t1),
 'HK1X', J(T_SEG+8), NOP,
 # sphere test vs Musashi (func_8012D664): centre a0, radius a1+0x20
 'HK2', ADDIU(sp,sp,-0x30), SW(s1,0x24,sp),
 VBASE(t1), LW(t2,V_HN,t1), NOP, SLTIU(t3,t2,16), BEQ(t3,0,'HK2X'), SLL(t3,t2,4), ADDU(t3,t3,t1),
 ADDIU(t4,0,1), SH(t4,V_HR,t3), LH(t4,0,a0), LH(t5,2,a0), LH(t6,4,a0), ADDIU(t7,a1,0x20),
 SH(t4,V_HR+4,t3), SH(t5,V_HR+6,t3), SH(t6,V_HR+8,t3), SH(t7,V_HR+10,t3),
 ADDIU(t2,t2,1), SW(t2,V_HN,t1),
 'HK2X', J(T_SPH+8), NOP,
])
JHK1=0x08000000|((LABELS['HK1']>>2)&0x3FFFFFF); JHK2=0x08000000|((LABELS['HK2']>>2)&0x3FFFFFF)
objcode=[
 'OBJ', ADDIU(sp,sp,-24), SW(ra,20,sp), VBASE(s0), LI(s1,POOL0), LI(s2,POOL1),
 'O_L', LHU(t0,0,s1), LW(a1,0x58,s1), BEQ(t0,0,'O_N'), NOP, BGEZ(a1,'O_N'), NOP,
 LBU(a2,V_CI+3,s0)]+PALC(a2,a2,t9)+[JAL('OBJ1'), MOVE(a0,s1), BEQ(v0,0,'O_X'), NOP,
 'O_N', ADDIU(s1,s1,0x10C), BNE(s1,s2,'O_L'), NOP,
 LI(s1,PLAYER), LW(a1,0x38,s1), NOP, BEQ(a1,0,'O_X'), NOP, LBU(a2,V_CI+4,s0)]+PALC(a2,a2,t9)+[JAL('OBJ1'), MOVE(a0,s1),
 'O_X', LW(ra,20,sp), NOP, JR(ra), ADDIU(sp,sp,24),
 # OBJ1(a0=ent, a1=collision word, a2=colour) -> v0=0 if buffer full
 'OBJ1', ADDIU(sp,sp,-32), SW(ra,28,sp), SW(s3,16,sp), SW(s4,20,sp), SW(a2,V_COL,s0),
 LW(t0,0x20,a0), ADDIU(t2,0,0x400), SRL(t1,t0,21), BNE(t1,t2,'B1_OK'), LUI(t3,0x0FFF), ORI(t3,t3,0xFFFF), AND(s3,a1,t3), LUI(t3,0x8000), OR(s3,s3,t3), SRL(t1,s3,21), BNE(t1,t2,'B1_OK'), NOP,
 JAL('OSET'), MOVE(a0,t0), ADDIU(s4,0,4),
 'B1_L', JAL('BOX'), MOVE(a0,s3), BEQ(v0,0,'B1_RET'), NOP,
 LW(s3,0,s3), ADDIU(s4,s4,-1), BEQ(s4,0,'B1_OK'), SRL(t1,s3,21), ADDIU(t2,0,0x400), BEQ(t1,t2,'B1_L'), NOP,
 'B1_OK', ADDIU(v0,0,1),
 'B1_RET', LW(ra,28,sp), LW(s3,16,sp), LW(s4,20,sp), JR(ra), ADDIU(sp,sp,32),
 # OSET(a0=model): GTE RT/TR = camera * object matrix (model+0x34) via libgte CompMatrixLV
 'OSET', ADDIU(sp,sp,-24), SW(ra,20,sp), ADDIU(a1,a0,0x34), LI(a0,CAM), VBASE(a2), JAL(0x8004891C), ADDIU(a2,a2,V_M3),
 VBASE(a0), JAL(0x8004914C), ADDIU(a0,a0,V_M3),
 VBASE(a0), JAL(0x800491AC), ADDIU(a0,a0,V_M3),
 LW(ra,20,sp), NOP, JR(ra), ADDIU(sp,sp,24),
 # BOX(a0=box): project 8 corners, emit 12 lines; v0=0 if buffer full
 'BOX', ADDIU(sp,sp,-24), SW(ra,20,sp), VBASE(t9), MOVE(t8,0),
 'BX_L', SRL(t3,t8,1), XOR_(t4,t8,t3), ANDI(t4,t4,1), SLL(t4,t4,1), ADDU(t4,t4,a0), LH(t0,4,t4),
 SRL(t4,t8,2), SLL(t4,t4,1), ADDU(t4,t4,a0), LH(t1,8,t4),
 ANDI(t4,t3,1), SLL(t4,t4,1), ADDU(t4,t4,a0), LH(t2,0xC,t4),
 ANDI(t0,t0,0xFFFF), SLL(t1,t1,16), OR(t0,t0,t1), MTC2(t0,0), MTC2(t2,1), NOP, NOP, RTPS,
 MFC2(t0,14), MFC2(t1,19), CFC2(t2,31), LUI(t3,0x2), ORI(t3,t3,0x6000), AND(t2,t2,t3), BNE(t2,0,'BX_SK'), SLTI(t1,t1,32), BNE(t1,0,'BX_SK'), SLL(t3,t8,2),
 ADDU(t3,t3,t9), SW(t0,V_S,t3), ADDIU(t8,t8,1), SLTIU(t3,t8,8), BNE(t3,0,'BX_L'), NOP,
 LW(t4,V_PTR,t9), LW(t5,V_END,t9), NOP, ADDIU(t5,t5,-200), SLTU(t6,t5,t4), BNE(t6,0,'BX_RET'), MOVE(v0,0),
 MOVE(a3,0),
 'BX_E', ADDIU(a2,a3,1), ANDI(a2,a2,3), JAL('EMI'), MOVE(a1,a3),
 ADDIU(a2,a3,1), ANDI(a2,a2,3), ADDIU(a2,a2,4), JAL('EMI'), ADDIU(a1,a3,4),
 ADDIU(a2,a3,4), JAL('EMI'), MOVE(a1,a3),
 ADDIU(a3,a3,1), SLTIU(t0,a3,4), BNE(t0,0,'BX_E'), NOP,
 'BX_SK', ADDIU(v0,0,1),
 'BX_RET', LW(ra,20,sp), NOP, JR(ra), ADDIU(sp,sp,24),
 'EMI', SLL(a1,a1,2), ADDU(a1,a1,t9), LW(a1,V_S,a1), SLL(a2,a2,2), ADDU(a2,a2,t9), J('LINE'), LW(a2,V_S,a2),
 # BSEL(t0=ot0, a0=ot end): v0=0 if ot0 already links into our buffers (OT not cleared); else pick buffer per OT
'BSEL', LW(t1,0,t0), LI(t2,0x00FFFFFF), AND(t1,t1,t2), LI(t2,BUF0&0xFFFFFF), SLTU(t3,t1,t2), BNE(t3,0,'BS_2'), NOP,
 LI(t2,(BUF1+BSZ)&0xFFFFFF), SLTU(t3,t1,t2), BNE(t3,0,'BS_NO'), NOP,
'BS_2', LUI(t2,0x20), SLTU(t3,t1,t2), BNE(t3,0,'BS_OK'), NOP, LUI(t2,0x22), SLTU(t3,t1,t2), BEQ(t3,0,'BS_OK'), NOP,
'BS_NO', JR(ra), MOVE(v0,0),
'BS_OK', LUI(t5,0x8000), LW(t6,0x80,t5), LW(t7,0x84,t5), LUI(t5,0x8020), LW(t8,0x80,t5), LW(t9,0x84,t5), ANDI(t4,a0,0x4000),
 BNE(t6,t8,'BS_BIG'), NOP, BEQ(t7,t9,'BS_SM'), NOP,
'BS_BIG', LUI(t3,0x8020), BEQ(t4,0,'BS_BB'), NOP, LUI(t3,0x8021), 'BS_BB', SW(t3,V_PTR,s0), LUI(t5,1), ADDU(t3,t3,t5), SW(t3,V_END,s0), JR(ra), ADDIU(v0,0,1),
'BS_SM', LI(t3,BUF0), ANDI(t4,a0,0x4000), BEQ(t4,0,'BS_S'), NOP, LI(t3,BUF1), 'BS_S', SW(t3,V_PTR,s0), ADDIU(t3,t3,BSZ), SW(t3,V_END,s0), JR(ra), ADDIU(v0,0,1),

# INIT: defaults after first boot
'INIT', ADDIU(t0,0,1), SB(t0,1,s0), ADDIU(t0,0,0x7F), SB(t0,V_LAY,s0), SB(0,V_MENU,s0), SB(0,V_CUR,s0), SB(0,V_FILL,s0),
 LI(t0,0x03020100), SW(t0,V_CI,s0), LI(t0,0x00050704), JR(ra), SW(t0,V_CI+4,s0),
# INP: pad edges -> viewer toggle / menu
'INP', LUI(t0,(PAD+0x8000)>>16), LHU(t1,PAD&0xFFFF,t0), LHU(t2,V_PREV,s0), SH(t1,V_PREV,s0),
 NOR(t3,t2,0), AND(t3,t1,t3), LBU(t4,V_MENU,s0), NOP, BEQ(t4,0,'I_CL'), NOP,
 ANDI(t5,t3,0x210), BNE(t5,0,'I_MC'), ANDI(t5,t1,0x104), XORI(t5,t5,0x104), BNE(t5,0,'I_M1'), ANDI(t5,t2,0x104), XORI(t5,t5,0x104), BEQ(t5,0,'I_M1'), NOP,
'I_MC', JR(ra), SB(0,V_MENU,s0),
'I_M1', LBU(t6,V_CUR,s0), ANDI(t5,t3,0x1000), BEQ(t5,0,'I_M2'), NOP, ADDIU(t6,t6,-1), BGEZ(t6,'I_MS'), NOP, J('I_MS'), ADDIU(t6,0,NROW-1),
'I_M2', ANDI(t5,t3,0x4000), BEQ(t5,0,'I_M3'), NOP, ADDIU(t6,t6,1), SLTIU(t5,t6,NROW), BNE(t5,0,'I_MS'), NOP, MOVE(t6,0),
'I_MS', SB(t6,V_CUR,s0),
'I_M3', SLTIU(t5,t6,NLAY), BEQ(t5,0,'I_RAD'), NOP,
 ANDI(t5,t3,0x40), BEQ(t5,0,'I_M4'), NOP, LBU(t7,V_LAY,s0), ADDIU(t8,0,1), SLLV(t8,t8,t6), XOR_(t7,t7,t8), SB(t7,V_LAY,s0),
'I_M4', ADDU(t9,s0,t6), LBU(t7,V_CI,t9), ANDI(t5,t3,0x2000), BEQ(t5,0,'I_M5'), NOP, ADDIU(t7,t7,1),
'I_M5', ANDI(t5,t3,0x8000), BEQ(t5,0,'I_M6'), NOP, ADDIU(t7,t7,-1),
'I_M6', ANDI(t7,t7,7), JR(ra), SB(t7,V_CI,t9),
'I_RAD', ANDI(t5,t3,0xA040), BEQ(t5,0,'I_RX'), ADDIU(t5,0,NLAY+1), BNE(t6,t5,'I_RC'), NOP, LBU(t5,V_FILL,s0), NOP, XORI(t5,t5,1), JR(ra), SB(t5,V_FILL,s0),
'I_RX', JR(ra), NOP,
'I_CL', ANDI(t5,t1,0x104), XORI(t5,t5,0x104), BNE(t5,0,'I_L3'), ANDI(t5,t2,0x104), XORI(t5,t5,0x104), BEQ(t5,0,'I_L3'), ADDIU(t6,0,1),
 SB(t6,V_MENU,s0), JR(ra), SB(t6,V_MODE,s0),
'I_L3', ANDI(t5,t3,0x200), BEQ(t5,0,'I_R3'), NOP,
'I_TG', LBU(t5,V_MODE,s0), SW(0,V_HDR,s0), XORI(t5,t5,1), JR(ra), SB(t5,V_MODE,s0),
'I_R3', ANDI(t5,t3,0x400), BEQ(t5,0,'I_RX'), NOP,
'I_RC', LBU(t5,1,s0), NOP, ADDIU(t5,t5,1), SLTIU(t6,t5,3), BNE(t6,0,'I_RS'), NOP, MOVE(t5,0), 'I_RS', JR(ra), SB(t5,1,s0),
# EMT(a0=entry,a1=x,a2=y,a3=colour): emit label polylines; v0=0 if buffer full
'EMT', LI(t0,LBL), SLL(t1,a0,1), ADDU(t1,t0,t1), LHU(t1,0,t1), NOP, ADDU(t9,t0,t1), LBU(t8,0,t9), ADDIU(t9,t9,1),
'EM_P', BEQ(t8,0,'EM_OK'), NOP,
 LBU(t2,0,t9), ADDIU(t9,t9,1),
 LBU(t0,0,t9), LBU(t3,1,t9), ADDIU(t9,t9,2), ADDU(t0,t0,a1), ADDU(t3,t3,a2), SLL(t3,t3,16), ANDI(t0,t0,0xFFFF), OR(t6,t0,t3), ADDIU(t2,t2,-1),
'EM_V', LW(t4,V_PTR,s0), LW(t5,V_END,s0), NOP, ADDIU(t5,t5,-64), SLTU(t1,t5,t4), BNE(t1,0,'EM_F'), NOP,
 LBU(t0,0,t9), LBU(t3,1,t9), ADDIU(t9,t9,2), ADDU(t0,t0,a1), ADDU(t3,t3,a2), SLL(t3,t3,16), ANDI(t0,t0,0xFFFF), OR(t0,t0,t3),
 LUI(t3,0x4000), OR(t3,a3,t3), SW(t3,4,t4), SW(t6,8,t4), SW(t0,12,t4), MOVE(t6,t0),
 LW(t5,V_OT0,s0), LI(t7,0xFFFFFF), LW(t0,0,t5), LUI(t1,0x0300), NOP, AND(t3,t0,t7), OR(t3,t3,t1), SW(t3,0,t4),
 AND(t3,t4,t7), LUI(t1,0xFF00), AND(t0,t0,t1), OR(t0,t0,t3), SW(t0,0,t5), ADDIU(t4,t4,16), SW(t4,V_PTR,s0),
 ADDIU(t2,t2,-1), BNE(t2,0,'EM_V'), NOP,
 J('EM_P'), ADDIU(t8,t8,-1),
'EM_OK', JR(ra), ADDIU(v0,0,1),
'EM_F', JR(ra), MOVE(v0,0),
# TIL(a0=x,a1=y,a2=(h<<16)|w,a3=code|colour): one rectangle
'TIL', LW(t4,V_PTR,s0), LW(t5,V_END,s0), NOP, ADDIU(t5,t5,-64), SLTU(t6,t5,t4), BNE(t6,0,'TL_X'), NOP,
 SW(a3,4,t4), ANDI(t0,a0,0xFFFF), SLL(t1,a1,16), OR(t0,t0,t1), SW(t0,8,t4), SW(a2,12,t4),
 LW(t5,V_OT0,s0), LI(t7,0xFFFFFF), LW(t0,0,t5), LUI(t1,0x0300), NOP, AND(t3,t0,t7), OR(t3,t3,t1), SW(t3,0,t4),
 AND(t3,t4,t7), LUI(t1,0xFF00), AND(t0,t0,t1), OR(t0,t0,t3), SW(t0,0,t5), ADDIU(t4,t4,16), SW(t4,V_PTR,s0),
'TL_X', JR(ra), NOP,
# MENUD: draw the menu (labels first, background last so it is drawn underneath)
'MENUD', ADDIU(sp,sp,-40), SW(ra,36,sp), SW(s1,16,sp), SW(s2,20,sp), SW(s3,24,sp),
 MOVE(s1,0),
'MD_L', SLL(t0,s1,4), ADDIU(s2,t0,MY0), LBU(t1,V_CUR,s0), LI(s3,0xC0C0C0), BNE(t1,s1,'MD_C'), NOP, LI(s3,0x00FFFF),
'MD_C', MOVE(a0,s1), ADDIU(a1,0,MX0+12), MOVE(a2,s2), JAL('EMT'), MOVE(a3,s3), BEQ(v0,0,'MD_X'), NOP,
 LBU(t1,V_CUR,s0), NOP, BNE(t1,s1,'MD_S'), NOP, ADDIU(a0,0,NLAY+2), ADDIU(a1,0,MX0+2), MOVE(a2,s2), JAL('EMT'), MOVE(a3,s3),
'MD_S', SLTIU(t0,s1,NLAY), BEQ(t0,0,'MD_R'), NOP,
 LBU(t0,V_LAY,s0), LI(a3,0x505050), SRLV(t0,t0,s1), ANDI(t0,t0,1), BEQ(t0,0,'MD_W'), NOP,
 ADDU(t1,s0,s1), LBU(t1,V_CI,t1)]+PALC(a3,t1,t2)+[
'MD_W', LUI(t0,0x6000), OR(a3,a3,t0), ADDIU(a0,0,MX0+98), ADDIU(a1,s2,1), LI(a2,(10<<16)|10), JAL('TIL'), NOP, J('MD_N'), NOP,
'MD_R', ADDIU(t0,0,NLAY+1), BNE(s1,t0,'MD_RD'), NOP, LBU(t0,V_FILL,s0), LI(a3,0x505050), BEQ(t0,0,'MD_W'), NOP, LI(a3,0xE0E0E0), J('MD_W'), NOP,
'MD_RD', LBU(a0,1,s0), NOP, ADDIU(a0,a0,NLAY+3), ADDIU(a1,0,MX0+99), MOVE(a2,s2), JAL('EMT'), MOVE(a3,s3),
'MD_N', ADDIU(s1,s1,1), SLTIU(t0,s1,NROW), BNE(t0,0,'MD_L'), NOP,
 ADDIU(a0,0,MX0-6), ADDIU(a1,0,MY0-5), LI(a2,((NROW*16+6)<<16)|122), LI(a3,0x60301810), JAL('TIL'), NOP,
'MD_X', LW(ra,36,sp), LW(s1,16,sp), LW(s2,20,sp), LW(s3,24,sp), JR(ra), ADDIU(sp,sp,40),
# FILLP: after a full polyline, optionally add a semi-transparent filled polygon (drawn under the outline)
'FILLP', LBU(t0,V_FILL,s0), NOP, BEQ(t0,0,'FP_X'), NOP,
 LW(t4,V_PTR,s0), LW(t5,V_END,s0), NOP, ADDIU(t5,t5,-64), SLTU(t6,t5,t4), BNE(t6,0,'FP_X'), NOP,
 LW(t8,V_COL,s0), LI(t7,0xFEFEFE), AND(t8,t8,t7), SRL(t8,t8,1), ADDIU(t0,0,4), BEQ(s2,t0,'FP_Q'), NOP,
 LUI(t3,0x2200), OR(t3,t8,t3), SW(t3,4,t4), LW(t0,V_S,s0), LW(t1,V_S+4,s0), LW(t2,V_S+8,s0), SW(t0,8,t4), SW(t1,12,t4), SW(t2,16,t4),
 ADDIU(t9,0,4), J('FP_L'), ADDIU(t3,t4,20),
'FP_Q', LUI(t3,0x2A00), OR(t3,t8,t3), SW(t3,4,t4), LW(t0,V_S,s0), LW(t1,V_S+4,s0), LW(t2,V_S+12,s0), LW(t6,V_S+8,s0), SW(t0,8,t4), SW(t1,12,t4), SW(t2,16,t4), SW(t6,20,t4),
 ADDIU(t9,0,5), ADDIU(t3,t4,24),
'FP_L', LW(t5,V_OT0,s0), LI(t7,0xFFFFFF), LW(t0,0,t5), SLL(t1,t9,24), NOP, AND(t2,t0,t7), OR(t2,t2,t1), SW(t2,0,t4),
 AND(t2,t4,t7), LUI(t1,0xFF00), AND(t0,t0,t1), OR(t0,t0,t2), SW(t0,0,t5), SW(t3,V_PTR,s0),
'FP_X', J('P_RET1'), NOP,
# PADF(a0=pad record): run the game's pad update, then hide buttons from the game while the menu is open
'PADF', ADDIU(sp,sp,-24), SW(ra,20,sp), SW(a0,16,sp), JAL(0x80018E9C), NOP, LW(a0,16,sp), VBASE(t9), LBU(t0,V_MENU,t9), NOP,
 BEQ(t0,0,'PF_X'), NOP, SH(0,0x32,a0), SH(0,0x3A,a0),
'PF_X', LW(ra,20,sp), NOP, JR(ra), ADDIU(sp,sp,24),

# HINS: patch the overlay test functions (only when their original prologue is there), then flush the I-cache
'HINS', LI(t0,T_SEG), LW(t1,0,t0), LI(t2,0x27BDFFB0), BNE(t1,t2,'HI_2'), NOP, LW(t1,4,t0), LI(t2,0xAFB3003C), BNE(t1,t2,'HI_2'), NOP,
 LI(t1,JHK1), SW(t1,0,t0), SW(0,4,t0), ADDIU(t3,0,1), SB(t3,V_HF,s0),
'HI_2', LI(t0,T_SPH), LW(t1,0,t0), LI(t2,0x27BDFFD0), BNE(t1,t2,'HI_F'), NOP, LW(t1,4,t0), LI(t2,0xAFB10024), BNE(t1,t2,'HI_F'), NOP,
 LI(t1,JHK2), SW(t1,0,t0), SW(0,4,t0), ADDIU(t3,0,1), SB(t3,V_HF,s0),
'HI_F', LBU(t3,V_HF,s0), NOP, BEQ(t3,0,'HI_X'), NOP, SB(0,V_HF,s0), ADDIU(t1,0,0x44), J(0xA0), NOP,
'HI_X', JR(ra), NOP,
# HIT: sword segments (base -> each active point) and recorded enemy attacks; GTE holds the camera.
# New data is copied to display buffers held for 3 frames, so nothing flickers when the game runs at half rate.
'HIT', ADDIU(sp,sp,-32), SW(ra,28,sp), SW(s1,16,sp), SW(s2,20,sp),
 LI(s1,SWB), LH(t0,0,s1), ADDIU(t1,0,0x7FFF), BEQ(t0,t1,'H_OLD'), NOP,
 LH(t2,2,s1), LH(t3,4,s1), SH(t0,V_HS,s0), SH(t2,V_HS+2,s0), SH(t3,V_HS+4,s0), SH(t1,0,s1),
 LI(t3,SWP), ADDIU(t4,s0,V_HS+8), ADDIU(t2,0,6),
'H_C1', LW(t5,0,t3), ADDIU(t3,t3,4), SW(t5,0,t4), ADDIU(t2,t2,-1), BNE(t2,0,'H_C1'), ADDIU(t4,t4,4),
 ADDIU(t0,0,3), SB(t0,V_HT,s0),
'H_OLD', LBU(t0,V_HT,s0), NOP, BEQ(t0,0,'H_EN'), ADDIU(t0,t0,-1), SB(t0,V_HT,s0),
 LBU(t0,V_LAY,s0), NOP, ANDI(t1,t0,0x20), BEQ(t1,0,'H_EN'), NOP,
 LBU(t1,V_CI+5,s0)]+PALC(t1,t1,t2)+[SW(t1,V_COL,s0),
 ADDIU(s2,s0,V_HS+8), ADDIU(s1,0,3),
'H_SL', LH(t0,6,s2), NOP, BNE(t0,0,'H_SN'), NOP,
 LH(t0,V_HS,s0), LH(t2,V_HS+2,s0), LH(t3,V_HS+4,s0), SH(t0,V_HD,s0), SH(t2,V_HD+2,s0), SH(t3,V_HD+4,s0),
 LH(t0,0,s2), LH(t2,2,s2), LH(t3,4,s2), SH(t0,V_HD+6,s0), SH(t2,V_HD+8,s0), SH(t3,V_HD+10,s0),
 JAL('SEG'), ADDIU(a1,s0,V_HD-6),
 LH(a0,0,s2), LH(a1,2,s2), LH(a2,4,s2), JAL('CUBE'), ADDIU(a3,0,8),
'H_SN', ADDIU(s1,s1,-1), BNE(s1,0,'H_SL'), ADDIU(s2,s2,8),
'H_EN', LW(t0,V_HN,s0), NOP, BEQ(t0,0,'H_E1'), NOP, SLTIU(t1,t0,17), BNE(t1,0,'H_CP'), NOP, ADDIU(t0,0,16),
'H_CP', SW(t0,V_HN2,s0), SW(0,V_HN,s0), ADDIU(t1,0,3), SB(t1,V_HT2,s0), SLL(t2,t0,2), ADDIU(t3,s0,V_HR), ADDIU(t4,s0,V_HR2),
'H_CL', LW(t5,0,t3), ADDIU(t3,t3,4), SW(t5,0,t4), ADDIU(t2,t2,-1), BNE(t2,0,'H_CL'), ADDIU(t4,t4,4),
'H_E1', LBU(t0,V_HT2,s0), NOP, BEQ(t0,0,'H_X'), ADDIU(t0,t0,-1), SB(t0,V_HT2,s0),
 LBU(t0,V_LAY,s0), NOP, ANDI(t1,t0,0x40), BEQ(t1,0,'H_X'), NOP,
 LBU(t1,V_CI+6,s0)]+PALC(t1,t1,t2)+[SW(t1,V_COL,s0),
 LW(s1,V_HN2,s0), ADDIU(s2,s0,V_HR2),
'H_EL', BEQ(s1,0,'H_X'), NOP,
 LH(t0,0,s2), NOP, BNE(t0,0,'H_EC'), NOP, JAL('SEG'), ADDIU(a1,s2,-2), J('H_EN2'), NOP,
'H_EC', LH(a0,4,s2), LH(a1,6,s2), LH(a2,8,s2), LH(a3,10,s2), JAL('CUBE'), NOP,
'H_EN2', ADDIU(s1,s1,-1), J('H_EL'), ADDIU(s2,s2,16),
'H_X', LW(ra,28,sp), LW(s1,16,sp), LW(s2,20,sp), JR(ra), ADDIU(sp,sp,32),
# CUBE(a0,a1,a2 = centre, a3 = half size): axis-aligned world box via BOX
'CUBE', NOP, SUBU(t0,a0,a3), ADDU(t1,a0,a3), SH(t0,V_HB+4,s0), SH(t1,V_HB+6,s0), SUBU(t0,a1,a3), ADDU(t1,a1,a3), SH(t0,V_HB+8,s0), SH(t1,V_HB+10,s0),
 SUBU(t0,a2,a3), ADDU(t1,a2,a3), SH(t0,V_HB+12,s0), SH(t1,V_HB+14,s0), J('BOX'), ADDIU(a0,s0,V_HB),
# HCHK(a0=collision header) -> v0=1 if sane
 'HCHK', LUI(t0,0x8020), SLTU(t1,a0,t0), BEQ(t1,0,'HC_BAD'),
 LHU(t3,4,a0), LHU(t4,6,a0), ADDIU(t3,t3,-1), SLTIU(t3,t3,512), BEQ(t3,0,'HC_BAD'), ADDIU(t4,t4,-1), SLTIU(t4,t4,512), BEQ(t4,0,'HC_BAD'),
 MOVE(t5,a0), ADDIU(t6,a0,8), ADDIU(t7,a0,0x20),
 'HC_L', LW(t3,0,t6), ADDIU(t6,t6,4), SLTU(t1,t3,t5), BNE(t1,0,'HC_BAD'), SLTU(t1,t3,t0), BEQ(t1,0,'HC_BAD'), MOVE(t5,t3), BNE(t6,t7,'HC_L'), NOP,
 JR(ra), ADDIU(v0,0,1),
 'HC_BAD', JR(ra), MOVE(v0,0),
]
GSFREE=[(0x8004a794,0x8004aa18),(0x8004accc,0x8004af5c),(0x8004b1f8,0x8004b4c8),(0x8004bd38,0x8004bfd8),(0x8004c2a0,0x8004c53c),(0x8004c7ec,0x8004cad8),(0x8004ce04,0x8004cfec)]
HOOKA,HOOKE=GSFREE.pop(); GSFREE.pop()
FRAGS=[(0x8001C4C4,(0x8001C810-0x8001C4C4)//4)]+[(a,(b-a)//4) for a,b in GSFREE]
vert1=asm(0x80059E6C,[
 'VERT', ADDIU(sp,sp,-40), SW(ra,36,sp), SW(s0,16,sp), SW(s1,20,sp), SW(s2,24,sp), SW(s3,28,sp),
 VBASE(s0), LW(t0,V_M,s0), ADDIU(t1,a0,1), BNE(t1,t0,'V_J'), NOP, MOVE(t1,0), 'V_J',
 # s1=B ptr(idx a0+1), s2=C ptr(idx t1+1), s3=A ptr
 ADDIU(s3,s0,V_NRM), ADDIU(t2,0,12), MUL(t3,a0,t2), ADDU(s1,s3,t3), ADDIU(s1,s1,12),
 MUL(t3,t1,t2), ADDU(s2,s3,t3), ADDIU(s2,s2,12),
 SW(a0,32,sp), SW(t1,12,sp),
 MOVE(a0,s1), MOVE(a1,s2), JAL('CROSS'), ADDIU(a2,s0,V_X1),
 MOVE(a0,s2), MOVE(a1,s3), JAL('CROSS'), ADDIU(a2,s0,V_X2),
 MOVE(a0,s3), MOVE(a1,s1), JAL('CROSS'), ADDIU(a2,s0,V_X3),
 # det = (A . X1) >> 12
 LW(t0,0,s3), LW(t1,V_X1,s0), NOP, MUL(t2,t0,t1), LW(t0,4,s3), LW(t1,V_X1+4,s0), NOP, MUL(t3,t0,t1), ADDU(t2,t2,t3),
 LW(t0,8,s3), LW(t1,V_X1+8,s0), NOP, MUL(t3,t0,t1), ADDU(t2,t2,t3), SRA(t9,t2,12),
 ADDIU(t0,t9,8), SLTIU(t0,t0,17), BNE(t0,0,'V1_BAD'), NOP,
 J('V_2'), NOP,
 'V1_BAD', J('V_BAD'), NOP,
])
vert2=asm(0x8005897C,[
 'V_2',
 # dA,dB,dC
 LW(t5,V_DW,s0), LW(t0,32,sp), LW(t1,12,sp), SLL(t0,t0,2), ADDU(t0,t0,s0), LW(t6,V_DW+4,t0), SLL(t1,t1,2), ADDU(t1,t1,s0), LW(t7,V_DW+4,t1),
 MOVE(t8,0),
 'V_K', SLL(t0,t8,2), ADDU(t0,t0,s0), LW(t1,V_X1,t0), NOP, MUL(t2,t5,t1), LW(t1,V_X2,t0), NOP, MUL(t3,t6,t1), ADDU(t2,t2,t3),
 LW(t1,V_X3,t0), NOP, MUL(t3,t7,t1), ADDU(t2,t2,t3), SUBU(t2,0,t2), DIV(t3,t2,t9), SW(t3,V_V,t0),
 ADDIU(t8,t8,1), SLTIU(t0,t8,3), BNE(t0,0,'V_K'), NOP,
 J('V_RET'), ADDIU(v0,0,1),
 'V_BAD', MOVE(v0,0),
 'V_RET', LW(ra,36,sp), LW(s0,16,sp), LW(s1,20,sp), LW(s2,24,sp), LW(s3,28,sp), JR(ra), ADDIU(sp,sp,40),
])
# ---------------- CROSS (region C): out = (u x v) >> 12, words ----------------
Cc=0x80059E6C
cross=asm(0x8005A468,[
 'CROSS',
 LW(t0,4,a0), LW(t1,8,a1), LW(t2,8,a0), LW(t3,4,a1), MUL(t4,t0,t1), MUL(t5,t2,t3), SUBU(t4,t4,t5), SRA(t4,t4,12), SW(t4,0,a2),
 LW(t0,8,a0), LW(t1,0,a1), LW(t2,0,a0), LW(t3,8,a1), MUL(t4,t0,t1), MUL(t5,t2,t3), SUBU(t4,t4,t5), SRA(t4,t4,12), SW(t4,4,a2),
 LW(t0,0,a0), LW(t1,4,a1), LW(t2,4,a0), LW(t3,0,a1), MUL(t4,t0,t1), MUL(t5,t2,t3), SUBU(t4,t4,t5), SRA(t4,t4,12), JR(ra), SW(t4,8,a2),
])
# ---------------- PROJ (region D): S[a0] from V ----------------
blocks=[(main,0x80016EB0),(polya,0x80059234),(polyb,0x80016224),(polyc,0x8002F248),(polyd,0x800599B8),(gp,0x8001C4C4),(gsv,0x80037F3C),(gcam,0x80052F04),(grs,0x8004637C),(csig,0x80052FCC),(mark,0x8001F9F8),(mark2,0x8005A600),(seg,0x80035270),(seg2,0x80058BF4),(vert1,0x80059F88),(hooks,HOOKE),(vert2,0x80058A4C),(cross,0x8005A50C)]

# ---- split objcode across free fragments (with trampolines for far branches) ----
def isbranch(x):
    if isinstance(x,tuple): return True
    if isinstance(x,int): return (x>>26) in (1,2,3,4,5,6,7) or ((x>>26)==0 and (x&63) in (8,9))
    return False
ext=[]
for blk,end in blocks:
    base,prog=blk; n=len([x for x in prog if not isinstance(x,str)]); tail=base+4*n
    if (end-tail)//4>=6: ext.append((tail,(end-tail)//4))
frags=FRAGS+ext
def condlab(x):
    if isinstance(x,tuple) and x[0] in ('br','br1'): return x[-1]
    return None
def split(prog,reserve):
    items=prog[:]; out=[]; fi=0; k=0
    while items:
        if fi>=len(frags): raise Exception('out of space')
        base,size=frags[fi]; size-=reserve.get(fi,0)
        blk=[]; used=0
        while items:
            x=items[0]
            if isinstance(x,str): blk.append(items.pop(0)); continue
            need=2 if isbranch(x) else 1
            if used+need+2>size and len([y for y in items if not isinstance(y,str)])>need: break
            for _ in range(need):
                y=items.pop(0)
                while isinstance(y,str): blk.append(y); y=items.pop(0)
                blk.append(y); used+=1
        if items:
            lab='SPL%d'%k; k+=1; blk+=[J(lab),NOP]; items.insert(0,lab)
        out.append([fi,blk]); fi+=1
    return out
prog=fixhaz(list(flat(objcode))); reserve={}; tcount=[0]
while True:
    parts=split(prog,reserve)
    labs={}
    for fi,blk in parts:
        for x in blk:
            if isinstance(x,str): labs[x]=fi
    need={}
    for fi,blk in parts:
        for x in blk:
            l=condlab(x)
            if l and labs.get(l,fi)!=fi: need[fi]=need.get(fi,0)+1
    if all(reserve.get(f,0)>=2*n for f,n in need.items()): break
    for f,n in need.items(): reserve[f]=max(reserve.get(f,0),2*n)
out=[]
for fi,blk in parts:
    labs_here={x for x in blk if isinstance(x,str)}
    tr=[]; nb=[]
    for x in blk:
        l=condlab(x)
        if l and l not in labs_here:
            tl='TR%d'%tcount[0]; tcount[0]+=1; tr+=[tl,J(l),NOP]; x=x[:-1]+(tl,)
        nb.append(x)
    base,size=frags[fi]
    out.append((asm(base,nb+tr),base+4*size))
blocks=[(b,e) for b,e in blocks]+out
print('obj code used',len(out),'fragments')
# ---- load-delay hazard check ----
def reads(w):
    op=w>>26; rs=(w>>21)&31; rt=(w>>16)&31; fn=w&63
    if w==0: return set()
    if op==0:
        if fn in (0,2,3): return {rt}
        if fn in (8,9): return {rs}
        if fn in (0x10,0x12): return set()
        return {rs,rt}
    if op in (4,5): return {rs,rt}
    if op in (1,6,7): return {rs}
    if op in (2,3,15): return set()
    if op==0x12: return {rt} if rs in (4,6) else set()
    if op>=0x28: return {rs,rt}
    return {rs}
def isload(w):
    op=w>>26
    if 0x20<=op<=0x26: return (w>>16)&31
    if op==0x12 and ((w>>21)&31) in (0,2): return (w>>16)&31
    return None
def isbr(w):
    op=w>>26; return op in (1,2,3,4,5,6,7) or (op==0 and (w&63) in (8,9))
def target(w,pc):
    op=w>>26
    if op in (2,3): return (pc&0xF0000000)|((w&0x3FFFFFF)<<2)
    if op in (1,4,5,6,7): return pc+4+(((w&0xFFFF)^0x8000)-0x8000)*4
    return None
words={}
mods=[]
for blk,end in blocks:
    base,ws=link(blk); n=len(ws); print(hex(base),'words',n,'max',(end-base)//4)
    assert base+4*n<=end
    for i,w in enumerate(ws): words[base+4*i]=w
    mods.append((base,b''.join(struct.pack('<I',w) for w in ws)))
bad=0
for pc,w in words.items():
    r=isload(w)
    if not r: continue
    nxt=[pc+4]
    if pc-4 in words and isbr(words[pc-4]):
        t=target(words[pc-4],pc-4)
        if t is not None: nxt.append(t)
    for q in nxt:
        if q in words and r in reads(words[q]): print('HAZARD load at',hex(pc),'used at',hex(q)); bad+=1
import os
if not os.environ.get("NOCHK"): assert not bad
mods.append((HOOK,struct.pack('<I',0x0C000000|((LABELS['MAIN']>>2)&0x3FFFFFF))))
mods.append((0x800189F0,struct.pack('<I',0x0C000000|((LABELS['PADF']>>2)&0x3FFFFFF))))
mods.append((DATA,DATAB)); mods.append((LBL,LBLB))
SRC=sys.argv[1]; OUT=sys.argv[2]
apply(SRC,OUT,mods)
print('ok')

import struct
def j(t): return 0x08000000|((t>>2)&0x3FFFFFF)
def br(op,rs,rt,pc,t): return (op<<26)|(rs<<21)|(rt<<16)|(((t-pc-4)>>2)&0xFFFF)
def I(op,rs,rt,imm): return (op<<26)|(rs<<21)|(rt<<16)|(imm&0xFFFF)
T1,T2,T3,T4=9,10,11,12
def patch_v1(TR=0x8001C7C0):
    code=[I(9,T2,T3,-8), I(11,T3,T3,2), br(4,T3,0,TR+8,0x8001C5C0), I(37,T1,T4,-26104), j(0x8001C58C), 0]
    return [(0x8001C580, struct.pack('<II', j(TR), 0)), (TR, b''.join(struct.pack('<I',w) for w in code))]
def W(*ws): return b''.join(struct.pack('<I',w) for w in ws)
S0=16; A3=7
def patch_v2(TR=0x8001C7C0):
    TR2=TR+24
    tr=[I(9,T2,T3,-8), I(11,T3,T3,2), br(4,T3,0,TR+8,0x8001C5C0), I(37,T1,T4,-26104), j(0x8001C58C), 0]
    tr2=[br(5,T3,0,TR2,0x8001C5C8), 0, j(0x8001C5C8), I(40,S0,0,14)]
    return [(0x8001C580, W(j(TR),0)), (0x8001C5B4, W(I(9,0,A3,1), j(TR2), I(9,T2,T3,-9))), (TR, W(*tr,*tr2))]
A1,A2=5,6
def patch_v3(TR=0x8001C7C0):
    TR2=TR+24; FADE=TR2+16
    tr=[I(9,T2,T3,-8), I(11,T3,T3,2), br(4,T3,0,TR+8,0x8001C5C0), I(37,T1,T4,-26104), j(0x8001C58C), 0]
    tr2=[br(5,T3,0,TR2,FADE), 0, j(0x8001C5C8), I(40,S0,0,14), I(9,0,A1,7), j(0x8001C5C8), I(9,0,A2,13)]
    return [(0x8001C580, W(j(TR),0)), (0x8001C5B4, W(I(9,0,A3,1), j(TR2), I(9,T2,T3,-9))), (TR, W(*tr,*tr2))]
def mk(lo,hi):
    def f(TR=0x8001C7C0):
        TR2=TR+24; FADE=TR2+16
        tr=[I(9,T2,T3,-8), I(11,T3,T3,2), br(4,T3,0,TR+8,0x8001C5C0), I(37,T1,T4,-26104), j(0x8001C58C), 0]
        tr2=[br(5,T3,0,TR2,FADE), 0, j(0x8001C5C8), I(40,S0,0,14), I(9,0,A1,lo), j(0x8001C5C8), I(9,0,A2,hi)]
        return [(0x8001C580, W(j(TR),0)), (0x8001C5B4, W(I(9,0,A3,1), j(TR2), I(9,T2,T3,-9))), (TR, W(*tr,*tr2))]
    return f
for lo,hi in ((7,8),(8,9),(9,13),(8,13),(2,3),(2,7)): globals()[f'p_{lo}_{hi}']=mk(lo,hi)
V0,V1,T6,T9,A0=2,3,14,25,4
def R(rs,rt,rd,fn): return (rs<<21)|(rt<<16)|(rd<<11)|fn
def mk4(nact=0xB4, TR=0x8002D768):
    def f():
        TR2=TR+24; FADE=TR2+16
        tr=[I(9,T2,T3,-8), I(11,T3,T3,2), br(4,T3,0,TR+8,0x8001C5C0), I(37,T1,T4,-26104), j(0x8001C58C), 0]
        tr2=[br(5,T3,0,TR2,FADE), 0, j(0x8001C5C8), I(40,S0,0,14)]
        L=FADE+16
        fade=[I(9,A0,V0,0x2E2), I(15,0,V1,0x8012), I(9,V1,V1,0x6948), I(9,0,T9,0x210+nact),
              I(36,V0,T6,0), I(9,T9,T9,-1), I(40,V1,T6,0), I(9,V0,V0,1), br(5,T9,0,L+16,L), I(9,V1,V1,1),
              I(9,0,A1,9), j(0x8001C5C8), I(9,0,A2,13)]
        return [(0x8001C580, W(j(TR),0)), (0x8001C5B4, W(I(9,0,A3,1), j(TR2), I(9,T2,T3,-9))), (TR, W(*tr,*tr2,*fade))]
    return f
p4_b4=mk4(0xB4); p4_98=mk4(0x98); p4_full=mk4(0x2B2)
T0=8; A0_=4
def patch_dbg(NEW=0x8001C7C0):
    TAIL=NEW+0x34
    new=[I(36,S0,T0,11), I(15,0,T1,0x800C), br(4,T0,0,NEW+8,TAIL), I(36,T1,T2,-26093), 0,
         br(5,T2,0,NEW+0x14,TAIL), I(37,T1,T3,-26128), I(9,0,T4,9), br(5,T3,T4,NEW+0x20,TAIL), 0,
         I(40,S0,0,11), j(0x80011818), I(9,0,A0_,7), j(0x8001C570), 0]
    stub=[I(40,S0,0,0), I(9,0,T0,1), j(0x8002C64C), I(40,S0,T0,11)]
    return [(0x8002C450, struct.pack('<I',0x0C000000|((NEW>>2)&0x3FFFFFF))), (0x80028A10, W(*stub)), (NEW, W(*new))]

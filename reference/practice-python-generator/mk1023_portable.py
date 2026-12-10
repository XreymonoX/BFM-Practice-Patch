import sys,struct,pickle; sys.path.insert(0,__import__('os').path.dirname(__import__('os').path.abspath(__file__)))
from asm1 import I,j,br,W
from build import apply
R=lambda rs,rt,rd,fn:(rs<<21)|(rt<<16)|(rd<<11)|fn
zero,t0,t1,t2,t3,t4,t5,t6,t7,t9,v0,v1,a0,a1,a2,s0,ra=0,8,9,10,11,12,13,14,15,25,2,3,4,5,6,16,31
def jal(t): return 0x0C000000|((t>>2)&0x3FFFFFF)
OUT=sys.argv[1]; BASE=sys.argv[2]; HERE=__import__('os').path.dirname(__import__('os').path.abspath(__file__))
import json; mods={int(k,16):int(v,16) for k,v in json.load(open(HERE+'/reloc_mods.json')).items()}
NEW=0x8001C7C0; LOOP=0x8001C5C8; EXIT=0x8001C5C0
A=0x8002D768; FADE=A; CAMCOPY=A+0x2C; COPY=A+0x34; L=COPY+4
SNAP=0x80028A20; TR2a=0x8001C7FC; TR2b=0x80019704; INIT=0x8002D7C4
code={}
def put(a,ws):
    for i,w in enumerate(ws): code[a+4*i]=w
# main path
put(0x8001C580,[I(37,t1,t4,-26104), I(9,t2,t3,-8), I(11,t3,t3,2), br(4,t3,0,0x8001C58C,EXIT)])
mods[0x8001C598]=I(9,t5,t5,-0x7800)
put(0x8001C5B8,[j(TR2a)])
X=0x800389D0
put(TR2a,[I(15,0,t5,0x800A), I(36,t5,t5,0x4F50), j(X), 0, 0])
# sub 9: HUD fully shown -> full restore; otherwise (boss intro / event) keep the zone's own start
RET=FADE+0x14; CAMCOPY=FADE+0x1C; COPY=CAMCOPY+8; L=COPY+4
# sub 8 (fade-in): freeze camera+actor head at the saved spot, but only once the HUD starts to appear
put(FADE,[I(9,0,t6,45), br(4,t5,t6,FADE+4,RET), 0, j(CAMCOPY), I(9,a0,v0,0x2E2), R(ra,0,0,8), 0,
          I(15,0,v1,0x8012), I(9,v1,v1,0x6948),
          I(9,0,t9,0x2C4), I(36,v0,t6,0), I(9,t9,t9,-1), I(40,v1,t6,0), I(9,v0,v0,1), br(5,t9,0,L+16,L), I(9,v1,v1,1),
          R(ra,0,0,8), 0] + [0]*5)
t7,t8=15,24
CANCEL=X+0x38; DOREST=X+0x40; F8=X+0x50; SYNC=X+0x58; RETA=FADE+0x14
put(X,[br(5,t3,0,X,F8), I(15,0,t7,0x8020),
       I(9,0,t6,45), br(5,t5,t6,X+0xC,DOREST), I(15,0,t8,0x800A), I(36,t8,t8,0x4F1A), I(36,t7,t9,-0x4600),
       br(5,t8,0,X+0x1C,CANCEL), I(9,t9,t9,1), I(11,t9,t8,90), br(4,t8,0,X+0x28,CANCEL), 0,
       R(ra,0,0,8), I(40,t7,t9,-0x4600),
       R(ra,0,0,8), I(40,s0,0,14),
       I(40,s0,0,14), I(9,0,t6,1), j(LOOP), I(40,t7,t6,-0x45FF),
       j(FADE), I(40,t7,0,-0x4600)])
assert len([a for a in code if X<=a<SYNC])==22
put(SYNC,[I(15,0,t7,0x8020), I(9,0,t6,1), R(ra,0,0,8), I(40,t7,t6,-0x45FF)])
assert SYNC+12*4<=0x80038A58
WR=0x8002C870
put(WR,[I(9,29,29,-24), I(43,29,ra,16), jal(INIT), 0,
        I(15,0,t0,0x800C), I(37,t0,t0,-26128), I(15,0,t7,0x8020), I(36,t7,t1,-0x45FF), I(9,0,t2,8),
        br(4,t0,t2,WR+0x24,WR+0x34), 0, br(4,t1,0,WR+0x2C,WR+0x3C), 0,
        jal(SYNC), I(40,t7,0,-0x45FF),
        I(35,29,ra,16), I(9,29,29,24), R(ra,0,0,8), 0])
assert WR+19*4<=0x8002C870+19*4
# quick load: sync after restoring the game's backup
put(0x80019460,[jal(SYNC), I(15,0,a0,0x8006), jal(0x80019064), I(9,a0,a0,11268)])
put(INIT,[I(35,s0,t0,0x7C), I(15,0,t1,0x5052), I(13,t1,t1,0x4143), br(4,t0,t1,INIT+12,NEW), 0,
          I(43,s0,0,0), I(43,s0,0,4), I(43,s0,0,8), I(43,s0,0,12), j(NEW), I(43,s0,t1,0x7C)])
NWR=0x80016C28
def asm(base,prog):
    lab={}; pc=base
    for x in prog:
        if isinstance(x,str): lab[x]=pc
        else: pc+=4
    out=[]; pc=base
    for x in prog:
        if isinstance(x,str): continue
        if isinstance(x,tuple): # branch (op,rs,rt,label)
            op,rs_,rt_,lb=x; out.append(br(op,rs_,rt_,pc,lab[lb]))
        else: out.append(x)
        pc+=4
    return out
SF=-0x45FF
BF=-0x45FE; KBL=20
nwr=asm(NWR,[I(9,29,29,-24), I(43,29,ra,16), jal(INIT), 0,
   I(15,0,t7,0x8020), I(36,t7,t1,-0x4FF2), I(15,0,t0,0x800C), I(37,t0,t0,-26128),
   I(15,0,t2,0x800A), I(36,t2,t2,0x4F50), I(36,t7,t5,BF), I(15,0,t6,0x1F80),
   (4,t1,0,'NC'), I(9,t0,t0,-8), I(11,t0,t3,2), (4,t3,0,'NC'), I(9,0,t3,45),
   (5,t2,t3,'NC'), 0, (4,t0,0,'ST'), I(9,0,t5,1), (4,0,0,'ST'), I(9,0,t5,KBL),
   'NC', (4,t5,0,'SYN'), 0, I(9,t5,t5,-1),
   'ST', I(40,t7,t5,BF), I(15,0,t4,0x0300), R(0,t5,t3,0x2B), R(t4,t3,t4,0x25), I(43,t6,t4,0x1814),
   'SYN',
   I(15,0,t7,0x8020), I(36,t7,t1,SF), I(15,0,t0,0x800C), I(37,t0,t0,-26128),
   I(9,0,t2,8), (5,t0,t2,'A'), I(9,0,t3,1), (4,0,0,'RET'), I(40,t7,t3,SF),
   'A', (4,t1,0,'RET'), I(9,0,t2,9), (5,t0,t2,'RET'), I(15,0,t0,0x800A),
   I(36,t0,t0,0x4F50), I(9,0,t2,-1), (4,t0,t2,'RET'), I(15,0,t2,0x8008),
   I(36,t2,a0,-0x7140), I(15,0,t3,0x8007), I(12,a0,a0,0x7F), I(9,a0,t4,-1), I(11,t4,t4,6),
   (4,t4,0,'CLR'), I(35,t3,t3,0x2C7C), 0, I(35,t3,t3,0), I(9,a0,t4,0x2F),
   (4,t3,t4,'CLR'), I(9,0,t2,1), (5,t1,t2,'LD'), I(43,29,a0,20),
   I(9,0,t2,2), jal(0x8014AA28), I(40,t7,t2,SF), I(35,29,a0,20),
   'LD', jal(0x800D0488), 0, (4,v0,0,'RET'), I(15,0,t7,0x8020),
   'CLR', I(40,t7,0,SF),
   'RET', I(35,29,ra,16), I(9,29,29,24), R(ra,0,0,8), 0])
print('NWR words',len(nwr)); assert len(nwr)<=84
put(NWR,nwr)
# SPD: show vertical speed as 0 while Musashi is on the ground (actor+0x122 bit0)
SPDS=0x80016D60
assert SPDS>=NWR+4*len(nwr)
GO=SPDS+36
put(SPDS,[I(14,t0,t3,0x36), br(5,t3,0,SPDS+4,GO), I(15,0,t3,0x8012), I(36,t3,t3,0x6C7A), 0,
          I(12,t3,t3,1), br(4,t3,0,SPDS+24,GO), 0, R(0,0,a0,0x25), j(0x8002C7D0), 0])
put(0x8002C72C,[jal(SPDS)])
# L3: ignore while the game's START pause menu is open (0x800B9A15 != 0)
ST2=0x80016D8C
put(ST2,[I(15,0,t0,0x800C), I(36,t0,t0,-26091), 0, br(4,t0,0,ST2+12,ST2+24), 0,
         I(12,t3,t3,0xFDFF), I(37,t9,t0,-20472), j(0x800289A4), 0])
mods[0x8002899C]=j(ST2)

# v1.0.6: if a room event starts right after a full restore (HUD hides again), redo the load as a restart
WATCH=-0x45FC; WN=60; DR2=0x80038A38
put(0x80038A10,[j(DR2), I(40,s0,0,14)])
put(DR2,[I(9,0,t6,1), I(40,t7,t6,-0x45FF), I(9,0,t6,WN), j(LOOP), I(40,t7,t6,WATCH)])
assert DR2+5*4<=0x80038A58
WCH=0x80016DB0
assert WCH>=ST2+9*4
t1_,t2_,t3_,t4_,t5_=9,10,11,12,13
a3,sp=7,29
wch=asm(WCH,[I(15,0,t7,0x8020), I(36,t7,t1,WATCH), 0, (4,t1,0,'GO'), I(9,t1,t1,-1),
   I(40,t7,t1,WATCH), I(15,0,t0,0x800C), I(37,t0,t0,-26128), I(9,0,t2,9), (5,t0,t2,'GO'),
   I(15,0,t0,0x800A), I(36,t0,t2,0x4F50), I(9,0,t3,45), (5,t2,t3,'GO'), I(36,t0,t2,0x4F1A),
   I(15,0,t3,0x800C), (5,t2,0,'GO'), I(36,t3,t3,-26091), 0, (5,t3,0,'GO'), 0,
   I(40,t7,0,WATCH), I(9,sp,sp,-24), I(43,sp,ra,16),
   I(36,t7,a0,-0x4FFD), I(15,0,t0,0x8020), I(9,t0,t0,-0x7000), R(0,a0,a0,(11<<6)|0), R(a0,t0,a0,0x21),
   I(9,0,a1,0), I(9,0,a2,7), jal(LOOP), I(9,0,a3,1),
   I(15,0,t0,0x8008), I(37,t0,t4,-29104), I(15,0,t5,0x800C), I(37,t5,t5,-26104), I(36,t0,t1,-29102),
   I(9,t0,t0,-29104), (5,t4,t5,'RL'), I(15,0,t2,0x800B), I(40,t2,t1,-6466), I(43,t2,t0,-6480),
   'RL', jal(0x80011B7C), I(9,0,a0,0), I(35,sp,ra,16), I(9,sp,sp,24),
   'GO', j(NWR), 0])
print('WCH words',len(wch)); assert WCH+4*len(wch)<=0x80016EB0
put(WCH,wch)
put(0x8002C450,[jal(WCH)])

exec(open(HERE+'/exp_add.py').read())
exec(open(HERE+'/sws_add.py').read())
_EXTRA=[x for x in __import__('os').environ.get('BFM_EXTRA','').split(',') if x]
if 'inp_add' in _EXTRA: ORDER_OVR=[0,1,2,3,11,12,13,4,5,6,7,8,9,10]   # v1.0.15+: INPUT row after SWS RNG
exec(open(HERE+'/reorder_add.py').read())
exec(open(HERE+'/fix_add.py').read())
exec(open(HERE+'/room_add.py').read())
exec(open(HERE+'/blk_add.py').read())
# extras chosen by rebuild.py: qfix_add (v1.0.14 PosLoadFix), inp_add + stk_add (v1.0.17 INPUT display), l3l1_add (menu on L1+L3)
for _x in _EXTRA:
    exec(open(HERE+'/'+_x+'.py').read())
# load: only point the reload at the entrance record when it belongs to this zone (same as Restart)
STUB=0x8002884C; t3_=11
put(0x8001C500,[I(15,0,t0,0x8008), I(37,t0,t4,-29104), I(15,0,t5,0x800C), I(37,t5,t5,-26104), I(36,t0,t1,-29102), j(STUB)])
put(0x80028844,[br(4,0,0,0x80028844,0x80028864), 0])
put(STUB,[I(9,t0,t0,-29104), br(5,t4,t5,STUB+4,0x8001C51C), I(15,0,t2,0x800B), I(40,t2,t1,-6466), j(0x8001C51C), I(43,t2,t0,-6480)])
assert not (set(code)&set(mods)), set(code)&set(mods)
mods.update(code)
for a_,w_ in over.items(): mods[a_]=w_
apply(BASE,OUT+'.bin',[(a,struct.pack('<I',w)) for a,w in sorted(mods.items())])
print(len(mods),'words')

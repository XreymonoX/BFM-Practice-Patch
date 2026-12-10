# v1.0.15: INPUT option (menu row 13, HUD bit 0x40): controller input display, top-right, 4 text lines (slots 8..11,
# free while the menu is closed). Uses the game's HUD font: a label is shown only while held (v1.0.16; v1.0.15 showed '.').
# Needs ORDER_OVR (14 menu rows) set before reorder_add.py, and 18 text slots (pointer array moved to s0+0x400).
v1_=3
INPC=0x8004A900; INPE=0x8004AA18; MTXC=0x8004AEAC
IX=208; IY=12
PADH=0x80078DC2
B={'L2':0,'R2':1,'L1':2,'R1':3,'T':4,'O':5,'X':6,'S':7,'SL':8,'L3':9,'R3':10,'ST':11,'U':12,'R':13,'D':14,'L':15}
def line(spec):
    ch=[];bt=[]
    for tok,lab in spec:
        for c in tok: ch.append(ord(c)); bt.append(B[lab] if lab else 0xFF)
    assert len(ch)==14,(spec,len(ch)); return bytes(ch)+bytes(bt)
LINES=[
 [('L2','L2'),(' ',None),('L1','L1'),('    ',None),('R1','R1'),(' ',None),('R2','R2')],
 [(' ',None),('U','U'),('  ',None),('SL','SL'),(' ',None),('ST','ST'),('   ',None),('T','T'),(' ',None)],
 [('L','L'),(' ',None),('R','R'),(' ',None),('L3','L3'),(' ',None),('R3','R3'),('  ',None),('S','S'),(' ',None),('O','O')],
 [(' ',None),('D','D'),('          ',None),('X','X'),(' ',None)],
]
tab=b''.join(line(l) for l in LINES); assert len(tab)==112
def _inph(ITAB): return asm2(INPC,[
  # HUD: slots 8..11 while the menu is closed and HUD bit 0x40 is on
  'INPH', I(9,s1,t0,-8), I(11,t0,t1,4), (4,t1,0,'IRM'), I(36,s0,t2,2), I(15,0,t3,HI(PADH)), I(12,t2,t2,0x40), (4,t2,0,'IRM'), 0,
  I(37,t3,t3,PADH&0xFFFF),
  SLL(t4,t0,5), SLL(t5,t0,2), R(t4,t5,t4,0x23), I(15,0,t5,HI(ITAB)), I(9,t5,t5,ITAB&0xFFFF), ADDU(t4,t4,t5),
  OR(t6,s3,0), I(9,0,t7,14),
  'IL', I(36,t4,24,0), I(36,t4,25,14), I(9,0,v1_,0xFF), (4,25,v1_,'IST'), R(25,t3,v1_,6),
  I(12,v1_,v1_,1), (5,v1_,0,'IST'), 0, I(9,0,24,0x20),
  'IST', I(40,t6,24,0), I(9,t4,t4,1), I(9,t7,t7,-1), (5,t7,0,'IL'), I(9,t6,t6,1),
  I(40,t6,0,0),
  SLL(t1,t0,3), SLL(t2,t0,1), ADDU(t1,t1,t2), I(9,t1,t1,IY), I(15,0,s4,IX), OR(s4,s4,t1),
  ('j',0x8002C5D8), 0,
  'IRM', ('j',LS['RM2']), 0])
_ic,_=_inph(INPC); ITAB=INPC+4*len(_ic)
ic,LI_=_inph(ITAB)
ic=ic+[struct.unpack_from('<I',tab,k)[0] for k in range(0,len(tab),4)]
print('INPUT words',len(ic)); assert INPC+4*len(ic)<=INPE
put(INPC,ic)
mc,LM=asm2(MTXC,[
  # menu text, row 13 (a0 = 14): "INPUT ON/OFF"
  'MTX3', I(9,0,t0,14), (5,a0,t0,'MQ3'), I(15,0,t1,0x2020), I(13,t1,t1,0x2020), I(43,a1,t1,0),
  I(36,s0,t2,1), I(9,0,t3,13), (5,t2,t3,'MY1'), I(9,0,t3,0x2D), I(40,a1,t3,0),
  'MY1', I(15,0,t2,0x5550), I(13,t2,t2,0x4E49), I(43,a1,t2,4), I(15,0,t2,0x2020), I(13,t2,t2,0x2054), I(43,a1,t2,8),
  I(36,s0,t2,2), I(15,0,t0,0x8002), I(12,t2,t2,0x40),
  (4,t2,0,'MY2'), I(35,t0,t1,-14424), I(35,t0,t1,-14420),
  'MY2', 0, I(46,a1,t1,10), I(42,a1,t1,13), JR(ra), I(40,a1,0,14),
  'MQ3', ('j',0x8001C648), 0,
  # menu action, row 13: toggle HUD bit 0x40
  'DISP3', I(9,0,t0,13), (5,a0,t0,'DQ3'), I(36,s0,t1,2), 0, I(14,t1,t1,0x40), JR(ra), I(40,s0,t1,2),
  'DQ3', ('j',0x8001C448), 0])
print('MENU3 words',len(mc)); assert MTXC+4*len(mc)<=FXE
put(MTXC,mc)
SWB1=LS['SWSH']+4; SWB2=LS['SWSH']+0x14
assert code[SWB1]==br(5,s1,t0,SWB1,LS['RM2']) and code[SWB2]==br(4,t2,0,SWB2,LS['RM2'])
over.update({SWB1:br(5,s1,t0,SWB1,LI_['INPH']), SWB2:br(4,t2,0,SWB2,LI_['INPH']), LS['MQ']:j(LM['MTX3']), LS['DQ']:j(LM['DISP3']),
   0x8002C60C:I(43,t1,v0,0x400), 0x8002C638:I(43,t1,0,0x400), 0x8002C678:I(35,t0,v0,0x400), 0x8002C640:I(11,s1,t0,18)})

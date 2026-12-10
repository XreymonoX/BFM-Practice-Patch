# v1.0.10: menu display order POS SPD GND RNG EXP SWS SAVE1 LOAD1 SAVE2 LOAD2 SLOT DEBUG TITLE
# the cursor byte keeps the logical row (so every handler is unchanged); only navigation and y position are remapped
ORDER=globals().get('ORDER_OVR',[0,1,2,3,11,12,4,5,6,7,8,9,10]); NR=len(ORDER)
DPOS=[ORDER.index(i) for i in range(NR)]
RC=0x8004ACCC; RCE=0x8004AF5C
DP_T=RC+0x80; OR_T=DP_T+16
rc,LR=asm2(RC,[
  # NAV(t0 = pad edges) -> t4 = new logical cursor
  'NAV', I(36,s0,t4,1), I(15,0,t7,HI(DP_T)), I(9,t7,t7,DP_T&0xFFFF), ADDU(t1,t7,t4), I(36,t1,t4,0),
  I(12,t0,t1,0x1000), (4,t1,0,'N1'), I(12,t0,t3,0x4000), I(9,t4,t4,-1),
  'N1', (4,t3,0,'N2'), 0, I(9,t4,t4,1),
  'N2', (1,t4,1,'N3'), I(11,t4,t1,NR), I(9,0,t4,NR-1), I(9,0,t1,1),
  'N3', (5,t1,0,'N4'), 0, OR(t4,0,0),
  'N4', I(15,0,t7,HI(OR_T)), I(9,t7,t7,OR_T&0xFFFF), ADDU(t1,t7,t4), I(36,t1,t4,0), JR(ra), 0,
  # YP: t2 = display row of slot s1, t3 = t2*8
  'YP', I(15,0,t7,HI(DP_T)), I(9,t7,t7,DP_T&0xFFFF), ADDU(t7,t7,s1), I(36,t7,t2,-4), 0, JR(ra), SLL(t3,t2,3)])
print('REORDER words',len(rc)); assert RC+4*len(rc)<=DP_T
put(RC,rc)
tb=bytes(DPOS+[0]*(16-NR)+ORDER+[0]*(16-NR))
put(DP_T,[struct.unpack_from('<I',tb,i)[0] for i in range(0,len(tb),4)])
assert OR_T+16<=RCE
over.update({0x8002C468:jal(LR['NAV']), 0x8002C46C:I(12,t0,t2,0xA040), 0x8002C470:j(0x8002C4A4), 0x8002C474:0,
             0x8002C5BC:jal(LR['YP']), 0x8002C5C0:0})

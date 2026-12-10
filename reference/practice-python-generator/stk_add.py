# v1.0.17: left analog stick in the INPUT display (slots 12..14, lines 4..6 under the buttons).
# Shown only while the stick is outside a small dead zone: a 3x3 grid with 'O' at the stick direction
# (cols 0..2) and the stick values "X" (line 4) / "Y" (line 6), centred on 0, up/right positive.
# Game pad block: LX at 0x80078DC6, LY at 0x80078DC7 (0x80..; the game puts the DualShock in analog mode itself).
STK=0x800301C8; STKE=0x80030470   # unreferenced game function (static scan of EXE+overlays, runtime trap test)
LXA=0x80078DC6; DZ=20; TH=48
t8,t9=24,25
SUBU=lambda d,a_,b_:R(a_,b_,d,0x23)
sk,LK=asm2(STK,[
  'STK', I(9,s1,t0,-12), I(11,t0,t1,3), (4,t1,0,'RM'), I(36,s0,t2,2), I(15,0,t3,HI(LXA)), I(12,t2,t2,0x40), (4,t2,0,'RM'), 0,
  I(36,t3,t4,LXA&0xFFFF), I(36,t3,t5,(LXA+1)&0xFFFF), I(9,0,t6,128), I(9,t4,t4,-128), SUBU(t5,t6,t5),
  I(9,t4,t6,DZ-1), I(11,t6,t6,2*DZ-1), I(9,t5,t7,DZ-1), I(11,t7,t7,2*DZ-1), R(t6,t7,t6,0x24), (5,t6,0,'EMPTY'), 0,
  I(9,0,t1,0x20), I(40,s3,t1,0), I(40,s3,t1,1), I(40,s3,t1,2),
  # row of the marker: 0 up, 1 centre, 2 down
  I(9,0,t6,1), I(10,t5,t7,TH+1), (5,t7,0,'R1'), 0, I(9,0,t6,0),
  'R1', I(10,t5,t7,-TH), (4,t7,0,'R2'), 0, I(9,0,t6,2),
  'R2', (5,t6,t0,'NOM'), 0,
  I(9,0,t7,1), I(10,t4,t8,TH+1), (5,t8,0,'C1'), 0, I(9,0,t7,2),
  'C1', I(10,t4,t8,-TH), (4,t8,0,'C2'), 0, I(9,0,t7,0),
  'C2', R(s3,t7,t8,0x21), I(9,0,t9,0x4F), I(40,t8,t9,0),
  'NOM', I(9,0,t1,1), (4,t0,t1,'T3'), 0,
  I(9,t4,t8,0), (4,t0,0,'NUM'), I(9,0,t9,0x58), I(9,t5,t8,0), I(9,0,t9,0x59),
  'NUM', I(9,0,t1,0x20), I(40,s3,t1,3), I(40,s3,t9,4), (1,t8,1,'POS'), 0, I(9,0,t1,0x2D), SUBU(t8,0,t8),
  'POS', I(40,s3,t1,5), I(11,t8,t1,100), I(14,t1,t1,1), I(9,t1,t2,0x30), I(40,s3,t2,6), (4,t1,0,'NH'), 0, I(9,t8,t8,-100),
  'NH', I(9,0,t1,10), DIVU(t8,t1), MFLO(t2), MFHI(t3), I(9,t2,t2,0x30), I(9,t3,t3,0x30), I(40,s3,t2,7), I(40,s3,t3,8),
  (4,0,0,'DRAW'), I(40,s3,0,9),
  'T3', (4,0,0,'DRAW'), I(40,s3,0,3),
  'EMPTY', I(9,0,t1,0x20), I(40,s3,t1,0), I(40,s3,0,1),
  'DRAW', I(9,s1,t1,-8), SLL(t2,t1,3), SLL(t3,t1,1), ADDU(t2,t2,t3), I(9,t2,t2,IY), I(15,0,s4,IX), OR(s4,s4,t2),
  ('j',0x8002C5D8), 0,
  'RM', ('j',LS['RM2']), 0])
print('STICK words',len(sk)); assert STK+4*len(sk)<=STKE
put(STK,sk)
assert code[LI_['IRM']]==j(LS['RM2'])
over[LI_['IRM']]=j(STK)

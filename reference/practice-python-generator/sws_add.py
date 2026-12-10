# v1.0.9: SWS RNG (bit 0x40 of the u16 frame counter at 0x800B99DA + frames until it flips), menu row 12, HUD bit 0x20
SWSC=0x8004A794; SWSE=0x8004AA18
sws,LS=asm2(SWSC,[
  # HUD line for text slot 16 (menu closed)
  'SWSH', I(9,0,t0,16), (5,s1,t0,'RM2'), I(36,s0,t2,2), 0, I(12,t2,t2,0x20), (4,t2,0,'RM2'), 0,
  ('jal','SWST'), OR(a1,s3,0), I(15,0,s4,8), OR(s4,s4,s2), ('j',0x8002C5D8), I(9,s2,s2,10),
  'RM2', ('jal',0x8002C670), 0, ('j',0x8002C628), 0,
  # SWST(a1): "SWS RNG b (nn)"
  'SWST', I(15,0,t0,0x800C), I(37,t0,t1,-0x6626), I(15,0,t2,0x2053), I(13,t2,t2,0x5753), I(43,a1,t2,0),
  I(15,0,t2,0x2047), I(13,t2,t2,0x4E52), I(43,a1,t2,4),
  SLL(t3,t1,0), I(12,t3,t3,0x40), (4,t3,0,'B0'), I(9,0,t4,0x30), I(9,0,t4,0x31),
  'B0', I(40,a1,t4,8), I(9,0,t4,0x20), I(40,a1,t4,9), I(9,0,t4,0x28), I(40,a1,t4,10),
  I(12,t1,t1,63), I(9,0,t5,64), R(t5,t1,t5,0x23), I(9,0,t6,10), DIVU(t5,t6), MFLO(t7), MFHI(t6),
  I(9,t7,t7,0x30), I(9,0,t4,0x30), (5,t7,t4,'D1'), 0, I(9,0,t7,0x20),
  'D1', I(40,a1,t7,11), I(9,t6,t6,0x30), I(40,a1,t6,12), I(9,0,t4,0x29), I(40,a1,t4,13), JR(ra), I(40,a1,0,14),
  # menu row 12 toggles HUD bit 0x20
  'DISP2', I(9,0,t0,12), (5,a0,t0,'DQ'), I(36,s0,t1,2), 0, I(14,t1,t1,0x20), JR(ra), I(40,s0,t1,2),
  'DQ', ('j',0x8001C448), 0,
  # menu text for row 12 (a0 = 13)
  'MTX2', I(9,0,t0,13), (5,a0,t0,'MQ'), I(15,0,t1,0x2020), I(13,t1,t1,0x2020), I(43,a1,t1,0),
  I(36,s0,t2,1), I(9,0,t3,12), (5,t2,t3,'MX1'), I(9,0,t3,0x2D), I(40,a1,t3,0),
  'MX1', I(15,0,t2,0x2053), I(13,t2,t2,0x5753), I(43,a1,t2,4), I(15,0,t2,0x2047), I(13,t2,t2,0x4E52), I(43,a1,t2,8),
  I(36,s0,t2,2), I(15,0,t0,0x8002), I(12,t2,t2,0x20),
  (4,t2,0,'MX2'), I(35,t0,t1,-14424), I(35,t0,t1,-14420),
  'MX2', 0, I(43,a1,t1,12), JR(ra), I(40,a1,0,16),
  'MQ', ('j',0x8001C648), 0])
print('SWS words',len(sws)); assert SWSC+4*len(sws)<=SWSE
put(SWSC,sws)
over.update({0x8002C48C:I(11,t4,t6,13), 0x8002C490:I(9,0,t4,12), 0x8002C640:I(11,s1,t0,17),
   0x8002C60C:I(43,t1,v0,0x3B0), 0x8002C638:I(43,t1,0,0x3B0), 0x8002C678:I(35,t0,v0,0x3B0),
   L2['RM']:j(LS['SWSH']), L2['RM']+4:0, L2['DP0']:j(LS['DISP2']), L2['MT0']:j(LS['MTX2'])})

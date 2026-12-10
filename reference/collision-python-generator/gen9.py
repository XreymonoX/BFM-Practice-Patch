s=open('/root/tools/mkcol8.py').read()
def rep(old,new,cnt=1):
    global s
    assert s.count(old)==cnt, (old, s.count(old)); s=s.replace(old,new)

# ---- constants / labels ----
rep("VARS=0x801FBB00","VARS=0x801FC900")
rep("BSZ=0x1180;","BSZ=0x1880;")
rep("CACHE=0x801FC400","CACHE=0x801FD000")
rep("NROW=7; MX0=-152; MY0=-108", "NROW=9; MX0=-152; MY0=-108\nNLAY=7\nV_HN,V_HF,V_HT,V_HT2,V_HN2,V_HB,V_HR,V_HR2,V_HS,V_HD=0x400,0x404,0x405,0x406,0x408,0x410,0x440,0x540,0x640,0x660\nSWB=0x801270A8; SWP=0x80126AF0; PMODEL=0x80126B78\nT_SEG=0x80135888; T_SPH=0x8012D664")
rep("LBLB=glyphs.table(['FLOORS','WALLS','CEILINGS','OBJECTS','MUSASHI','RADIUS','FILL','>','1','2','3'])",
    "LBLB=glyphs.table(['FLOORS','WALLS','CEILINGS','OBJECTS','MUSASHI','SWORD','ATTACKS','RADIUS','FILL','>','1','2','3'])")
rep("LI(t1,0x37564C43)","LI(t1,0x38564C43)")
rep("PAL=DATA; LBL=DATA+4*len(PALW)\nDATAB=b''.join(w.to_bytes(4,'little') for w in PALW)+LBLB\nassert DATA+len(DATAB)<=DATA_END",
    "PAL=DATA; LBL=0x8004c7ec\nDATAB=b''.join(w.to_bytes(4,'little') for w in PALW)\nassert DATA+len(DATAB)<=DATA_END\nassert LBL+len(LBLB)<=0x8004cad8")
rep("mods.append((DATA,DATAB))","mods.append((DATA,DATAB)); mods.append((LBL,LBLB))")

# ---- MAIN ----
rep("JAL('BSEL'), NOP, BEQ(v0,0,'M_DONE'), NOP,", "JAL('BSEL'), NOP, BEQ(v0,0,'M_DONE'), NOP, JAL('HINS'), NOP,")
rep("JAL('MARK'), NOP, 'M_NMK',", "JAL('MARK'), NOP, 'M_NMK', JAL('HIT'), NOP,")
rep(" 'M_DONE', LW(s0,16,sp),", " 'M_DONE', SW(0,V_HN,s0), LW(s0,16,sp),")

# ---- INIT defaults: all 7 layers on; sword cyan (7), attacks orange (5) ----
rep("ADDIU(t0,0,0x1F), SB(t0,V_LAY,s0)", "ADDIU(t0,0,0x7F), SB(t0,V_LAY,s0)")
rep("LI(t0,0x03020100), SW(t0,V_CI,s0), ADDIU(t0,0,4), JR(ra), SW(t0,V_CI+4,s0),",
    "LI(t0,0x03020100), SW(t0,V_CI,s0), LI(t0,0x00050704), JR(ra), SW(t0,V_CI+4,s0),")
# ---- INP row indices ----
rep("'I_M3', SLTIU(t5,t6,5), BEQ(t5,0,'I_RAD'), NOP,", "'I_M3', SLTIU(t5,t6,NLAY), BEQ(t5,0,'I_RAD'), NOP,")
rep("'I_RAD', ANDI(t5,t3,0xA040), BEQ(t5,0,'I_RX'), ADDIU(t5,0,6),", "'I_RAD', ANDI(t5,t3,0xA040), BEQ(t5,0,'I_RX'), ADDIU(t5,0,NLAY+1),")
# ---- MENUD ----
rep("ADDIU(a0,0,7), ADDIU(a1,0,MX0+2)", "ADDIU(a0,0,NLAY+2), ADDIU(a1,0,MX0+2)")
rep("'MD_S', SLTIU(t0,s1,5),", "'MD_S', SLTIU(t0,s1,NLAY),")
rep("'MD_R', ADDIU(t0,0,6), BNE(s1,t0,'MD_RD')", "'MD_R', ADDIU(t0,0,NLAY+1), BNE(s1,t0,'MD_RD')")
rep("'MD_RD', LBU(a0,1,s0), NOP, ADDIU(a0,a0,8),", "'MD_RD', LBU(a0,1,s0), NOP, ADDIU(a0,a0,NLAY+3),")

# ---- fixed hook block (last libgs span, removed from the splitter) ----
rep("FRAGS=[(0x8001C4C4,(0x8001C810-0x8001C4C4)//4)]+[(a,(b-a)//4) for a,b in GSFREE]",
    "HOOKA,HOOKE=GSFREE.pop(); GSFREE.pop()\nFRAGS=[(0x8001C4C4,(0x8001C810-0x8001C4C4)//4)]+[(a,(b-a)//4) for a,b in GSFREE]")
HOOKS=r'''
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
'''
rep("objcode=[", HOOKS+"objcode=[")
NEW=r'''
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
'''
rep("# HCHK(a0=collision header) -> v0=1 if sane", NEW+"# HCHK(a0=collision header) -> v0=1 if sane")
rep("(vert1,0x80059F88),", "(vert1,0x80059F88),(hooks,HOOKE),")
open('/root/tools/mkcol9.py','w').write(s)
print('written')

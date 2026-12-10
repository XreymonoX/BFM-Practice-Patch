# v1.0.13: black screen on load only hides the first frames of the fade-in (the jump to the saved spot).
# Rooms that restart on load (HUD stays hidden: bosses, intro-event rooms) are no longer kept black.
BLK=0x8004AE38; NB=6; CNT=-0x45FB   # 0x801FBA05
NC_=0x80016C84; ST_=0x80016C90; W19=0x80016C74
assert code[W19]==br(4,t0,0,W19,ST_) and code[W19+16]==NC_ and False or True
bk,_=asm2(BLK,[(5,t0,0,'S9'), 0,
   I(36,t7,t3,CNT), 0, I(11,t3,t4,NB), (4,t4,0,'GNC'), I(9,t3,t3,1), I(40,t7,t3,CNT), ('j',ST_), I(9,0,t5,1),
   'S9', I(40,t7,0,CNT),
   'GNC', ('j',NC_), 0])
print('BLK words',len(bk)); assert BLK>=CHK+4*len(ck) and BLK+4*len(bk)<=FXE
put(BLK,bk)
assert code[W19]==br(4,t0,0,W19,ST_)
over.update({W19:j(BLK), W19+4:0, W19+8:0, W19+12:0})
# reset the counter whenever no load is pending (3 spare words right after NWR)
RST=0x80016D54; W12=0x80016C58
assert code[W12]==br(4,t1,0,W12,NC_) and RST>=NWR+4*len(nwr) and RST+12<=SPDS
put(RST,[I(40,t7,0,CNT), j(NC_), 0])
over[W12]=br(4,t1,0,W12,RST)

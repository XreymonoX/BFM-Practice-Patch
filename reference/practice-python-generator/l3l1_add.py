# Variant L3L1: the Practice menu opens/closes with L1+L3 (both held, either pressed last) instead of L3 alone.
# The combo's button edges are removed from the edge word, so they never reach the other hotkeys.
CMB=0x8004AE70; PA=0x800289AC
assert CMB>=BLK+4*len(bk) and CMB+4*20<=FXE
cm,LC=asm2(CMB,[
  I(12,t3,t4,0x204), I(14,t4,t4,0x204), (5,t4,0,'NO'), I(12,t0,t2,0x204),
  (4,t2,0,'NO'), 0,
  I(15,0,t4,0x800C), I(36,t4,t4,-26091), 0, (5,t4,0,'NO'), 0,
  ('j',0x800289B8), 0,
  'NO', ('j',0x800289C0), OR(t2,0,0)])
print('L3L1 words',len(cm))
put(CMB,cm)
over.update({PA:j(CMB), PA+4:I(41,t9,t3,-20472)})

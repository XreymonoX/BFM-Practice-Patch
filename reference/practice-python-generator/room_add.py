# v1.0.12: rooms whose intro event always plays on entry: LOAD keeps the room's own start (like boss rooms):
# no camera/actor copy during the fade and no full restore, so the cutscene starts from zero.
ZR=[0x308E]
CHK=0x8004AE18
prog=[]
for i,z in enumerate(ZR):
    prog+=[I(13,0,t6,z), (4,t4,t6,'Z'), 0]
prog+=[('j',X),0, 'Z', ('j',X), I(13,0,t5,45)]
ck,_=asm2(CHK,prog)
print('ROOM words',len(ck)); assert CHK>=FXA+4*len(fx) and CHK+4*len(ck)<=FXE
put(CHK,ck)
assert code[TR2a+8]==j(X)
over[TR2a+8]=j(CHK)

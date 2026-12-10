# v1.0.11: a slot saved while the event camera (0x8017BE60) was still active (the few frames after a cutscene)
# made the load restore that camera; the room event then pushed/popped it and the camera stayed frozen.
# On load, if the slot's camera handler is the event camera, overwrite the slot's camera head (0xA4 bytes)
# with the camera the room just set up (skipped if the room's own camera already uses that handler) (same as a restart), then continue with the normal copy.
FXA=0x8004AD70; FXE=0x8004AF5C
t8_=24
def fixbody(tag,T):
    return [tag, I(9,a0,v0,0x2E2), I(37,v0,t7,2), I(13,0,t8_,0x8017), (5,t7,t8_,tag+'X'), I(37,v0,t7,0),
            I(13,0,t8_,0xBE60), (5,t7,t8_,tag+'X'), I(15,0,v1,0x8012), I(9,v1,v1,0x6948), I(37,v1,t7,0), I(9,0,t9,0x52), (4,t7,t8_,tag+'X'), OR(t8_,v0,0),
            tag+'L', I(37,v1,t6,0), I(9,t9,t9,-1), I(41,t8_,t6,0), I(9,v1,v1,2), (5,t9,0,tag+'L'), I(9,t8_,t8_,2),
            tag+'X', ('j',T), 0]
fx,LF=asm2(FXA,fixbody('FA',CAMCOPY)+fixbody('FB',LOOP))
print('FIX words',len(fx)); assert FXA+4*len(fx)<=FXE
put(FXA,fx)
assert code[FADE+0xC]==j(CAMCOPY) and code[DR2+0xC]==j(LOOP)
over.update({FADE+0xC:j(LF['FA']), DR2+0xC:j(LF['FB'])})

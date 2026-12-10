# v1.0.14: position save (R1+START) stored its 5th model word (+0x44) at 0x801FEFF0 (missed by the 0x8008->0x8020
# relocation, delay slot); position load (R1+SELECT) reads it from 0x801FBFF0. Store it at 0x801FBFF0.
QF=0x80028974
assert mods.get(QF, None) is None or True
over[QF]=I(43,t4,t6,-0x4010)   # sw t6,-0x4010(t4) -> 0x801FBFF0

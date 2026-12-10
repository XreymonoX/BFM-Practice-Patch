; =============================================================================
; Brave Fencer Musashi (USA, SLUS-007.26) - Collision Viewer v0.6
; Complete source of every change to the main executable, for the armips assembler.
; Standalone patch on the original Track 1; it cannot be combined with the Practice Patch.
;
; Assemble with tools/build.py --patch collision, which extracts SLUS_007.26 from the original Track 1
; to build/, runs:   armips src/collision/main.asm   (from the repository root)
; and writes the result back into the disc image.
;
; Conventions
;  * Every block starts with .org <RAM address>. The EXE header is 0x800 bytes and the
;    file is loaded at 0x80010000, so file offset = address - 0x8000F800.
;  * Only the words that differ from the original EXE are written. Inside the code
;    caves the original contents (dead game functions) are simply overwritten; at the two
;    hook points outside the caves, "orig:" shows the instruction that was replaced.
;  * R3000 load delay slots and branch delay slots are written out explicitly;
;    armips does not reorder or insert anything.
;  * Comments in brackets [..] resolve lui/offset pairs to RAM addresses.
;  * See docs/collision/MEMORY_MAP.md for the free regions, RAM variables and safety checks.
; =============================================================================

.psx
.open "build/SLUS_007.26", 0x8000F800

; -----------------------------------------------------------------------------
; HOOK: main loop, DrawOTag call
;   jal DrawOTag (0x80059CF4) -> jal MAIN. MAIN adds the collision primitives to the ordering table, then tail-jumps to DrawOTag.
; -----------------------------------------------------------------------------
.org 0x800108C8
Hook_DrawOTag:
    jal MAIN                           ; 800108C8  orig: jal 0x80059CF4

; -----------------------------------------------------------------------------
; CAVE 0x80016110-0x8001621B
;   1 unreferenced game function. POLY part B.
; -----------------------------------------------------------------------------
.org 0x80016110
P_FV:
    jal 0x80059E6C                     ; 80016110  ; game: DrawOTagEnv
    or a0,s1,zero                      ; 80016114
    beq v0,zero,P_VI                   ; 80016118
    sll t0,s1,1                        ; 8001611C
    addu t0,t0,s1                      ; 80016120
    sll t0,t0,1                        ; 80016124
    addu t2,t0,s3                      ; 80016128
    lw t3,0xE4(s0)                     ; 8001612C
    lw t4,0xE8(s0)                     ; 80016130
    lw t5,0xEC(s0)                     ; 80016134
    sh t3,0x6(t2)                      ; 80016138
    sh t4,0x8(t2)                      ; 8001613C
    sh t5,0xA(t2)                      ; 80016140
    lbu t0,0x4(s3)                     ; 80016144
    addiu t1,zero,0x1                  ; 80016148
    sllv t1,t1,s1                      ; 8001614C
    or t0,t0,t1                        ; 80016150
    sb t0,0x4(s3)                      ; 80016154
P_VI:
    addiu s1,s1,0x1                    ; 80016158
    bne s1,s2,P_FV                     ; 8001615C
    nop                                ; 80016160
P_HB:
    lbu s2,0x2(s3)                     ; 80016164
    lbu t0,0x3(s3)                     ; 80016168
    lbu t1,0x4E(s0)                    ; 8001616C
    nop                                ; 80016170
    srlv t1,t1,t0                      ; 80016174
    andi t1,t1,0x1                     ; 80016178
    beq t1,zero,P_RET1                 ; 8001617C
    addu t1,s0,t0                      ; 80016180
    lbu t1,0x1F4(t1)                   ; 80016184
    nop                                ; 80016188
    sll t1,t1,2                        ; 8001618C
    lui t2,0x8004                      ; 80016190
    ori t2,t2,0xB7E0                   ; 80016194  [0x8004B7E0 GsPrstG4LFG]
    addu t1,t1,t2                      ; 80016198
    lw t1,0x0(t1)                      ; 8001619C
    nop                                ; 800161A0
P_CS:
    sw t1,0x58(s0)                     ; 800161A4
    or s1,zero,zero                    ; 800161A8
P_PJ:
    lbu t0,0x4(s3)                     ; 800161AC
    nop                                ; 800161B0
    srlv t0,t0,s1                      ; 800161B4
    andi t0,t0,0x1                     ; 800161B8
    addu t1,s0,s1                      ; 800161BC
    beq t0,zero,P_PN                   ; 800161C0
    sb zero,0x180(t1)                  ; 800161C4
    sll t0,s1,1                        ; 800161C8
    addu t0,t0,s1                      ; 800161CC
    sll t0,t0,1                        ; 800161D0
    addu a1,t0,s3                      ; 800161D4
    jal GP_fn                          ; 800161D8
    or a0,s1,zero                      ; 800161DC
P_PN:
    addiu s1,s1,0x1                    ; 800161E0
    bne s1,s2,P_PJ                     ; 800161E4
    nop                                ; 800161E8
    j P_EM                             ; 800161EC
    nop                                ; 800161F0
P_RET1:
    j P_RET                            ; 800161F4
    addiu v0,zero,0x1                  ; 800161F8
P_RET0:
    or v0,zero,zero                    ; 800161FC
P_RET:
    lw ra,0x24(sp)                     ; 80016200
    lw s0,0x10(sp)                     ; 80016204
    lw s1,0x14(sp)                     ; 80016208
    lw s2,0x18(sp)                     ; 8001620C
    lw s3,0x1C(sp)                     ; 80016210
    jr ra                              ; 80016214
    addiu sp,sp,0x28                   ; 80016218

; -----------------------------------------------------------------------------
; CAVE 0x80016B60-0x80016E87
;   3 unreferenced game functions. MAIN, BSEL (buffer select / 8 MB detection), INIT, INP (input), label and menu helpers.
; -----------------------------------------------------------------------------
.org 0x80016B60
MAIN:
    addiu sp,sp,-0x40                  ; 80016B60
    sw ra,0x3C(sp)                     ; 80016B64
    sw a0,0x38(sp)                     ; 80016B68
    sw s0,0x10(sp)                     ; 80016B6C
    sw s1,0x14(sp)                     ; 80016B70
    sw s2,0x18(sp)                     ; 80016B74
    sw s3,0x1C(sp)                     ; 80016B78
    sw s4,0x20(sp)                     ; 80016B7C
    sw s5,0x24(sp)                     ; 80016B80
    sw s6,0x28(sp)                     ; 80016B84
    sw s7,0x2C(sp)                     ; 80016B88
    lui s0,0x801F                      ; 80016B8C
    ori s0,s0,0xC900                   ; 80016B90  [0x801FC900 VARS]
    lw t0,0x1F0(s0)                    ; 80016B94  [0x801F01F0]
    lui t1,0x3856                      ; 80016B98
    ori t1,t1,0x4C43                   ; 80016B9C  [0x38564C43]
    beq t0,t1,M_OK                     ; 80016BA0
    nop                                ; 80016BA4
    sw t1,0x1F0(s0)                    ; 80016BA8  [0x801F01F0]
    sw zero,0x0(s0)                    ; 80016BAC  [0x801F0000]
    jal INIT                           ; 80016BB0
    sw zero,0x114(s0)                  ; 80016BB4  [0x801F0114]
M_OK:
    sw a0,0x38(sp)                     ; 80016BB8
    jal INP                            ; 80016BBC
    nop                                ; 80016BC0
    lw a0,0x38(sp)                     ; 80016BC4
M_NOP:
    lbu t4,0x0(s0)                     ; 80016BC8  [0x801F0000]
    nop                                ; 80016BCC
    beq t4,zero,M_DONE                 ; 80016BD0
    nop                                ; 80016BD4
    addiu t0,a0,-0x3FFC                ; 80016BD8
    sw t0,0xC(s0)                      ; 80016BDC  [0x801F000C]
    jal BSEL                           ; 80016BE0
    nop                                ; 80016BE4
    beq v0,zero,M_DONE                 ; 80016BE8
    nop                                ; 80016BEC
    jal HINS                           ; 80016BF0
    nop                                ; 80016BF4
    lbu t0,0x4C(s0)                    ; 80016BF8  [0x801F004C]

.org 0x80016C00
    beq t0,zero,M_NM                   ; 80016C00
    nop                                ; 80016C04
    jal MENUD                          ; 80016C08
    nop                                ; 80016C0C
M_NM:
    lui t0,0x8012                      ; 80016C10
    lw t0,0x6CF4(t0)                   ; 80016C14  [0x80126CF4 collision context ptr]
    nop                                ; 80016C18
    srl t1,t0,24                       ; 80016C1C
    addiu t2,zero,0x80                 ; 80016C20
    bne t1,t2,M_DONE                   ; 80016C24
    nop                                ; 80016C28
    lw s1,0x20(t0)                     ; 80016C2C
    nop                                ; 80016C30
    srl t1,s1,24                       ; 80016C34
    bne t1,t2,M_DONE                   ; 80016C38
    nop                                ; 80016C3C
    jal HCHK                           ; 80016C40
    or a0,s1,zero                      ; 80016C44
    beq v0,zero,M_DONE                 ; 80016C48
    nop                                ; 80016C4C
    lw t1,0xC(s1)                      ; 80016C50
    nop                                ; 80016C54
    sw t1,0x10(s0)                     ; 80016C58
    lw t1,0x10(s1)                     ; 80016C5C
    nop                                ; 80016C60
    sw t1,0x14(s0)                     ; 80016C64
    lw t1,0x18(s1)                     ; 80016C68
    nop                                ; 80016C6C
    sw t1,0x18(s0)                     ; 80016C70
    lw t1,0x1C(s1)                     ; 80016C74
    nop                                ; 80016C78
    sw t1,0x1C(s0)                     ; 80016C7C
    jal CSIG                           ; 80016C80
    nop                                ; 80016C84
    addiu t0,s0,0x200                  ; 80016C88
    addiu t1,zero,0x80                 ; 80016C8C
M_BM:
    sw zero,0x0(t0)                    ; 80016C90
    addiu t1,t1,-0x1                   ; 80016C94
    bne t1,zero,M_BM                   ; 80016C98
    addiu t0,t0,0x4                    ; 80016C9C
    jal GSAVE                          ; 80016CA0
    nop                                ; 80016CA4
    lbu t0,0x4E(s0)                    ; 80016CA8

.org 0x80016CB0
    andi t0,t0,0x10                    ; 80016CB0
    beq t0,zero,M_NMK                  ; 80016CB4
    nop                                ; 80016CB8
    lbu t0,0x1F8(s0)                   ; 80016CBC

.org 0x80016CC4
    sll t0,t0,2                        ; 80016CC4
    lui t1,0x8004                      ; 80016CC8
    ori t1,t1,0xB7E0                   ; 80016CCC  [0x8004B7E0 GsPrstG4LFG]
    addu t0,t0,t1                      ; 80016CD0
    lw t0,0x0(t0)                      ; 80016CD4
    nop                                ; 80016CD8
    sw t0,0x58(s0)                     ; 80016CDC
    jal 0x8001F97C                     ; 80016CE0
    nop                                ; 80016CE4
M_NMK:
    jal HIT                            ; 80016CE8

.org 0x80016CF0
    lbu a3,0x1(s0)                     ; 80016CF0
    nop                                ; 80016CF4
    addiu a3,a3,0x1                    ; 80016CF8
    lui t0,0x8012                      ; 80016CFC
    lh t1,0x6BF0(t0)                   ; 80016D00  [0x80126BF0 Musashi position]
    lh t2,0x6BF4(t0)                   ; 80016D04  [0x80126BF4]
    lui t3,0x0                         ; 80016D08
    ori t3,t3,0x8000                   ; 80016D0C  [0x00008000]
    addu t1,t1,t3                      ; 80016D10
    sra t1,t1,7                        ; 80016D14
    andi t1,t1,0x1FF                   ; 80016D18
    addu t2,t2,t3                      ; 80016D1C
    sra t2,t2,7                        ; 80016D20
    andi t2,t2,0x1FF                   ; 80016D24
    lhu t3,0x0(s1)                     ; 80016D28
    lhu t4,0x2(s1)                     ; 80016D2C
    subu t1,t1,t3                      ; 80016D30
    subu t2,t2,t4                      ; 80016D34
    lhu t5,0x4(s1)                     ; 80016D38
    lhu t6,0x6(s1)                     ; 80016D3C
    addiu t5,t5,-0x1                   ; 80016D40
    addiu t6,t6,-0x1                   ; 80016D44
    subu t7,t1,a3                      ; 80016D48
    bgez t7,M_A1                       ; 80016D4C
    nop                                ; 80016D50
    or t7,zero,zero                    ; 80016D54
M_A1:
    sw t7,0x110(s0)                    ; 80016D58
    addu s5,t1,a3                      ; 80016D5C
    slt t8,t5,s5                       ; 80016D60
    beq t8,zero,M_A2                   ; 80016D64
    nop                                ; 80016D68
    or s5,t5,zero                      ; 80016D6C
M_A2:
    subu s2,t2,a3                      ; 80016D70
    bgez s2,M_A3                       ; 80016D74
    nop                                ; 80016D78
    or s2,zero,zero                    ; 80016D7C
M_A3:
    addu s4,t2,a3                      ; 80016D80
    slt t8,t6,s4                       ; 80016D84
    beq t8,zero,M_LZ                   ; 80016D88
    nop                                ; 80016D8C
    or s4,t6,zero                      ; 80016D90
M_LZ:
    slt t8,s4,s2                       ; 80016D94
    bne t8,zero,M_OB                   ; 80016D98
    nop                                ; 80016D9C
    lw s3,0x110(s0)                    ; 80016DA0
    nop                                ; 80016DA4
M_LX:
    slt t8,s5,s3                       ; 80016DA8
    bne t8,zero,M_NZ                   ; 80016DAC
    nop                                ; 80016DB0
    lhu t0,0x4(s1)                     ; 80016DB4
    nop                                ; 80016DB8
    mult s2,t0                         ; 80016DBC
    mflo t1                            ; 80016DC0
    addu t1,t1,s3                      ; 80016DC4
    sll t1,t1,2                        ; 80016DC8
    lw t2,0x8(s1)                      ; 80016DCC
    nop                                ; 80016DD0
    addu t2,t2,t1                      ; 80016DD4
    lhu t3,0x0(t2)                     ; 80016DD8
    lhu s7,0x2(t2)                     ; 80016DDC
    ori t4,zero,0xFFFF                 ; 80016DE0
    beq t3,t4,M_NX                     ; 80016DE4
    lw t5,0x14(s1)                     ; 80016DE8
    sltiu t8,s7,0x81                   ; 80016DEC
    bne t8,zero,M_CN                   ; 80016DF0
    addu s6,t5,t3                      ; 80016DF4
    addiu s7,zero,0x80                 ; 80016DF8
M_CN:
    beq s7,zero,M_NX                   ; 80016DFC
    nop                                ; 80016E00
    lhu a0,0x0(s6)                     ; 80016E04
    jal POLY                           ; 80016E08
    nop                                ; 80016E0C
    beq v0,zero,M_END                  ; 80016E10
    addiu s6,s6,0x2                    ; 80016E14
    j M_CN                             ; 80016E18
    addiu s7,s7,-0x1                   ; 80016E1C
M_NX:
    j M_LX                             ; 80016E20
    addiu s3,s3,0x1                    ; 80016E24
M_NZ:
    j M_LZ                             ; 80016E28
    addiu s2,s2,0x1                    ; 80016E2C
M_OB:
    lbu t0,0x4E(s0)                    ; 80016E30
    nop                                ; 80016E34
    andi t0,t0,0x8                     ; 80016E38
    beq t0,zero,M_END                  ; 80016E3C
    nop                                ; 80016E40
    jal OBJ                            ; 80016E44
    nop                                ; 80016E48
M_END:
    jal GRST                           ; 80016E4C
    nop                                ; 80016E50
M_DONE:
    sw zero,0x400(s0)                  ; 80016E54
    lw s0,0x10(sp)                     ; 80016E58
    lw s1,0x14(sp)                     ; 80016E5C
    lw s2,0x18(sp)                     ; 80016E60
    lw s3,0x1C(sp)                     ; 80016E64
    lw s4,0x20(sp)                     ; 80016E68
    lw s5,0x24(sp)                     ; 80016E6C
    lw s6,0x28(sp)                     ; 80016E70
    lw s7,0x2C(sp)                     ; 80016E74
    lw a0,0x38(sp)                     ; 80016E78
    lw ra,0x3C(sp)                     ; 80016E7C
    j 0x80059CF4                       ; 80016E80
    addiu sp,sp,0x40                   ; 80016E84

; -----------------------------------------------------------------------------
; HOOK: pad update
;   jal 0x80018E9C -> jal PADF. PADF calls the original pad update, then clears the pad edge/held words while the viewer menu is open.
; -----------------------------------------------------------------------------
.org 0x800189F0
Hook_PadUpdate:
    jal PADF                           ; 800189F0  orig: jal 0x80018E9C

; -----------------------------------------------------------------------------
; CAVE 0x8001C448-0x8001C80F
;   7 game functions (no code references; 2 jal-shaped words in data files). GP (GTE vertex projection) and a split-code fragment.
; -----------------------------------------------------------------------------
.org 0x8001C448
GP_fn:
    lh t0,0x6(a1)                      ; 8001C448
    lh t1,0x8(a1)                      ; 8001C44C
    lh t2,0xA(a1)                      ; 8001C450
    andi t0,t0,0xFFFF                  ; 8001C454
    sll t1,t1,16                       ; 8001C458
    or t0,t0,t1                        ; 8001C45C
    .word 0x48880000                   ; 8001C460  mtc2 t0,$0
    .word 0x488A0800                   ; 8001C464  mtc2 t2,$1
    nop                                ; 8001C468
    nop                                ; 8001C46C
    .word 0x4A180001                   ; 8001C470  GTE rtps (cmd 0x0180001)
    .word 0x48087000                   ; 8001C474  mfc2 t0,$14
    .word 0x48099800                   ; 8001C478  mfc2 t1,$19
    .word 0x484AF800                   ; 8001C47C  cfc2 t2,$31
    lui t9,0x801F                      ; 8001C480
    ori t9,t9,0xC900                   ; 8001C484  [0x801FC900 VARS]
    lui t3,0x2                         ; 8001C488
    ori t3,t3,0x6000                   ; 8001C48C  [0x00026000]
    and t2,t2,t3                       ; 8001C490
    bne t2,zero,G_BAD                  ; 8001C494
    slti t1,t1,0x20                    ; 8001C498
    bne t1,zero,G_BAD                  ; 8001C49C
    sll t2,a0,2                        ; 8001C4A0
    addu t2,t2,t9                      ; 8001C4A4
    sw t0,0x160(t2)                    ; 8001C4A8
    addu t2,t9,a0                      ; 8001C4AC
    addiu t3,zero,0x1                  ; 8001C4B0
    jr ra                              ; 8001C4B4
    sb t3,0x180(t2)                    ; 8001C4B8
G_BAD:
    jr ra                              ; 8001C4BC
    nop                                ; 8001C4C0
OBJ:
    addiu sp,sp,-0x18                  ; 8001C4C4
    sw ra,0x14(sp)                     ; 8001C4C8
    lui s0,0x801F                      ; 8001C4CC
    ori s0,s0,0xC900                   ; 8001C4D0  [0x801FC900 VARS]
    lui s1,0x8012                      ; 8001C4D4
    ori s1,s1,0x2A0                    ; 8001C4D8  [0x801202A0 object pool]
    lui s2,0x8012                      ; 8001C4DC
    ori s2,s2,0x6720                   ; 8001C4E0  [0x80126720 object pool end]
O_L:
    lhu t0,0x0(s1)                     ; 8001C4E4  [0x80120000]
    lw a1,0x58(s1)                     ; 8001C4E8  [0x80120058]
    beq t0,zero,O_N                    ; 8001C4EC
    nop                                ; 8001C4F0
    bgez a1,O_N                        ; 8001C4F4
    nop                                ; 8001C4F8
    lbu a2,0x1F7(s0)                   ; 8001C4FC  [0x801F01F7]
    nop                                ; 8001C500
    sll a2,a2,2                        ; 8001C504
    lui t9,0x8004                      ; 8001C508
    ori t9,t9,0xB7E0                   ; 8001C50C  [0x8004B7E0 GsPrstG4LFG]
    addu a2,a2,t9                      ; 8001C510
    lw a2,0x0(a2)                      ; 8001C514
    nop                                ; 8001C518
    jal OBJ1                           ; 8001C51C
    or a0,s1,zero                      ; 8001C520
    beq v0,zero,O_X                    ; 8001C524
    nop                                ; 8001C528
O_N:
    addiu s1,s1,0x10C                  ; 8001C52C  [0x8012010C]
    bne s1,s2,O_L                      ; 8001C530
    nop                                ; 8001C534
    lui s1,0x8012                      ; 8001C538
    ori s1,s1,0x6B58                   ; 8001C53C  [0x80126B58 player actor]
    lw a1,0x38(s1)                     ; 8001C540  [0x80120038]
    nop                                ; 8001C544
    beq a1,zero,O_X                    ; 8001C548
    nop                                ; 8001C54C
    lbu a2,0x1F8(s0)                   ; 8001C550  [0x801F01F8]

.org 0x8001C558
    sll a2,a2,2                        ; 8001C558
    lui t9,0x8004                      ; 8001C55C
    ori t9,t9,0xB7E0                   ; 8001C560  [0x8004B7E0 GsPrstG4LFG]
    addu a2,a2,t9                      ; 8001C564
    lw a2,0x0(a2)                      ; 8001C568
    nop                                ; 8001C56C
    jal OBJ1                           ; 8001C570
    or a0,s1,zero                      ; 8001C574
O_X:
    lw ra,0x14(sp)                     ; 8001C578
    nop                                ; 8001C57C
    jr ra                              ; 8001C580
    addiu sp,sp,0x18                   ; 8001C584
OBJ1:
    addiu sp,sp,-0x20                  ; 8001C588
    sw ra,0x1C(sp)                     ; 8001C58C
    sw s3,0x10(sp)                     ; 8001C590
    sw s4,0x14(sp)                     ; 8001C594
    sw a2,0x58(s0)                     ; 8001C598
    lw t0,0x20(a0)                     ; 8001C59C
    addiu t2,zero,0x400                ; 8001C5A0
    srl t1,t0,21                       ; 8001C5A4
    bne t1,t2,B1_OK                    ; 8001C5A8
    lui t3,0xFFF                       ; 8001C5AC
    ori t3,t3,0xFFFF                   ; 8001C5B0  [0x0FFFFFFF]
    and s3,a1,t3                       ; 8001C5B4
    lui t3,0x8000                      ; 8001C5B8
    or s3,s3,t3                        ; 8001C5BC
    srl t1,s3,21                       ; 8001C5C0
    bne t1,t2,B1_OK                    ; 8001C5C4
    nop                                ; 8001C5C8
    jal OSET                           ; 8001C5CC
    or a0,t0,zero                      ; 8001C5D0
    addiu s4,zero,0x4                  ; 8001C5D4
B1_L:
    jal BOX                            ; 8001C5D8
    or a0,s3,zero                      ; 8001C5DC
    beq v0,zero,B1_RET                 ; 8001C5E0
    nop                                ; 8001C5E4
    lw s3,0x0(s3)                      ; 8001C5E8
    addiu s4,s4,-0x1                   ; 8001C5EC
    beq s4,zero,B1_OK                  ; 8001C5F0
    srl t1,s3,21                       ; 8001C5F4
    addiu t2,zero,0x400                ; 8001C5F8
    beq t1,t2,B1_L                     ; 8001C5FC
    nop                                ; 8001C600
B1_OK:
    addiu v0,zero,0x1                  ; 8001C604
B1_RET:
    lw ra,0x1C(sp)                     ; 8001C608
    lw s3,0x10(sp)                     ; 8001C60C
    lw s4,0x14(sp)                     ; 8001C610
    jr ra                              ; 8001C614
    addiu sp,sp,0x20                   ; 8001C618
OSET:
    addiu sp,sp,-0x18                  ; 8001C61C
    sw ra,0x14(sp)                     ; 8001C620
    addiu a1,a0,0x34                   ; 8001C624
    lui a0,0x800A                      ; 8001C628
    ori a0,a0,0xE688                   ; 8001C62C  [0x800AE688 camera]
    lui a2,0x801F                      ; 8001C630
    ori a2,a2,0xC900                   ; 8001C634  [0x801FC900 VARS]
    jal 0x8004891C                     ; 8001C638  ; game: CompMatrixLV
    addiu a2,a2,0x190                  ; 8001C63C  [0x801F0190]
    lui a0,0x801F                      ; 8001C640
    ori a0,a0,0xC900                   ; 8001C644  [0x801FC900 VARS]
    jal 0x8004914C                     ; 8001C648  ; game: SetRotMatrix
    addiu a0,a0,0x190                  ; 8001C64C  [0x801F0190]
    lui a0,0x801F                      ; 8001C650
    ori a0,a0,0xC900                   ; 8001C654  [0x801FC900 VARS]
    jal 0x800491AC                     ; 8001C658  ; game: SetTransMatrix
    addiu a0,a0,0x190                  ; 8001C65C  [0x801F0190]
    lw ra,0x14(sp)                     ; 8001C660
    nop                                ; 8001C664
    jr ra                              ; 8001C668
    addiu sp,sp,0x18                   ; 8001C66C
BOX:
    addiu sp,sp,-0x18                  ; 8001C670
    sw ra,0x14(sp)                     ; 8001C674
    lui t9,0x801F                      ; 8001C678
    ori t9,t9,0xC900                   ; 8001C67C  [0x801FC900 VARS]
    or t8,zero,zero                    ; 8001C680
BX_L:
    srl t3,t8,1                        ; 8001C684
    xor t4,t8,t3                       ; 8001C688
    andi t4,t4,0x1                     ; 8001C68C
    sll t4,t4,1                        ; 8001C690
    addu t4,t4,a0                      ; 8001C694
    lh t0,0x4(t4)                      ; 8001C698
    srl t4,t8,2                        ; 8001C69C
    sll t4,t4,1                        ; 8001C6A0
    addu t4,t4,a0                      ; 8001C6A4
    lh t1,0x8(t4)                      ; 8001C6A8
    andi t4,t3,0x1                     ; 8001C6AC
    sll t4,t4,1                        ; 8001C6B0
    addu t4,t4,a0                      ; 8001C6B4
    lh t2,0xC(t4)                      ; 8001C6B8
    andi t0,t0,0xFFFF                  ; 8001C6BC
    sll t1,t1,16                       ; 8001C6C0
    or t0,t0,t1                        ; 8001C6C4
    .word 0x48880000                   ; 8001C6C8  mtc2 t0,$0
    .word 0x488A0800                   ; 8001C6CC  mtc2 t2,$1
    nop                                ; 8001C6D0
    nop                                ; 8001C6D4
    .word 0x4A180001                   ; 8001C6D8  GTE rtps (cmd 0x0180001)
    .word 0x48087000                   ; 8001C6DC  mfc2 t0,$14
    .word 0x48099800                   ; 8001C6E0  mfc2 t1,$19
    .word 0x484AF800                   ; 8001C6E4  cfc2 t2,$31
    lui t3,0x2                         ; 8001C6E8
    ori t3,t3,0x6000                   ; 8001C6EC  [0x00026000]
    and t2,t2,t3                       ; 8001C6F0
    bne t2,zero,BX_SK                  ; 8001C6F4
    slti t1,t1,0x20                    ; 8001C6F8
    bne t1,zero,BX_SK                  ; 8001C6FC
    sll t3,t8,2                        ; 8001C700
    addu t3,t3,t9                      ; 8001C704
    sw t0,0x160(t3)                    ; 8001C708
    addiu t8,t8,0x1                    ; 8001C70C
    sltiu t3,t8,0x8                    ; 8001C710
    bne t3,zero,BX_L                   ; 8001C714
    nop                                ; 8001C718
    lw t4,0x8(t9)                      ; 8001C71C  [0x801F0008]
    lw t5,0x4(t9)                      ; 8001C720  [0x801F0004]
    nop                                ; 8001C724
    addiu t5,t5,-0xC8                  ; 8001C728
    sltu t6,t5,t4                      ; 8001C72C
    bne t6,zero,BX_RET                 ; 8001C730
    or v0,zero,zero                    ; 8001C734
    or a3,zero,zero                    ; 8001C738
BX_E:
    addiu a2,a3,0x1                    ; 8001C73C
    andi a2,a2,0x3                     ; 8001C740
    jal EMI                            ; 8001C744
    or a1,a3,zero                      ; 8001C748
    addiu a2,a3,0x1                    ; 8001C74C
    andi a2,a2,0x3                     ; 8001C750
    addiu a2,a2,0x4                    ; 8001C754
    jal EMI                            ; 8001C758
    addiu a1,a3,0x4                    ; 8001C75C
    addiu a2,a3,0x4                    ; 8001C760
    jal EMI                            ; 8001C764
    or a1,a3,zero                      ; 8001C768
    addiu a3,a3,0x1                    ; 8001C76C
    sltiu t0,a3,0x4                    ; 8001C770
    bne t0,zero,BX_E                   ; 8001C774
    nop                                ; 8001C778
BX_SK:
    addiu v0,zero,0x1                  ; 8001C77C
BX_RET:
    lw ra,0x14(sp)                     ; 8001C780
    nop                                ; 8001C784
    jr ra                              ; 8001C788
    addiu sp,sp,0x18                   ; 8001C78C
EMI:
    sll a1,a1,2                        ; 8001C790
    addu a1,a1,t9                      ; 8001C794
    lw a1,0x160(a1)                    ; 8001C798
    sll a2,a2,2                        ; 8001C79C
    addu a2,a2,t9                      ; 8001C7A0
    j LINE                             ; 8001C7A4
    lw a2,0x160(a2)                    ; 8001C7A8
BSEL:
    lw t1,0x0(t0)                      ; 8001C7AC
    lui t2,0xFF                        ; 8001C7B0
    ori t2,t2,0xFFFF                   ; 8001C7B4  [0x00FFFFFF]
    and t1,t1,t2                       ; 8001C7B8
    lui t2,0x1F                        ; 8001C7BC
    ori t2,t2,0x9800                   ; 8001C7C0  [0x001F9800]
    sltu t3,t1,t2                      ; 8001C7C4
    bne t3,zero,BS_2                   ; 8001C7C8
    nop                                ; 8001C7CC
    lui t2,0x1F                        ; 8001C7D0
    ori t2,t2,0xC900                   ; 8001C7D4  [0x001FC900]
    sltu t3,t1,t2                      ; 8001C7D8
    bne t3,zero,TR0                    ; 8001C7DC
    nop                                ; 8001C7E0
BS_2:
    lui t2,0x20                        ; 8001C7E4
    sltu t3,t1,t2                      ; 8001C7E8
    bne t3,zero,TR1                    ; 8001C7EC
    nop                                ; 8001C7F0
    lui t2,0x22                        ; 8001C7F4
    j SPL0                             ; 8001C7F8
    nop                                ; 8001C7FC
TR0:
    j BS_NO                            ; 8001C800
    nop                                ; 8001C804
TR1:
    j BS_OK                            ; 8001C808

; -----------------------------------------------------------------------------
; CAVE 0x8001F97C-0x8001F9F7
;   1 unreferenced function. MARK (Musashi marker).
; -----------------------------------------------------------------------------
.org 0x8001F980
    sw ra,0x1C(sp)                     ; 8001F980
    sw s0,0x10(sp)                     ; 8001F984
    lui s0,0x801F                      ; 8001F988
    ori s0,s0,0xC900                   ; 8001F98C  [0x801FC900 VARS]
    lui t0,0x8012                      ; 8001F990
    lh t1,0x6BF0(t0)                   ; 8001F994  [0x80126BF0 Musashi position]
    lh t2,0x6BF2(t0)                   ; 8001F998  [0x80126BF2]
    lh t3,0x6BF4(t0)                   ; 8001F99C  [0x80126BF4]
    addiu t4,t1,-0x28                  ; 8001F9A0
    sh t4,0x130(s0)                    ; 8001F9A4  [0x801F0130]
    sh t2,0x132(s0)                    ; 8001F9A8  [0x801F0132]
    sh t3,0x134(s0)                    ; 8001F9AC  [0x801F0134]
    addiu t4,t1,0x28                   ; 8001F9B0
    sh t4,0x136(s0)                    ; 8001F9B4  [0x801F0136]
    sh t2,0x138(s0)                    ; 8001F9B8  [0x801F0138]
    sh t3,0x13A(s0)                    ; 8001F9BC  [0x801F013A]
    sh t1,0x13C(s0)                    ; 8001F9C0  [0x801F013C]
    sh t2,0x13E(s0)                    ; 8001F9C4  [0x801F013E]
    addiu t4,t3,-0x28                  ; 8001F9C8
    sh t4,0x140(s0)                    ; 8001F9CC  [0x801F0140]
    j MARK2                            ; 8001F9D0
    nop                                ; 8001F9D4

; -----------------------------------------------------------------------------
; CAVE 0x8002F12C-0x8002F20F
;   3 unreferenced functions. POLY part C.
; -----------------------------------------------------------------------------
.org 0x8002F12C
P_EM:
    or t0,zero,zero                    ; 8002F12C
    or t1,zero,zero                    ; 8002F130
E_C:
    addu t2,s0,t0                      ; 8002F134
    lbu t2,0x180(t2)                   ; 8002F138
    addiu t0,t0,0x1                    ; 8002F13C
    addu t1,t1,t2                      ; 8002F140
    bne t0,s2,E_C                      ; 8002F144
    nop                                ; 8002F148
    beq t1,zero,P_RET1                 ; 8002F14C
    nop                                ; 8002F150
    lw t4,0x8(s0)                      ; 8002F154
    lw t5,0x4(s0)                      ; 8002F158
    nop                                ; 8002F15C
    addiu t5,t5,-0x40                  ; 8002F160
    sltu t6,t5,t4                      ; 8002F164
    bne t6,zero,P_RET0                 ; 8002F168
    nop                                ; 8002F16C
    lw t5,0xC(s0)                      ; 8002F170
    lw t8,0x58(s0)                     ; 8002F174
    lw t6,0x0(t5)                      ; 8002F178
    lui t7,0xFF                        ; 8002F17C
    ori t7,t7,0xFFFF                   ; 8002F180  [0x00FFFFFF]
    beq t1,s2,PC_FULL                  ; 8002F184
    nop                                ; 8002F188
    j E_LINES                          ; 8002F18C
    nop                                ; 8002F190
PC_FULL:
    and t9,t6,t7                       ; 8002F194
    addiu t3,s2,0x3                    ; 8002F198
    sll t3,t3,24                       ; 8002F19C
    or t9,t9,t3                        ; 8002F1A0
    sw t9,0x0(t4)                      ; 8002F1A4
    lui t3,0x4800                      ; 8002F1A8
    or t3,t8,t3                        ; 8002F1AC
    sw t3,0x4(t4)                      ; 8002F1B0
    or t0,zero,zero                    ; 8002F1B4
    addiu t1,t4,0x8                    ; 8002F1B8
E_PV:
    sll t2,t0,2                        ; 8002F1BC
    addu t2,t2,s0                      ; 8002F1C0
    lw t2,0x160(t2)                    ; 8002F1C4
    addiu t0,t0,0x1                    ; 8002F1C8
    sw t2,0x0(t1)                      ; 8002F1CC
    bne t0,s2,E_PV                     ; 8002F1D0
    addiu t1,t1,0x4                    ; 8002F1D4
    lw t2,0x160(s0)                    ; 8002F1D8
    lui t3,0x5555                      ; 8002F1DC
    ori t3,t3,0x5555                   ; 8002F1E0  [0x55555555]
    sw t2,0x0(t1)                      ; 8002F1E4
    sw t3,0x4(t1)                      ; 8002F1E8
    addiu t1,t1,0x8                    ; 8002F1EC
    and t9,t4,t7                       ; 8002F1F0
    lui t3,0xFF00                      ; 8002F1F4
    and t6,t6,t3                       ; 8002F1F8
    or t6,t6,t9                        ; 8002F1FC
    sw t6,0x0(t5)                      ; 8002F200
    sw t1,0x8(s0)                      ; 8002F204
    j FILLP                            ; 8002F208
    nop                                ; 8002F20C

; -----------------------------------------------------------------------------
; CAVE 0x80035210-0x8003526F
;   1 unreferenced function. SEG (line/segment emit).
; -----------------------------------------------------------------------------
.org 0x80035210
SEG:
    addiu sp,sp,-0x18                  ; 80035210
    sw ra,0x14(sp)                     ; 80035214
    sw a1,0x10(sp)                     ; 80035218
    jal GP_fn                          ; 8003521C
    or a0,zero,zero                    ; 80035220
    lw a1,0x10(sp)                     ; 80035224
    addiu a0,zero,0x1                  ; 80035228
    jal GP_fn                          ; 8003522C
    addiu a1,a1,0x6                    ; 80035230
    lui t9,0x801F                      ; 80035234
    ori t9,t9,0xC900                   ; 80035238  [0x801FC900 VARS]
    lbu t0,0x180(t9)                   ; 8003523C  [0x801F0180]
    lbu t1,0x181(t9)                   ; 80035240  [0x801F0181]
    lw ra,0x14(sp)                     ; 80035244
    beq t0,zero,0x80035268             ; 80035248
    nop                                ; 8003524C
    beq t1,zero,0x80035268             ; 80035250
    nop                                ; 80035254
    lw a1,0x160(t9)                    ; 80035258  [0x801F0160]
    lw a2,0x164(t9)                    ; 8003525C  [0x801F0164]
    j LINE                             ; 80035260
    addiu sp,sp,0x18                   ; 80035264

.org 0x8003526C
    addiu sp,sp,0x18                   ; 8003526C

; -----------------------------------------------------------------------------
; CAVE 0x80037EA0-0x80037F0B
;   1 unreferenced function. GSAVE (save 11 GTE control registers).
; -----------------------------------------------------------------------------
.org 0x80037EA0
GSAVE:
    lui t9,0x801F                      ; 80037EA0
    ori t9,t9,0xC900                   ; 80037EA4  [0x801FC900 VARS]
    .word 0x48480000                   ; 80037EA8  cfc2 t0,$0
    .word 0x48490800                   ; 80037EAC  cfc2 t1,$1
    sw t0,0x20(t9)                     ; 80037EB0  [0x801F0020]
    .word 0x48481000                   ; 80037EB4  cfc2 t0,$2
    sw t1,0x24(t9)                     ; 80037EB8  [0x801F0024]
    .word 0x48491800                   ; 80037EBC  cfc2 t1,$3
    sw t0,0x28(t9)                     ; 80037EC0  [0x801F0028]
    .word 0x48482000                   ; 80037EC4  cfc2 t0,$4
    sw t1,0x2C(t9)                     ; 80037EC8  [0x801F002C]
    .word 0x48492800                   ; 80037ECC  cfc2 t1,$5
    sw t0,0x30(t9)                     ; 80037ED0  [0x801F0030]
    .word 0x48483000                   ; 80037ED4  cfc2 t0,$6
    sw t1,0x34(t9)                     ; 80037ED8  [0x801F0034]
    .word 0x48493800                   ; 80037EDC  cfc2 t1,$7
    sw t0,0x38(t9)                     ; 80037EE0  [0x801F0038]
    .word 0x4848C000                   ; 80037EE4  cfc2 t0,$24
    sw t1,0x3C(t9)                     ; 80037EE8  [0x801F003C]
    .word 0x4849C800                   ; 80037EEC  cfc2 t1,$25
    sw t0,0x40(t9)                     ; 80037EF0  [0x801F0040]
    .word 0x4848D000                   ; 80037EF4  cfc2 t0,$26
    sw t1,0x44(t9)                     ; 80037EF8  [0x801F0044]
    nop                                ; 80037EFC
    sw t0,0x48(t9)                     ; 80037F00  [0x801F0048]
    j GCAM                             ; 80037F04
    nop                                ; 80037F08

; -----------------------------------------------------------------------------
; CAVE 0x800462E0-0x8004634B
;   1 unreferenced function. GRST (restore GTE control registers).
; -----------------------------------------------------------------------------
.org 0x800462E0
GRST:
    lui t9,0x801F                      ; 800462E0
    ori t9,t9,0xC900                   ; 800462E4  [0x801FC900 VARS]
    lw t0,0x20(t9)                     ; 800462E8  [0x801F0020]
    lw t1,0x24(t9)                     ; 800462EC  [0x801F0024]
    .word 0x48C80000                   ; 800462F0  ctc2 t0,$0
    lw t0,0x28(t9)                     ; 800462F4  [0x801F0028]
    .word 0x48C90800                   ; 800462F8  ctc2 t1,$1
    lw t1,0x2C(t9)                     ; 800462FC  [0x801F002C]
    .word 0x48C81000                   ; 80046300  ctc2 t0,$2
    lw t0,0x30(t9)                     ; 80046304  [0x801F0030]
    .word 0x48C91800                   ; 80046308  ctc2 t1,$3
    lw t1,0x34(t9)                     ; 8004630C  [0x801F0034]
    .word 0x48C82000                   ; 80046310  ctc2 t0,$4
    lw t0,0x38(t9)                     ; 80046314  [0x801F0038]
    .word 0x48C92800                   ; 80046318  ctc2 t1,$5
    lw t1,0x3C(t9)                     ; 8004631C  [0x801F003C]
    .word 0x48C83000                   ; 80046320  ctc2 t0,$6
    lw t0,0x40(t9)                     ; 80046324  [0x801F0040]
    .word 0x48C93800                   ; 80046328  ctc2 t1,$7
    lw t1,0x44(t9)                     ; 8004632C  [0x801F0044]
    .word 0x48C8C000                   ; 80046330  ctc2 t0,$24
    lw t0,0x48(t9)                     ; 80046334  [0x801F0048]
    .word 0x48C9C800                   ; 80046338  ctc2 t1,$25

.org 0x80046340
    .word 0x48C8D000                   ; 80046340  ctc2 t0,$26
    jr ra                              ; 80046344
    nop                                ; 80046348

; -----------------------------------------------------------------------------
; CAVE 0x8004A794-0x8004AA13
;   2 unreferenced functions. Split-code fragment.
; -----------------------------------------------------------------------------
.org 0x8004A794
SPL0:
    sltu t3,t1,t2                      ; 8004A794
    beq t3,zero,BS_OK                  ; 8004A798
    nop                                ; 8004A79C
BS_NO:
    jr ra                              ; 8004A7A0
    or v0,zero,zero                    ; 8004A7A4
BS_OK:
    lui t5,0x8000                      ; 8004A7A8
    lw t6,0x80(t5)                     ; 8004A7AC  [0x80000080]
    lw t7,0x84(t5)                     ; 8004A7B0  [0x80000084]
    lui t5,0x8020                      ; 8004A7B4
    lw t8,0x80(t5)                     ; 8004A7B8  [0x80200080]
    lw t9,0x84(t5)                     ; 8004A7BC  [0x80200084]
    andi t4,a0,0x4000                  ; 8004A7C0
    bne t6,t8,BS_BIG                   ; 8004A7C4
    nop                                ; 8004A7C8
    beq t7,t9,BS_SM                    ; 8004A7CC
    nop                                ; 8004A7D0
BS_BIG:
    lui t3,0x8020                      ; 8004A7D4
    beq t4,zero,BS_BB                  ; 8004A7D8
    nop                                ; 8004A7DC
    lui t3,0x8021                      ; 8004A7E0
BS_BB:
    sw t3,0x8(s0)                      ; 8004A7E4
    lui t5,0x1                         ; 8004A7E8
    addu t3,t3,t5                      ; 8004A7EC
    sw t3,0x4(s0)                      ; 8004A7F0
    jr ra                              ; 8004A7F4
    addiu v0,zero,0x1                  ; 8004A7F8
BS_SM:
    lui t3,0x801F                      ; 8004A7FC
    ori t3,t3,0x9800                   ; 8004A800  [0x801F9800 BUF0]
    andi t4,a0,0x4000                  ; 8004A804
    beq t4,zero,BS_S                   ; 8004A808
    nop                                ; 8004A80C
    lui t3,0x801F                      ; 8004A810
    ori t3,t3,0xB080                   ; 8004A814  [0x801FB080 BUF1]
BS_S:
    sw t3,0x8(s0)                      ; 8004A818
    addiu t3,t3,0x1880                 ; 8004A81C  [0x801F1880]
    sw t3,0x4(s0)                      ; 8004A820
    jr ra                              ; 8004A824
    addiu v0,zero,0x1                  ; 8004A828
INIT:
    addiu t0,zero,0x1                  ; 8004A82C
    sb t0,0x1(s0)                      ; 8004A830
    addiu t0,zero,0x7F                 ; 8004A834
    sb t0,0x4E(s0)                     ; 8004A838
    sb zero,0x4C(s0)                   ; 8004A83C
    sb zero,0x4D(s0)                   ; 8004A840
    sb zero,0x4F(s0)                   ; 8004A844
    lui t0,0x302                       ; 8004A848
    ori t0,t0,0x100                    ; 8004A84C  [0x03020100]
    sw t0,0x1F4(s0)                    ; 8004A850
    lui t0,0x5                         ; 8004A854
    ori t0,t0,0x704                    ; 8004A858  [0x00050704]
    jr ra                              ; 8004A85C
    sw t0,0x1F8(s0)                    ; 8004A860
INP:
    lui t0,0x8008                      ; 8004A864
    lhu t1,-0x723E(t0)                 ; 8004A868  [0x80078DC2 pad]
    lhu t2,0x2(s0)                     ; 8004A86C
    sh t1,0x2(s0)                      ; 8004A870
    nor t3,t2,zero                     ; 8004A874
    and t3,t1,t3                       ; 8004A878
    lbu t4,0x4C(s0)                    ; 8004A87C
    nop                                ; 8004A880
    beq t4,zero,I_CL                   ; 8004A884
    nop                                ; 8004A888
    andi t5,t3,0x210                   ; 8004A88C
    bne t5,zero,I_MC                   ; 8004A890
    andi t5,t1,0x104                   ; 8004A894
    xori t5,t5,0x104                   ; 8004A898
    bne t5,zero,I_M1                   ; 8004A89C
    andi t5,t2,0x104                   ; 8004A8A0
    xori t5,t5,0x104                   ; 8004A8A4
    beq t5,zero,I_M1                   ; 8004A8A8
    nop                                ; 8004A8AC
I_MC:
    jr ra                              ; 8004A8B0
    sb zero,0x4C(s0)                   ; 8004A8B4
I_M1:
    lbu t6,0x4D(s0)                    ; 8004A8B8
    andi t5,t3,0x1000                  ; 8004A8BC
    beq t5,zero,I_M2                   ; 8004A8C0

.org 0x8004A8C8
    addiu t6,t6,-0x1                   ; 8004A8C8
    bgez t6,I_MS                       ; 8004A8CC
    nop                                ; 8004A8D0
    j I_MS                             ; 8004A8D4
    addiu t6,zero,0x8                  ; 8004A8D8
I_M2:
    andi t5,t3,0x4000                  ; 8004A8DC
    beq t5,zero,I_M3                   ; 8004A8E0
    nop                                ; 8004A8E4
    addiu t6,t6,0x1                    ; 8004A8E8
    sltiu t5,t6,0x9                    ; 8004A8EC
    bne t5,zero,I_MS                   ; 8004A8F0
    nop                                ; 8004A8F4
    or t6,zero,zero                    ; 8004A8F8
I_MS:
    sb t6,0x4D(s0)                     ; 8004A8FC
I_M3:
    sltiu t5,t6,0x7                    ; 8004A900
    beq t5,zero,I_RAD                  ; 8004A904
    nop                                ; 8004A908
    andi t5,t3,0x40                    ; 8004A90C
    beq t5,zero,I_M4                   ; 8004A910
    nop                                ; 8004A914
    lbu t7,0x4E(s0)                    ; 8004A918
    addiu t8,zero,0x1                  ; 8004A91C
    sllv t8,t8,t6                      ; 8004A920
    xor t7,t7,t8                       ; 8004A924
    sb t7,0x4E(s0)                     ; 8004A928
I_M4:
    addu t9,s0,t6                      ; 8004A92C
    lbu t7,0x1F4(t9)                   ; 8004A930
    andi t5,t3,0x2000                  ; 8004A934
    beq t5,zero,I_M5                   ; 8004A938
    nop                                ; 8004A93C
    addiu t7,t7,0x1                    ; 8004A940
I_M5:
    andi t5,t3,0x8000                  ; 8004A944
    beq t5,zero,I_M6                   ; 8004A948
    nop                                ; 8004A94C
    addiu t7,t7,-0x1                   ; 8004A950
I_M6:
    andi t7,t7,0x7                     ; 8004A954
    jr ra                              ; 8004A958
    sb t7,0x1F4(t9)                    ; 8004A95C
I_RAD:
    andi t5,t3,0xA040                  ; 8004A960
    beq t5,zero,I_RX                   ; 8004A964
    addiu t5,zero,0x8                  ; 8004A968
    bne t6,t5,I_RC                     ; 8004A96C
    nop                                ; 8004A970
    lbu t5,0x4F(s0)                    ; 8004A974
    nop                                ; 8004A978
    xori t5,t5,0x1                     ; 8004A97C
    jr ra                              ; 8004A980
    sb t5,0x4F(s0)                     ; 8004A984
I_RX:
    jr ra                              ; 8004A988
    nop                                ; 8004A98C
I_CL:
    andi t5,t1,0x104                   ; 8004A990
    xori t5,t5,0x104                   ; 8004A994
    bne t5,zero,I_L3                   ; 8004A998
    andi t5,t2,0x104                   ; 8004A99C
    xori t5,t5,0x104                   ; 8004A9A0
    beq t5,zero,I_L3                   ; 8004A9A4
    addiu t6,zero,0x1                  ; 8004A9A8
    sb t6,0x4C(s0)                     ; 8004A9AC
    jr ra                              ; 8004A9B0
    sb t6,0x0(s0)                      ; 8004A9B4
I_L3:
    andi t5,t3,0x200                   ; 8004A9B8
    beq t5,zero,I_R3                   ; 8004A9BC
    nop                                ; 8004A9C0
I_TG:
    lbu t5,0x0(s0)                     ; 8004A9C4
    sw zero,0x114(s0)                  ; 8004A9C8
    xori t5,t5,0x1                     ; 8004A9CC
    jr ra                              ; 8004A9D0
    sb t5,0x0(s0)                      ; 8004A9D4
I_R3:
    andi t5,t3,0x400                   ; 8004A9D8
    beq t5,zero,I_RX                   ; 8004A9DC
    nop                                ; 8004A9E0
I_RC:
    lbu t5,0x1(s0)                     ; 8004A9E4
    nop                                ; 8004A9E8
    addiu t5,t5,0x1                    ; 8004A9EC
    sltiu t6,t5,0x3                    ; 8004A9F0
    bne t6,zero,I_RS                   ; 8004A9F4
    nop                                ; 8004A9F8
    or t5,zero,zero                    ; 8004A9FC
I_RS:
    jr ra                              ; 8004AA00
    sb t5,0x1(s0)                      ; 8004AA04
EMT:
    lui t0,0x8004                      ; 8004AA08
    ori t0,t0,0xC7EC                   ; 8004AA0C  [0x8004C7EC GsPrstTG3LFG]
    j SPL1                             ; 8004AA10

; -----------------------------------------------------------------------------
; CAVE 0x8004ACCC-0x8004AF53
;   2 unreferenced functions. Split-code fragment.
; -----------------------------------------------------------------------------
.org 0x8004ACCC
SPL1:
    sll t1,a0,1                        ; 8004ACCC
    addu t1,t0,t1                      ; 8004ACD0
    lhu t1,0x0(t1)                     ; 8004ACD4
    nop                                ; 8004ACD8
    addu t9,t0,t1                      ; 8004ACDC
    lbu t8,0x0(t9)                     ; 8004ACE0
    addiu t9,t9,0x1                    ; 8004ACE4
EM_P:
    beq t8,zero,EM_OK                  ; 8004ACE8
    nop                                ; 8004ACEC
    lbu t2,0x0(t9)                     ; 8004ACF0
    addiu t9,t9,0x1                    ; 8004ACF4
    lbu t0,0x0(t9)                     ; 8004ACF8
    lbu t3,0x1(t9)                     ; 8004ACFC
    addiu t9,t9,0x2                    ; 8004AD00
    addu t0,t0,a1                      ; 8004AD04
    addu t3,t3,a2                      ; 8004AD08
    sll t3,t3,16                       ; 8004AD0C
    andi t0,t0,0xFFFF                  ; 8004AD10
    or t6,t0,t3                        ; 8004AD14
    addiu t2,t2,-0x1                   ; 8004AD18
EM_V:
    lw t4,0x8(s0)                      ; 8004AD1C
    lw t5,0x4(s0)                      ; 8004AD20
    nop                                ; 8004AD24
    addiu t5,t5,-0x40                  ; 8004AD28
    sltu t1,t5,t4                      ; 8004AD2C
    bne t1,zero,EM_F                   ; 8004AD30
    nop                                ; 8004AD34
    lbu t0,0x0(t9)                     ; 8004AD38
    lbu t3,0x1(t9)                     ; 8004AD3C
    addiu t9,t9,0x2                    ; 8004AD40
    addu t0,t0,a1                      ; 8004AD44
    addu t3,t3,a2                      ; 8004AD48
    sll t3,t3,16                       ; 8004AD4C
    andi t0,t0,0xFFFF                  ; 8004AD50
    or t0,t0,t3                        ; 8004AD54
    lui t3,0x4000                      ; 8004AD58
    or t3,a3,t3                        ; 8004AD5C
    sw t3,0x4(t4)                      ; 8004AD60
    sw t6,0x8(t4)                      ; 8004AD64
    sw t0,0xC(t4)                      ; 8004AD68
    or t6,t0,zero                      ; 8004AD6C
    lw t5,0xC(s0)                      ; 8004AD70
    lui t7,0xFF                        ; 8004AD74
    ori t7,t7,0xFFFF                   ; 8004AD78  [0x00FFFFFF]
    lw t0,0x0(t5)                      ; 8004AD7C
    lui t1,0x300                       ; 8004AD80

.org 0x8004AD88
    and t3,t0,t7                       ; 8004AD88
    or t3,t3,t1                        ; 8004AD8C
    sw t3,0x0(t4)                      ; 8004AD90
    and t3,t4,t7                       ; 8004AD94
    lui t1,0xFF00                      ; 8004AD98
    and t0,t0,t1                       ; 8004AD9C
    or t0,t0,t3                        ; 8004ADA0
    sw t0,0x0(t5)                      ; 8004ADA4
    addiu t4,t4,0x10                   ; 8004ADA8
    sw t4,0x8(s0)                      ; 8004ADAC
    addiu t2,t2,-0x1                   ; 8004ADB0
    bne t2,zero,EM_V                   ; 8004ADB4
    nop                                ; 8004ADB8
    j EM_P                             ; 8004ADBC
    addiu t8,t8,-0x1                   ; 8004ADC0
EM_OK:
    jr ra                              ; 8004ADC4
    addiu v0,zero,0x1                  ; 8004ADC8
EM_F:
    jr ra                              ; 8004ADCC
    or v0,zero,zero                    ; 8004ADD0
TIL:
    lw t4,0x8(s0)                      ; 8004ADD4
    lw t5,0x4(s0)                      ; 8004ADD8
    nop                                ; 8004ADDC
    addiu t5,t5,-0x40                  ; 8004ADE0
    sltu t6,t5,t4                      ; 8004ADE4
    bne t6,zero,TL_X                   ; 8004ADE8
    nop                                ; 8004ADEC
    sw a3,0x4(t4)                      ; 8004ADF0
    andi t0,a0,0xFFFF                  ; 8004ADF4
    sll t1,a1,16                       ; 8004ADF8
    or t0,t0,t1                        ; 8004ADFC
    sw t0,0x8(t4)                      ; 8004AE00
    sw a2,0xC(t4)                      ; 8004AE04
    lw t5,0xC(s0)                      ; 8004AE08
    lui t7,0xFF                        ; 8004AE0C
    ori t7,t7,0xFFFF                   ; 8004AE10  [0x00FFFFFF]
    lw t0,0x0(t5)                      ; 8004AE14
    lui t1,0x300                       ; 8004AE18
    nop                                ; 8004AE1C
    and t3,t0,t7                       ; 8004AE20
    or t3,t3,t1                        ; 8004AE24
    sw t3,0x0(t4)                      ; 8004AE28
    and t3,t4,t7                       ; 8004AE2C
    lui t1,0xFF00                      ; 8004AE30
    and t0,t0,t1                       ; 8004AE34
    or t0,t0,t3                        ; 8004AE38
    sw t0,0x0(t5)                      ; 8004AE3C
    addiu t4,t4,0x10                   ; 8004AE40
    sw t4,0x8(s0)                      ; 8004AE44
TL_X:
    jr ra                              ; 8004AE48
    nop                                ; 8004AE4C
MENUD:
    addiu sp,sp,-0x28                  ; 8004AE50
    sw ra,0x24(sp)                     ; 8004AE54
    sw s1,0x10(sp)                     ; 8004AE58
    sw s2,0x14(sp)                     ; 8004AE5C
    sw s3,0x18(sp)                     ; 8004AE60
    or s1,zero,zero                    ; 8004AE64
MD_L:
    sll t0,s1,4                        ; 8004AE68
    addiu s2,t0,-0x6C                  ; 8004AE6C
    lbu t1,0x4D(s0)                    ; 8004AE70
    lui s3,0xC0                        ; 8004AE74
    ori s3,s3,0xC0C0                   ; 8004AE78  [0x00C0C0C0]
    bne t1,s1,MD_C                     ; 8004AE7C
    nop                                ; 8004AE80
    lui s3,0x0                         ; 8004AE84
    ori s3,s3,0xFFFF                   ; 8004AE88  [0x0000FFFF]
MD_C:
    or a0,s1,zero                      ; 8004AE8C
    addiu a1,zero,-0x8C                ; 8004AE90
    or a2,s2,zero                      ; 8004AE94
    jal EMT                            ; 8004AE98
    or a3,s3,zero                      ; 8004AE9C
    beq v0,zero,TR2                    ; 8004AEA0
    nop                                ; 8004AEA4
    lbu t1,0x4D(s0)                    ; 8004AEA8
    nop                                ; 8004AEAC
    bne t1,s1,MD_S                     ; 8004AEB0
    nop                                ; 8004AEB4
    addiu a0,zero,0x9                  ; 8004AEB8
    addiu a1,zero,-0x96                ; 8004AEBC
    or a2,s2,zero                      ; 8004AEC0
    jal EMT                            ; 8004AEC4
    or a3,s3,zero                      ; 8004AEC8
MD_S:
    sltiu t0,s1,0x7                    ; 8004AECC
    beq t0,zero,MD_R                   ; 8004AED0
    nop                                ; 8004AED4
    lbu t0,0x4E(s0)                    ; 8004AED8
    lui a3,0x50                        ; 8004AEDC
    ori a3,a3,0x5050                   ; 8004AEE0  [0x00505050]
    srlv t0,t0,s1                      ; 8004AEE4
    andi t0,t0,0x1                     ; 8004AEE8
    beq t0,zero,MD_W                   ; 8004AEEC

.org 0x8004AEF4
    addu t1,s0,s1                      ; 8004AEF4
    lbu t1,0x1F4(t1)                   ; 8004AEF8
    nop                                ; 8004AEFC
    sll t1,t1,2                        ; 8004AF00
    lui t2,0x8004                      ; 8004AF04
    ori t2,t2,0xB7E0                   ; 8004AF08  [0x8004B7E0 GsPrstG4LFG]
    addu t1,t1,t2                      ; 8004AF0C
    lw a3,0x0(t1)                      ; 8004AF10
    nop                                ; 8004AF14
MD_W:
    lui t0,0x6000                      ; 8004AF18
    or a3,a3,t0                        ; 8004AF1C
    addiu a0,zero,-0x36                ; 8004AF20
    addiu a1,s2,0x1                    ; 8004AF24
    lui a2,0xA                         ; 8004AF28
    ori a2,a2,0xA                      ; 8004AF2C  [0x000A000A]
    jal TIL                            ; 8004AF30
    nop                                ; 8004AF34
    j MD_N                             ; 8004AF38
    nop                                ; 8004AF3C
MD_R:
    addiu t0,zero,0x8                  ; 8004AF40
    j SPL2                             ; 8004AF44
    nop                                ; 8004AF48
TR2:
    j MD_X                             ; 8004AF4C
    nop                                ; 8004AF50

; -----------------------------------------------------------------------------
; CAVE 0x8004B1F8-0x8004B4C3
;   2 unreferenced functions. Split-code fragment.
; -----------------------------------------------------------------------------
.org 0x8004B1F8
SPL2:
    bne s1,t0,MD_RD                    ; 8004B1F8
    nop                                ; 8004B1FC
    lbu t0,0x4F(s0)                    ; 8004B200
    lui a3,0x50                        ; 8004B204
    ori a3,a3,0x5050                   ; 8004B208  [0x00505050]
    beq t0,zero,TR3                    ; 8004B20C
    nop                                ; 8004B210
    lui a3,0xE0                        ; 8004B214
    ori a3,a3,0xE0E0                   ; 8004B218  [0x00E0E0E0]
    j MD_W                             ; 8004B21C
    nop                                ; 8004B220
MD_RD:
    lbu a0,0x1(s0)                     ; 8004B224
    nop                                ; 8004B228
    addiu a0,a0,0xA                    ; 8004B22C
    addiu a1,zero,-0x35                ; 8004B230
    or a2,s2,zero                      ; 8004B234
    jal EMT                            ; 8004B238
    or a3,s3,zero                      ; 8004B23C
MD_N:
    addiu s1,s1,0x1                    ; 8004B240
    sltiu t0,s1,0x9                    ; 8004B244
    bne t0,zero,TR4                    ; 8004B248
    nop                                ; 8004B24C
    addiu a0,zero,-0x9E                ; 8004B250
    addiu a1,zero,-0x71                ; 8004B254
    lui a2,0x96                        ; 8004B258
    ori a2,a2,0x7A                     ; 8004B25C  [0x0096007A]
    lui a3,0x6030                      ; 8004B260
    ori a3,a3,0x1810                   ; 8004B264  [0x60301810]
    jal TIL                            ; 8004B268
    nop                                ; 8004B26C
MD_X:
    lw ra,0x24(sp)                     ; 8004B270
    lw s1,0x10(sp)                     ; 8004B274
    lw s2,0x14(sp)                     ; 8004B278
    lw s3,0x18(sp)                     ; 8004B27C
    jr ra                              ; 8004B280
    addiu sp,sp,0x28                   ; 8004B284
FILLP:
    lbu t0,0x4F(s0)                    ; 8004B288
    nop                                ; 8004B28C
    beq t0,zero,FP_X                   ; 8004B290
    nop                                ; 8004B294
    lw t4,0x8(s0)                      ; 8004B298
    lw t5,0x4(s0)                      ; 8004B29C

.org 0x8004B2A4
    addiu t5,t5,-0x40                  ; 8004B2A4
    sltu t6,t5,t4                      ; 8004B2A8
    bne t6,zero,FP_X                   ; 8004B2AC
    nop                                ; 8004B2B0
    lw t8,0x58(s0)                     ; 8004B2B4
    lui t7,0xFE                        ; 8004B2B8
    ori t7,t7,0xFEFE                   ; 8004B2BC  [0x00FEFEFE]
    and t8,t8,t7                       ; 8004B2C0
    srl t8,t8,1                        ; 8004B2C4
    addiu t0,zero,0x4                  ; 8004B2C8
    beq s2,t0,FP_Q                     ; 8004B2CC
    nop                                ; 8004B2D0
    lui t3,0x2200                      ; 8004B2D4
    or t3,t8,t3                        ; 8004B2D8
    sw t3,0x4(t4)                      ; 8004B2DC
    lw t0,0x160(s0)                    ; 8004B2E0
    lw t1,0x164(s0)                    ; 8004B2E4
    lw t2,0x168(s0)                    ; 8004B2E8
    sw t0,0x8(t4)                      ; 8004B2EC
    sw t1,0xC(t4)                      ; 8004B2F0
    sw t2,0x10(t4)                     ; 8004B2F4
    addiu t9,zero,0x4                  ; 8004B2F8
    j FP_L                             ; 8004B2FC
    addiu t3,t4,0x14                   ; 8004B300
FP_Q:
    lui t3,0x2A00                      ; 8004B304
    or t3,t8,t3                        ; 8004B308
    sw t3,0x4(t4)                      ; 8004B30C
    lw t0,0x160(s0)                    ; 8004B310
    lw t1,0x164(s0)                    ; 8004B314
    lw t2,0x16C(s0)                    ; 8004B318
    lw t6,0x168(s0)                    ; 8004B31C
    sw t0,0x8(t4)                      ; 8004B320
    sw t1,0xC(t4)                      ; 8004B324
    sw t2,0x10(t4)                     ; 8004B328
    sw t6,0x14(t4)                     ; 8004B32C
    addiu t9,zero,0x5                  ; 8004B330
    addiu t3,t4,0x18                   ; 8004B334
FP_L:
    lw t5,0xC(s0)                      ; 8004B338
    lui t7,0xFF                        ; 8004B33C
    ori t7,t7,0xFFFF                   ; 8004B340  [0x00FFFFFF]
    lw t0,0x0(t5)                      ; 8004B344
    sll t1,t9,24                       ; 8004B348

.org 0x8004B350
    and t2,t0,t7                       ; 8004B350
    or t2,t2,t1                        ; 8004B354
    sw t2,0x0(t4)                      ; 8004B358
    and t2,t4,t7                       ; 8004B35C
    lui t1,0xFF00                      ; 8004B360
    and t0,t0,t1                       ; 8004B364
    or t0,t0,t2                        ; 8004B368
    sw t0,0x0(t5)                      ; 8004B36C
    sw t3,0x8(s0)                      ; 8004B370
FP_X:
    j P_RET1                           ; 8004B374

.org 0x8004B37C
PADF:
    addiu sp,sp,-0x18                  ; 8004B37C
    sw ra,0x14(sp)                     ; 8004B380
    sw a0,0x10(sp)                     ; 8004B384
    jal 0x80018E9C                     ; 8004B388
    nop                                ; 8004B38C
    lw a0,0x10(sp)                     ; 8004B390
    lui t9,0x801F                      ; 8004B394
    ori t9,t9,0xC900                   ; 8004B398  [0x801FC900 VARS]
    lbu t0,0x4C(t9)                    ; 8004B39C  [0x801F004C]
    nop                                ; 8004B3A0
    beq t0,zero,PF_X                   ; 8004B3A4
    nop                                ; 8004B3A8
    sh zero,0x32(a0)                   ; 8004B3AC
    sh zero,0x3A(a0)                   ; 8004B3B0
PF_X:
    lw ra,0x14(sp)                     ; 8004B3B4
    nop                                ; 8004B3B8
    jr ra                              ; 8004B3BC
    addiu sp,sp,0x18                   ; 8004B3C0
HINS:
    lui t0,0x8013                      ; 8004B3C4
    ori t0,t0,0x5888                   ; 8004B3C8  [0x80135888 overlay: segment vs box test]
    lw t1,0x0(t0)                      ; 8004B3CC  [0x80130000]
    lui t2,0x27BD                      ; 8004B3D0
    ori t2,t2,0xFFB0                   ; 8004B3D4  [0x27BDFFB0]
    bne t1,t2,HI_2                     ; 8004B3D8
    nop                                ; 8004B3DC
    lw t1,0x4(t0)                      ; 8004B3E0  [0x80130004]
    lui t2,0xAFB3                      ; 8004B3E4
    ori t2,t2,0x3C                     ; 8004B3E8  [0xAFB3003C]
    bne t1,t2,HI_2                     ; 8004B3EC
    nop                                ; 8004B3F0
    lui t1,0x801                       ; 8004B3F4
    ori t1,t1,0x3381                   ; 8004B3F8  [0x08013381]
    sw t1,0x0(t0)                      ; 8004B3FC  [0x80130000]
    sw zero,0x4(t0)                    ; 8004B400  [0x80130004]
    addiu t3,zero,0x1                  ; 8004B404
    sb t3,0x404(s0)                    ; 8004B408
HI_2:
    lui t0,0x8012                      ; 8004B40C
    ori t0,t0,0xD664                   ; 8004B410  [0x8012D664 overlay: sphere test]
    lw t1,0x0(t0)                      ; 8004B414  [0x80120000]
    lui t2,0x27BD                      ; 8004B418
    ori t2,t2,0xFFD0                   ; 8004B41C  [0x27BDFFD0]
    bne t1,t2,HI_F                     ; 8004B420
    nop                                ; 8004B424
    lw t1,0x4(t0)                      ; 8004B428  [0x80120004]
    lui t2,0xAFB1                      ; 8004B42C
    ori t2,t2,0x24                     ; 8004B430  [0xAFB10024]
    bne t1,t2,HI_F                     ; 8004B434

.org 0x8004B43C
    lui t1,0x801                       ; 8004B43C
    ori t1,t1,0x33B4                   ; 8004B440  [0x080133B4]
    sw t1,0x0(t0)                      ; 8004B444
    sw zero,0x4(t0)                    ; 8004B448
    addiu t3,zero,0x1                  ; 8004B44C
    sb t3,0x404(s0)                    ; 8004B450
HI_F:
    lbu t3,0x404(s0)                   ; 8004B454
    nop                                ; 8004B458
    beq t3,zero,HI_X                   ; 8004B45C
    nop                                ; 8004B460
    sb zero,0x404(s0)                  ; 8004B464
    addiu t1,zero,0x44                 ; 8004B468
    j 0x800000A0                       ; 8004B46C
    nop                                ; 8004B470
HI_X:
    jr ra                              ; 8004B474
    nop                                ; 8004B478
HIT:
    addiu sp,sp,-0x20                  ; 8004B47C
    sw ra,0x1C(sp)                     ; 8004B480
    sw s1,0x10(sp)                     ; 8004B484
    sw s2,0x14(sp)                     ; 8004B488
    lui s1,0x8012                      ; 8004B48C
    ori s1,s1,0x70A8                   ; 8004B490  [0x801270A8 sword base point]
    lh t0,0x0(s1)                      ; 8004B494  [0x80120000]
    addiu t1,zero,0x7FFF               ; 8004B498
    beq t0,t1,TR5                      ; 8004B49C
    nop                                ; 8004B4A0
    lh t2,0x2(s1)                      ; 8004B4A4  [0x80120002]
    j SPL3                             ; 8004B4A8
    nop                                ; 8004B4AC
TR3:
    j MD_W                             ; 8004B4B0
    nop                                ; 8004B4B4
TR4:
    j MD_L                             ; 8004B4B8
    nop                                ; 8004B4BC
TR5:
    j H_OLD                            ; 8004B4C0

; -----------------------------------------------------------------------------
; DATA 0x8004B7E0-0x8004B7FF: palette
;   8 RGB words: green, light blue, red, magenta, yellow, orange, white, cyan. (Start of an unreferenced function; the rest up to 0x8004BACC is unused.)
; -----------------------------------------------------------------------------
.org 0x8004B7E0
PAL:
    .word 0x0000FF00                   ; 8004B7E0
    .word 0x00FFA000                   ; 8004B7E4
    .word 0x004040FF                   ; 8004B7E8
    .word 0x00FF00FF                   ; 8004B7EC
    .word 0x0000FFFF                   ; 8004B7F0
    .word 0x000080FF                   ; 8004B7F4
    .word 0x00FFFFFF                   ; 8004B7F8
    .word 0x00FFFF00                   ; 8004B7FC

; -----------------------------------------------------------------------------
; CAVE 0x8004BD38-0x8004BFBB
;   2 unreferenced functions. Split-code fragment.
; -----------------------------------------------------------------------------
.org 0x8004BD38
SPL3:
    lh t3,0x4(s1)                      ; 8004BD38
    sh t0,0x640(s0)                    ; 8004BD3C
    sh t2,0x642(s0)                    ; 8004BD40
    sh t3,0x644(s0)                    ; 8004BD44
    sh t1,0x0(s1)                      ; 8004BD48
    lui t3,0x8012                      ; 8004BD4C
    ori t3,t3,0x6AF0                   ; 8004BD50  [0x80126AF0 sword points]
    addiu t4,s0,0x648                  ; 8004BD54
    addiu t2,zero,0x6                  ; 8004BD58
H_C1:
    lw t5,0x0(t3)                      ; 8004BD5C  [0x80120000]
    addiu t3,t3,0x4                    ; 8004BD60  [0x80120004]
    sw t5,0x0(t4)                      ; 8004BD64
    addiu t2,t2,-0x1                   ; 8004BD68
    bne t2,zero,H_C1                   ; 8004BD6C
    addiu t4,t4,0x4                    ; 8004BD70
    addiu t0,zero,0x3                  ; 8004BD74
    sb t0,0x405(s0)                    ; 8004BD78
H_OLD:
    lbu t0,0x405(s0)                   ; 8004BD7C
    nop                                ; 8004BD80
    beq t0,zero,H_EN                   ; 8004BD84
    addiu t0,t0,-0x1                   ; 8004BD88
    sb t0,0x405(s0)                    ; 8004BD8C
    lbu t0,0x4E(s0)                    ; 8004BD90

.org 0x8004BD98
    andi t1,t0,0x20                    ; 8004BD98
    beq t1,zero,H_EN                   ; 8004BD9C
    nop                                ; 8004BDA0
    lbu t1,0x1F9(s0)                   ; 8004BDA4
    nop                                ; 8004BDA8
    sll t1,t1,2                        ; 8004BDAC
    lui t2,0x8004                      ; 8004BDB0
    ori t2,t2,0xB7E0                   ; 8004BDB4  [0x8004B7E0 GsPrstG4LFG]
    addu t1,t1,t2                      ; 8004BDB8
    lw t1,0x0(t1)                      ; 8004BDBC
    nop                                ; 8004BDC0
    sw t1,0x58(s0)                     ; 8004BDC4
    addiu s2,s0,0x648                  ; 8004BDC8
    addiu s1,zero,0x3                  ; 8004BDCC
H_SL:
    lh t0,0x6(s2)                      ; 8004BDD0
    nop                                ; 8004BDD4
    bne t0,zero,H_SN                   ; 8004BDD8

.org 0x8004BDE0
    lh t0,0x640(s0)                    ; 8004BDE0
    lh t2,0x642(s0)                    ; 8004BDE4
    lh t3,0x644(s0)                    ; 8004BDE8
    sh t0,0x660(s0)                    ; 8004BDEC
    sh t2,0x662(s0)                    ; 8004BDF0
    sh t3,0x664(s0)                    ; 8004BDF4
    lh t0,0x0(s2)                      ; 8004BDF8
    lh t2,0x2(s2)                      ; 8004BDFC
    lh t3,0x4(s2)                      ; 8004BE00
    sh t0,0x666(s0)                    ; 8004BE04
    sh t2,0x668(s0)                    ; 8004BE08
    sh t3,0x66A(s0)                    ; 8004BE0C
    jal SEG                            ; 8004BE10
    addiu a1,s0,0x65A                  ; 8004BE14
    lh a0,0x0(s2)                      ; 8004BE18
    lh a1,0x2(s2)                      ; 8004BE1C
    lh a2,0x4(s2)                      ; 8004BE20
    jal 0x8004BF40                     ; 8004BE24
    addiu a3,zero,0x8                  ; 8004BE28
H_SN:
    addiu s1,s1,-0x1                   ; 8004BE2C
    bne s1,zero,H_SL                   ; 8004BE30
    addiu s2,s2,0x8                    ; 8004BE34
H_EN:
    lw t0,0x400(s0)                    ; 8004BE38
    nop                                ; 8004BE3C
    beq t0,zero,H_E1                   ; 8004BE40
    nop                                ; 8004BE44
    sltiu t1,t0,0x11                   ; 8004BE48
    bne t1,zero,H_CP                   ; 8004BE4C
    nop                                ; 8004BE50
    addiu t0,zero,0x10                 ; 8004BE54
H_CP:
    sw t0,0x408(s0)                    ; 8004BE58
    sw zero,0x400(s0)                  ; 8004BE5C
    addiu t1,zero,0x3                  ; 8004BE60
    sb t1,0x406(s0)                    ; 8004BE64
    sll t2,t0,2                        ; 8004BE68
    addiu t3,s0,0x440                  ; 8004BE6C
    addiu t4,s0,0x540                  ; 8004BE70
H_CL:
    lw t5,0x0(t3)                      ; 8004BE74
    addiu t3,t3,0x4                    ; 8004BE78
    sw t5,0x0(t4)                      ; 8004BE7C
    addiu t2,t2,-0x1                   ; 8004BE80
    bne t2,zero,H_CL                   ; 8004BE84
    addiu t4,t4,0x4                    ; 8004BE88
H_E1:
    lbu t0,0x406(s0)                   ; 8004BE8C
    nop                                ; 8004BE90
    beq t0,zero,H_X                    ; 8004BE94
    addiu t0,t0,-0x1                   ; 8004BE98
    sb t0,0x406(s0)                    ; 8004BE9C
    lbu t0,0x4E(s0)                    ; 8004BEA0
    nop                                ; 8004BEA4
    andi t1,t0,0x40                    ; 8004BEA8
    beq t1,zero,H_X                    ; 8004BEAC
    nop                                ; 8004BEB0
    lbu t1,0x1FA(s0)                   ; 8004BEB4
    nop                                ; 8004BEB8
    sll t1,t1,2                        ; 8004BEBC
    lui t2,0x8004                      ; 8004BEC0
    ori t2,t2,0xB7E0                   ; 8004BEC4  [0x8004B7E0 GsPrstG4LFG]
    addu t1,t1,t2                      ; 8004BEC8
    lw t1,0x0(t1)                      ; 8004BECC
    nop                                ; 8004BED0
    sw t1,0x58(s0)                     ; 8004BED4
    lw s1,0x408(s0)                    ; 8004BED8
    addiu s2,s0,0x540                  ; 8004BEDC
H_EL:
    beq s1,zero,H_X                    ; 8004BEE0
    nop                                ; 8004BEE4
    lh t0,0x0(s2)                      ; 8004BEE8
    nop                                ; 8004BEEC
    bne t0,zero,H_EC                   ; 8004BEF0
    nop                                ; 8004BEF4
    jal SEG                            ; 8004BEF8
    addiu a1,s2,-0x2                   ; 8004BEFC
    j H_EN2                            ; 8004BF00
    nop                                ; 8004BF04
H_EC:
    lh a0,0x4(s2)                      ; 8004BF08
    lh a1,0x6(s2)                      ; 8004BF0C
    lh a2,0x8(s2)                      ; 8004BF10
    lh a3,0xA(s2)                      ; 8004BF14
    jal 0x8004BF40                     ; 8004BF18
    nop                                ; 8004BF1C
H_EN2:
    addiu s1,s1,-0x1                   ; 8004BF20
    j H_EL                             ; 8004BF24
    addiu s2,s2,0x10                   ; 8004BF28
H_X:
    lw ra,0x1C(sp)                     ; 8004BF2C
    lw s1,0x10(sp)                     ; 8004BF30
    lw s2,0x14(sp)                     ; 8004BF34
    jr ra                              ; 8004BF38
    addiu sp,sp,0x20                   ; 8004BF3C

.org 0x8004BF44
    subu t0,a0,a3                      ; 8004BF44
    addu t1,a0,a3                      ; 8004BF48
    sh t0,0x414(s0)                    ; 8004BF4C
    sh t1,0x416(s0)                    ; 8004BF50
    subu t0,a1,a3                      ; 8004BF54
    addu t1,a1,a3                      ; 8004BF58
    sh t0,0x418(s0)                    ; 8004BF5C
    sh t1,0x41A(s0)                    ; 8004BF60
    subu t0,a2,a3                      ; 8004BF64
    addu t1,a2,a3                      ; 8004BF68
    sh t0,0x41C(s0)                    ; 8004BF6C
    sh t1,0x41E(s0)                    ; 8004BF70
    j BOX                              ; 8004BF74
    addiu a0,s0,0x410                  ; 8004BF78
HCHK:
    lui t0,0x8020                      ; 8004BF7C
    sltu t1,a0,t0                      ; 8004BF80
    beq t1,zero,TR6                    ; 8004BF84
    lhu t3,0x4(a0)                     ; 8004BF88
    lhu t4,0x6(a0)                     ; 8004BF8C
    addiu t3,t3,-0x1                   ; 8004BF90
    sltiu t3,t3,0x200                  ; 8004BF94
    beq t3,zero,TR7                    ; 8004BF98
    addiu t4,t4,-0x1                   ; 8004BF9C
    sltiu t4,t4,0x200                  ; 8004BFA0
    j SPL4                             ; 8004BFA4
    nop                                ; 8004BFA8
TR6:
    j HC_BAD                           ; 8004BFAC
    nop                                ; 8004BFB0
TR7:
    j HC_BAD                           ; 8004BFB4
    nop                                ; 8004BFB8

; -----------------------------------------------------------------------------
; CAVE 0x8004C2A0-0x8004C2E3
;   1 unreferenced function. Split-code fragment.
; -----------------------------------------------------------------------------
.org 0x8004C2A0
SPL4:
    beq t4,zero,HC_BAD                 ; 8004C2A0
    or t5,a0,zero                      ; 8004C2A4
    addiu t6,a0,0x8                    ; 8004C2A8
    addiu t7,a0,0x20                   ; 8004C2AC
HC_L:
    lw t3,0x0(t6)                      ; 8004C2B0
    addiu t6,t6,0x4                    ; 8004C2B4
    sltu t1,t3,t5                      ; 8004C2B8
    bne t1,zero,HC_BAD                 ; 8004C2BC
    sltu t1,t3,t0                      ; 8004C2C0
    beq t1,zero,HC_BAD                 ; 8004C2C4
    or t5,t3,zero                      ; 8004C2C8
    bne t6,t7,HC_L                     ; 8004C2CC
    nop                                ; 8004C2D0
    jr ra                              ; 8004C2D4
    addiu v0,zero,0x1                  ; 8004C2D8
HC_BAD:
    jr ra                              ; 8004C2DC
    or v0,zero,zero                    ; 8004C2E0

; -----------------------------------------------------------------------------
; DATA 0x8004C7EC-0x8004CAD3: menu label glyphs
;   u16 offsets + polyline glyph streams for FLOORS, WALLS, CEILINGS, OBJECTS, MUSASHI, SWORD, ATTACKS, RADIUS, FILL, ">", 1, 2, 3.
; -----------------------------------------------------------------------------
.org 0x8004C7EC
LBL:
    .word 0x005E001A                   ; 8004C7EC
    .word 0x00F30093                   ; 8004C7F0
    .word 0x01AB0150                   ; 8004C7F4
    .word 0x023E01EB                   ; 8004C7F8
    .word 0x02B8028E                   ; 8004C7FC
    .word 0x02C802C0                   ; 8004C800
    .word 0x030702D6                   ; 8004C804
    .word 0x00000008                   ; 8004C808
    .word 0x00020C00                   ; 8004C80C
    .word 0x03060606                   ; 8004C810
    .word 0x0C0A000A                   ; 8004C814
    .word 0x14050C12                   ; 8004C818
    .word 0x1C001C00                   ; 8004C81C
    .word 0x140C140C                   ; 8004C820
    .word 0x001E0500                   ; 8004C824
    .word 0x0C260026                   ; 8004C828
    .word 0x001E0C1E                   ; 8004C82C
    .word 0x280C2806                   ; 8004C830
    .word 0x30003000                   ; 8004C834  ".0.0"
    .word 0x30062806                   ; 8004C838
    .word 0x003A060C                   ; 8004C83C
    .word 0x06320032                   ; 8004C840
    .word 0x0C3A063A                   ; 8004C844
    .word 0x05060C32                   ; 8004C848
    .word 0x0C000000                   ; 8004C84C
    .word 0x0C080604                   ; 8004C850
    .word 0x0A040008                   ; 8004C854
    .word 0x12000A0C                   ; 8004C858
    .word 0x020C1200                   ; 8004C85C
    .word 0x0612060A                   ; 8004C860
    .word 0x14001403                   ; 8004C864
    .word 0x030C1C0C                   ; 8004C868
    .word 0x0C1E001E                   ; 8004C86C
    .word 0x30060C26                   ; 8004C870
    .word 0x28002800                   ; 8004C874  ".(.("
    .word 0x30063006                   ; 8004C878
    .word 0x0D0C280C                   ; 8004C87C
    .word 0x00000804                   ; 8004C880
    .word 0x080C0000                   ; 8004C884
    .word 0x0012040C                   ; 8004C888
    .word 0x0C0A000A                   ; 8004C88C
    .word 0x0A020C12                   ; 8004C890
    .word 0x02061006                   ; 8004C894
    .word 0x0C180018                   ; 8004C898
    .word 0x1A001602                   ; 8004C89C
    .word 0x0C160200                   ; 8004C8A0
    .word 0x1E030C1A                   ; 8004C8A4
    .word 0x260C1E00                   ; 8004C8A8
    .word 0x002C020C                   ; 8004C8AC
    .word 0x2A020C2C                   ; 8004C8B0
    .word 0x02002E00                   ; 8004C8B4
    .word 0x0C2E0C2A                   ; 8004C8B8
    .word 0x320C3204                   ; 8004C8BC
    .word 0x3A0C3A00                   ; 8004C8C0
    .word 0x00440600                   ; 8004C8C4
    .word 0x0C3C003C                   ; 8004C8C8
    .word 0x06440C44                   ; 8004C8CC
    .word 0x4E060640                   ; 8004C8D0
    .word 0x46004600                   ; 8004C8D4  ".F.F"
    .word 0x4E064E06                   ; 8004C8D8
    .word 0x0A0C460C                   ; 8004C8DC
    .word 0x08000005                   ; 8004C8E0
    .word 0x000C0800                   ; 8004C8E4
    .word 0x0A00000C                   ; 8004C8E8
    .word 0x0010000A                   ; 8004C8EC
    .word 0x04120212                   ; 8004C8F0
    .word 0x08120610                   ; 8004C8F4
    .word 0x0C100A12                   ; 8004C8F8
    .word 0x000A0C0A                   ; 8004C8FC
    .word 0x10060A02                   ; 8004C900
    .word 0x001C0406                   ; 8004C904
    .word 0x0C140C1C                   ; 8004C908
    .word 0x26040814                   ; 8004C90C
    .word 0x1E001E00                   ; 8004C910
    .word 0x020C260C                   ; 8004C914
    .word 0x0624061E                   ; 8004C918
    .word 0x28003004                   ; 8004C91C
    .word 0x300C2800                   ; 8004C920
    .word 0x0032020C                   ; 8004C924
    .word 0x3602003A                   ; 8004C928
    .word 0x060C3600                   ; 8004C92C
    .word 0x003C0044                   ; 8004C930  "D.<."
    .word 0x0644063C                   ; 8004C934
    .word 0x0C3C0C44                   ; 8004C938
    .word 0x0C00050C                   ; 8004C93C
    .word 0x06040000                   ; 8004C940
    .word 0x0C080008                   ; 8004C944
    .word 0x0A000A04                   ; 8004C948
    .word 0x120C120C                   ; 8004C94C
    .word 0x001C0600                   ; 8004C950
    .word 0x06140014                   ; 8004C954
    .word 0x0C1C061C                   ; 8004C958
    .word 0x1E040C14                   ; 8004C95C
    .word 0x26001E0C                   ; 8004C960
    .word 0x020C2600                   ; 8004C964
    .word 0x0626061E                   ; 8004C968
    .word 0x28003006                   ; 8004C96C
    .word 0x30062800                   ; 8004C970
    .word 0x280C3006                   ; 8004C974
    .word 0x0032020C                   ; 8004C978
    .word 0x3A020C32                   ; 8004C97C
    .word 0x020C3A00                   ; 8004C980
    .word 0x063A0632                   ; 8004C984
    .word 0x40004002                   ; 8004C988
    .word 0x003E020C                   ; 8004C98C
    .word 0x3E020042                   ; 8004C990
    .word 0x050C420C                   ; 8004C994
    .word 0x00000806                   ; 8004C998
    .word 0x08060000                   ; 8004C99C
    .word 0x000C0806                   ; 8004C9A0
    .word 0x000A050C                   ; 8004C9A4
    .word 0x060E0C0A                   ; 8004C9A8
    .word 0x00120C12                   ; 8004C9AC
    .word 0x1C001405                   ; 8004C9B0
    .word 0x140C1C00                   ; 8004C9B4
    .word 0x0600140C                   ; 8004C9B8
    .word 0x001E0C1E                   ; 8004C9BC
    .word 0x06260026                   ; 8004C9C0
    .word 0x0C26061E                   ; 8004C9C4
    .word 0x2E002807                   ; 8004C9C8
    .word 0x30023000                   ; 8004C9CC
    .word 0x280C2E0A                   ; 8004C9D0
    .word 0x0C00280C                   ; 8004C9D4
    .word 0x000C0004                   ; 8004C9D8
    .word 0x08000800                   ; 8004C9DC
    .word 0x0600020C                   ; 8004C9E0
    .word 0x0A020608                   ; 8004C9E4
    .word 0x02001200                   ; 8004C9E8
    .word 0x0C0E000E                   ; 8004C9EC
    .word 0x1C001402                   ; 8004C9F0
    .word 0x00180200                   ; 8004C9F4
    .word 0x1E040C18                   ; 8004C9F8
    .word 0x26001E0C                   ; 8004C9FC
    .word 0x020C2600                   ; 8004CA00
    .word 0x0626061E                   ; 8004CA04
    .word 0x28003004                   ; 8004CA08
    .word 0x300C2800                   ; 8004CA0C
    .word 0x0032020C                   ; 8004CA10
    .word 0x3A030C32                   ; 8004CA14
    .word 0x3A063200                   ; 8004CA18
    .word 0x0044060C                   ; 8004CA1C
    .word 0x063C003C                   ; 8004CA20
    .word 0x0C440644                   ; 8004CA24
    .word 0x06090C3C                   ; 8004CA28
    .word 0x00000C00                   ; 8004CA2C
    .word 0x06080008                   ; 8004CA30
    .word 0x0C080600                   ; 8004CA34
    .word 0x0A0C0A04                   ; 8004CA38
    .word 0x12001200                   ; 8004CA3C
    .word 0x060A020C                   ; 8004CA40
    .word 0x14070612                   ; 8004CA44
    .word 0x1C001A00                   ; 8004CA48
    .word 0x1A0A1C02                   ; 8004CA4C
    .word 0x140C140C                   ; 8004CA50
    .word 0x00220200                   ; 8004CA54
    .word 0x20020C22                   ; 8004CA58
    .word 0x02002400                   ; 8004CA5C
    .word 0x0C240C20                   ; 8004CA60
    .word 0x28002804                   ; 8004CA64
    .word 0x300C300C                   ; 8004CA68
    .word 0x003A0600                   ; 8004CA6C
    .word 0x06320032                   ; 8004CA70
    .word 0x0C3A063A                   ; 8004CA74
    .word 0x03070C32                   ; 8004CA78
    .word 0x00000008                   ; 8004CA7C
    .word 0x00020C00                   ; 8004CA80
    .word 0x02060606                   ; 8004CA84
    .word 0x0C0E000E                   ; 8004CA88
    .word 0x10000C02                   ; 8004CA8C
    .word 0x0C0C0200                   ; 8004CA90
    .word 0x14030C10                   ; 8004CA94
    .word 0x1C0C1400                   ; 8004CA98
    .word 0x001E030C                   ; 8004CA9C
    .word 0x0C260C1E                   ; 8004CAA0
    .word 0x00000301                   ; 8004CAA4
    .word 0x0C000608                   ; 8004CAA8
    .word 0x02020301                   ; 8004CAAC
    .word 0x0C040004                   ; 8004CAB0
    .word 0x00000601                   ; 8004CAB4
    .word 0x06080008                   ; 8004CAB8
    .word 0x0C000600                   ; 8004CABC
    .word 0x04020C08                   ; 8004CAC0
    .word 0x00080000                   ; 8004CAC4
    .word 0x0C000C08                   ; 8004CAC8
    .word 0x08060002                   ; 8004CACC
    .word 0x00000006                   ; 8004CAD0

; -----------------------------------------------------------------------------
; CAVE 0x8004CE04-0x8004CF2F
;   1 unreferenced function. HK1/HK2: targets of the runtime overlay hooks that HINS writes into 0x80135888 and 0x8012D664.
; -----------------------------------------------------------------------------
.org 0x8004CE04
HK1:
    addiu sp,sp,-0x50                  ; 8004CE04
    sw s3,0x3C(sp)                     ; 8004CE08
    lui t0,0x8012                      ; 8004CE0C
    lw t0,0x6B78(t0)                   ; 8004CE10  [0x80126B78 player model]
    nop                                ; 8004CE14
    bne a0,t0,HK1X                     ; 8004CE18
    nop                                ; 8004CE1C
    lui t1,0x801F                      ; 8004CE20
    ori t1,t1,0xC900                   ; 8004CE24  [0x801FC900 VARS]
    lw t2,0x400(t1)                    ; 8004CE28  [0x801F0400]
    nop                                ; 8004CE2C
    sltiu t3,t2,0x10                   ; 8004CE30
    beq t3,zero,HK1X                   ; 8004CE34
    sll t3,t2,4                        ; 8004CE38
    addu t3,t3,t1                      ; 8004CE3C
    sh zero,0x440(t3)                  ; 8004CE40
    lh t4,0x0(a2)                      ; 8004CE44
    lh t5,0x2(a2)                      ; 8004CE48
    lh t6,0x4(a2)                      ; 8004CE4C
    sh t4,0x444(t3)                    ; 8004CE50
    sh t5,0x446(t3)                    ; 8004CE54
    sh t6,0x448(t3)                    ; 8004CE58
    lh t4,0x0(a3)                      ; 8004CE5C
    lh t5,0x2(a3)                      ; 8004CE60
    lh t6,0x4(a3)                      ; 8004CE64
    sh t4,0x44A(t3)                    ; 8004CE68
    sh t5,0x44C(t3)                    ; 8004CE6C
    sh t6,0x44E(t3)                    ; 8004CE70
    lh t7,0x444(t3)                    ; 8004CE74
    nop                                ; 8004CE78
    subu t7,t4,t7                      ; 8004CE7C
    addiu t7,t7,0x400                  ; 8004CE80
    sltiu t7,t7,0x800                  ; 8004CE84
    beq t7,zero,HK1X                   ; 8004CE88
    lh t7,0x446(t3)                    ; 8004CE8C
    nop                                ; 8004CE90
    subu t7,t5,t7                      ; 8004CE94
    addiu t7,t7,0x400                  ; 8004CE98
    sltiu t7,t7,0x800                  ; 8004CE9C
    beq t7,zero,HK1X                   ; 8004CEA0
    lh t7,0x448(t3)                    ; 8004CEA4
    nop                                ; 8004CEA8
    subu t7,t6,t7                      ; 8004CEAC
    addiu t7,t7,0x400                  ; 8004CEB0
    sltiu t7,t7,0x800                  ; 8004CEB4
    beq t7,zero,HK1X                   ; 8004CEB8
    nop                                ; 8004CEBC
    addiu t2,t2,0x1                    ; 8004CEC0
    sw t2,0x400(t1)                    ; 8004CEC4  [0x801F0400]
HK1X:
    j 0x80135890                       ; 8004CEC8
    nop                                ; 8004CECC
HK2:
    addiu sp,sp,-0x30                  ; 8004CED0
    sw s1,0x24(sp)                     ; 8004CED4
    lui t1,0x801F                      ; 8004CED8
    ori t1,t1,0xC900                   ; 8004CEDC  [0x801FC900 VARS]
    lw t2,0x400(t1)                    ; 8004CEE0  [0x801F0400]

.org 0x8004CEE8
    sltiu t3,t2,0x10                   ; 8004CEE8
    beq t3,zero,HK2X                   ; 8004CEEC
    sll t3,t2,4                        ; 8004CEF0
    addu t3,t3,t1                      ; 8004CEF4
    addiu t4,zero,0x1                  ; 8004CEF8
    sh t4,0x440(t3)                    ; 8004CEFC
    lh t4,0x0(a0)                      ; 8004CF00
    lh t5,0x2(a0)                      ; 8004CF04
    lh t6,0x4(a0)                      ; 8004CF08
    addiu t7,a1,0x20                   ; 8004CF0C
    sh t4,0x444(t3)                    ; 8004CF10
    sh t5,0x446(t3)                    ; 8004CF14
    sh t6,0x448(t3)                    ; 8004CF18
    sh t7,0x44A(t3)                    ; 8004CF1C
    addiu t2,t2,0x1                    ; 8004CF20
    sw t2,0x400(t1)                    ; 8004CF24
HK2X:
    j 0x8012D66C                       ; 8004CF28
    nop                                ; 8004CF2C

; -----------------------------------------------------------------------------
; CAVE 0x80052E68-0x80052EC7
;   1 unreferenced function. GCAM (load the camera matrix into the GTE).
; -----------------------------------------------------------------------------
.org 0x80052E68
GCAM:
    lui t8,0x800B                      ; 80052E68
    addiu t8,t8,-0x1978                ; 80052E6C  [0x800AE688 camera]
    lw t0,0x0(t8)                      ; 80052E70  [0x800B0000]
    lw t1,0x4(t8)                      ; 80052E74  [0x800B0004]
    .word 0x48C80000                   ; 80052E78  ctc2 t0,$0
    lw t0,0x8(t8)                      ; 80052E7C  [0x800B0008]
    .word 0x48C90800                   ; 80052E80  ctc2 t1,$1
    lw t1,0xC(t8)                      ; 80052E84  [0x800B000C]
    .word 0x48C81000                   ; 80052E88  ctc2 t0,$2
    lw t0,0x10(t8)                     ; 80052E8C  [0x800B0010]
    .word 0x48C91800                   ; 80052E90  ctc2 t1,$3
    lw t1,0x14(t8)                     ; 80052E94  [0x800B0014]
    .word 0x48C82000                   ; 80052E98  ctc2 t0,$4
    lw t0,0x18(t8)                     ; 80052E9C  [0x800B0018]
    .word 0x48C92800                   ; 80052EA0  ctc2 t1,$5
    lw t1,0x1C(t8)                     ; 80052EA4  [0x800B001C]
    .word 0x48C83000                   ; 80052EA8  ctc2 t0,$6
    lui t0,0x8012                      ; 80052EAC
    .word 0x48C93800                   ; 80052EB0  ctc2 t1,$7
    lw t0,0x6950(t0)                   ; 80052EB4  [0x80126950 collision header]
    .word 0x48C0C000                   ; 80052EB8  ctc2 zero,$24
    .word 0x48C0C800                   ; 80052EBC  ctc2 zero,$25
    .word 0x48C8D000                   ; 80052EC0  ctc2 t0,$26
    jr ra                              ; 80052EC4

; -----------------------------------------------------------------------------
; CAVE 0x80052F38-0x80052F8F
;   1 unreferenced function. CSIG (collision-header signature; clears the cache on room change).
; -----------------------------------------------------------------------------
.org 0x80052F38
CSIG:
    lw t0,0x114(s0)                    ; 80052F38
    lw t1,0x0(s1)                      ; 80052F3C
    lw t2,0x4(s1)                      ; 80052F40
    lw t3,0x118(s0)                    ; 80052F44
    lw t4,0x11C(s0)                    ; 80052F48
    bne t0,s1,C_CC                     ; 80052F4C
    nop                                ; 80052F50
    bne t1,t3,C_CC                     ; 80052F54
    nop                                ; 80052F58
    beq t2,t4,C_RET                    ; 80052F5C
    nop                                ; 80052F60
C_CC:
    sw s1,0x114(s0)                    ; 80052F64
    sw t1,0x118(s0)                    ; 80052F68
    sw t2,0x11C(s0)                    ; 80052F6C
    lui t0,0x801F                      ; 80052F70
    ori t0,t0,0xD000                   ; 80052F74  [0x801FD000 CACHE]
    addiu t1,zero,0x100                ; 80052F78
C_CCL:
    sw zero,0x0(t0)                    ; 80052F7C  [0x801F0000]
    addiu t1,t1,-0x1                   ; 80052F80
    bne t1,zero,C_CCL                  ; 80052F84
    addiu t0,t0,0x20                   ; 80052F88  [0x801F0020]
C_RET:
    jr ra                              ; 80052F8C

; -----------------------------------------------------------------------------
; CAVE 0x8005897C-0x80058A2B
;   2 unreferenced functions. VERT part 2.
; -----------------------------------------------------------------------------
.org 0x8005897C
V_2:
    lw t5,0xA0(s0)                     ; 8005897C
    lw t0,0x20(sp)                     ; 80058980
    lw t1,0xC(sp)                      ; 80058984
    sll t0,t0,2                        ; 80058988
    addu t0,t0,s0                      ; 8005898C
    lw t6,0xA4(t0)                     ; 80058990
    sll t1,t1,2                        ; 80058994
    addu t1,t1,s0                      ; 80058998
    lw t7,0xA4(t1)                     ; 8005899C
    or t8,zero,zero                    ; 800589A0
V_K:
    sll t0,t8,2                        ; 800589A4
    addu t0,t0,s0                      ; 800589A8
    lw t1,0xC0(t0)                     ; 800589AC
    nop                                ; 800589B0
    mult t5,t1                         ; 800589B4
    mflo t2                            ; 800589B8
    lw t1,0xCC(t0)                     ; 800589BC
    nop                                ; 800589C0
    mult t6,t1                         ; 800589C4
    mflo t3                            ; 800589C8
    addu t2,t2,t3                      ; 800589CC
    lw t1,0xD8(t0)                     ; 800589D0
    nop                                ; 800589D4
    mult t7,t1                         ; 800589D8
    mflo t3                            ; 800589DC
    addu t2,t2,t3                      ; 800589E0
    subu t2,zero,t2                    ; 800589E4
    div t2,t9                          ; 800589E8
    mflo t3                            ; 800589EC
    sw t3,0xE4(t0)                     ; 800589F0
    addiu t8,t8,0x1                    ; 800589F4
    sltiu t0,t8,0x3                    ; 800589F8
    bne t0,zero,V_K                    ; 800589FC
    nop                                ; 80058A00
    j V_RET                            ; 80058A04
    addiu v0,zero,0x1                  ; 80058A08
V_BAD:
    or v0,zero,zero                    ; 80058A0C
V_RET:
    lw ra,0x24(sp)                     ; 80058A10
    lw s0,0x10(sp)                     ; 80058A14
    lw s1,0x14(sp)                     ; 80058A18
    lw s2,0x18(sp)                     ; 80058A1C
    lw s3,0x1C(sp)                     ; 80058A20
    jr ra                              ; 80058A24
    addiu sp,sp,0x28                   ; 80058A28

; -----------------------------------------------------------------------------
; CAVE 0x80058B94-0x80058BEF
;   1 unreferenced function. SEG part 2.
; -----------------------------------------------------------------------------
.org 0x80058B94
LINE:
    lw t4,0x8(t9)                      ; 80058B94
    lw t5,0xC(t9)                      ; 80058B98
    lui t7,0xFF                        ; 80058B9C
    ori t7,t7,0xFFFF                   ; 80058BA0  [0x00FFFFFF]
    lw t6,0x0(t5)                      ; 80058BA4
    lw t8,0x58(t9)                     ; 80058BA8
    and t0,t6,t7                       ; 80058BAC
    lui t3,0x300                       ; 80058BB0
    or t0,t0,t3                        ; 80058BB4
    sw t0,0x0(t4)                      ; 80058BB8
    lui t3,0x4000                      ; 80058BBC
    or t8,t8,t3                        ; 80058BC0
    sw t8,0x4(t4)                      ; 80058BC4
    sw a1,0x8(t4)                      ; 80058BC8
    sw a2,0xC(t4)                      ; 80058BCC
    and t0,t4,t7                       ; 80058BD0
    lui t3,0xFF00                      ; 80058BD4
    and t6,t6,t3                       ; 80058BD8
    or t6,t6,t0                        ; 80058BDC
    sw t6,0x0(t5)                      ; 80058BE0
    addiu t4,t4,0x10                   ; 80058BE4
    jr ra                              ; 80058BE8
    sw t4,0x8(t9)                      ; 80058BEC

; -----------------------------------------------------------------------------
; CAVE 0x80059074-0x800591FB
;   2 unreferenced functions. POLY part A (dedupe, cache lookup).
; -----------------------------------------------------------------------------
.org 0x80059074
POLY:
    addiu sp,sp,-0x28                  ; 80059074
    sw ra,0x24(sp)                     ; 80059078
    sw s0,0x10(sp)                     ; 8005907C
    sw s1,0x14(sp)                     ; 80059080
    sw s2,0x18(sp)                     ; 80059084
    sw s3,0x1C(sp)                     ; 80059088
    lui s0,0x801F                      ; 8005908C
    ori s0,s0,0xC900                   ; 80059090  [0x801FC900 VARS]
    srl t0,a0,15                       ; 80059094
    andi t1,a0,0x7FFF                  ; 80059098
    sltiu t2,t1,0x800                  ; 8005909C
    beq t2,zero,P_NB                   ; 800590A0
    sll t3,t0,8                        ; 800590A4
    srl t4,t1,3                        ; 800590A8
    addu t3,t3,t4                      ; 800590AC
    addu t3,t3,s0                      ; 800590B0
    lbu t5,0x200(t3)                   ; 800590B4
    andi t6,t1,0x7                     ; 800590B8
    addiu t7,zero,0x1                  ; 800590BC
    sllv t7,t7,t6                      ; 800590C0
    and t8,t5,t7                       ; 800590C4
    bne t8,zero,PA_RET1                ; 800590C8
    or t5,t5,t7                        ; 800590CC
    sb t5,0x200(t3)                    ; 800590D0
P_NB:
    srl t2,a0,8                        ; 800590D4
    addu t2,t2,a0                      ; 800590D8
    andi t2,t2,0xFF                    ; 800590DC
    sll t2,t2,5                        ; 800590E0
    lui t3,0x801F                      ; 800590E4
    ori t3,t3,0xD000                   ; 800590E8  [0x801FD000 CACHE]
    addu s3,t2,t3                      ; 800590EC
    lhu t2,0x0(s3)                     ; 800590F0
    addiu t3,a0,0x1                    ; 800590F4
    andi t3,t3,0xFFFF                  ; 800590F8
    beq t2,t3,P_HIT                    ; 800590FC
    nop                                ; 80059100
    sh t3,0x0(s3)                      ; 80059104
    beq t0,zero,P_TRI                  ; 80059108

.org 0x80059110
    lw t2,0x1C(s0)                     ; 80059110
    addiu t3,zero,0x16                 ; 80059114
    mult t1,t3                         ; 80059118
    mflo t4                            ; 8005911C
    addu s1,t2,t4                      ; 80059120
    j P_LD                             ; 80059124
    addiu s2,zero,0x4                  ; 80059128
P_TRI:
    lw t2,0x18(s0)                     ; 8005912C
    addiu t3,zero,0x12                 ; 80059130
    mult t1,t3                         ; 80059134
    mflo t4                            ; 80059138
    addu s1,t2,t4                      ; 8005913C
    addiu s2,zero,0x3                  ; 80059140
P_LD:
    sw s2,0x54(s0)                     ; 80059144
    sb s2,0x2(s3)                      ; 80059148
    sb zero,0x4(s3)                    ; 8005914C
    addiu t9,s2,0x1                    ; 80059150
    addiu t0,s1,0x2                    ; 80059154
    addiu t1,s0,0x60                   ; 80059158
    addiu t2,s0,0xA0                   ; 8005915C
    lw t7,0x14(s0)                     ; 80059160
    lw t8,0x10(s0)                     ; 80059164
P_PL:
    lh t3,0x0(t0)                      ; 80059168
    lh t4,0x2(t0)                      ; 8005916C
    sll t3,t3,3                        ; 80059170
    addu t3,t3,t7                      ; 80059174
    lh t5,0x0(t3)                      ; 80059178
    lh t6,0x2(t3)                      ; 8005917C
    sw t5,0x0(t1)                      ; 80059180
    sw t6,0x4(t1)                      ; 80059184
    lh t5,0x4(t3)                      ; 80059188
    sll t4,t4,2                        ; 8005918C
    sw t5,0x8(t1)                      ; 80059190
    addu t4,t4,t8                      ; 80059194
    lw t5,0x0(t4)                      ; 80059198
    addiu t0,t0,0x4                    ; 8005919C
    sra t5,t5,12                       ; 800591A0
    sw t5,0x0(t2)                      ; 800591A4
    addiu t1,t1,0xC                    ; 800591A8
    addiu t9,t9,-0x1                   ; 800591AC
    bne t9,zero,P_PL                   ; 800591B0
    addiu t2,t2,0x4                    ; 800591B4
    lw t0,0x64(s0)                     ; 800591B8
    addiu t1,zero,0x0                  ; 800591BC
    slti t2,t0,-0x800                  ; 800591C0
    bne t2,zero,P_KS                   ; 800591C4
    nop                                ; 800591C8
    addiu t1,zero,0x1                  ; 800591CC
    slti t2,t0,0x801                   ; 800591D0
    bne t2,zero,P_KS                   ; 800591D4
    nop                                ; 800591D8
    addiu t1,zero,0x2                  ; 800591DC
P_KS:
    sb t1,0x3(s3)                      ; 800591E0
    j P_FV                             ; 800591E4
    or s1,zero,zero                    ; 800591E8
P_HIT:
    j P_HB                             ; 800591EC
    nop                                ; 800591F0
PA_RET1:
    j P_RET1                           ; 800591F4
    nop                                ; 800591F8

; -----------------------------------------------------------------------------
; CAVE 0x8005991C-0x800599B7
;   1 unreferenced function. POLY part D (projection).
; -----------------------------------------------------------------------------
.org 0x8005991C
E_LINES:
    or t0,zero,zero                    ; 8005991C
    lui t3,0x4000                      ; 80059920
    or t8,t8,t3                        ; 80059924
E_L:
    addiu t1,t0,0x1                    ; 80059928
    bne t1,s2,E_L1                     ; 8005992C
    nop                                ; 80059930
    or t1,zero,zero                    ; 80059934
E_L1:
    addu t2,s0,t0                      ; 80059938
    lbu t2,0x180(t2)                   ; 8005993C
    addu t3,s0,t1                      ; 80059940
    lbu t3,0x180(t3)                   ; 80059944
    beq t2,zero,E_LN                   ; 80059948
    nop                                ; 8005994C
    beq t3,zero,E_LN                   ; 80059950
    nop                                ; 80059954
    and t9,t6,t7                       ; 80059958
    lui t2,0x300                       ; 8005995C
    or t9,t9,t2                        ; 80059960
    sw t9,0x0(t4)                      ; 80059964
    sw t8,0x4(t4)                      ; 80059968
    sll t2,t0,2                        ; 8005996C
    addu t2,t2,s0                      ; 80059970
    lw t2,0x160(t2)                    ; 80059974
    sll t3,t1,2                        ; 80059978
    addu t3,t3,s0                      ; 8005997C
    lw t3,0x160(t3)                    ; 80059980
    sw t2,0x8(t4)                      ; 80059984
    sw t3,0xC(t4)                      ; 80059988
    and t9,t4,t7                       ; 8005998C
    lui t2,0xFF00                      ; 80059990
    and t6,t6,t2                       ; 80059994
    or t6,t6,t9                        ; 80059998
    addiu t4,t4,0x10                   ; 8005999C
E_LN:
    addiu t0,t0,0x1                    ; 800599A0
    bne t0,s2,E_L                      ; 800599A4
    nop                                ; 800599A8
E_ST:
    sw t6,0x0(t5)                      ; 800599AC
    j P_RET1                           ; 800599B0
    sw t4,0x8(s0)                      ; 800599B4

; -----------------------------------------------------------------------------
; CAVE 0x80059E6C-0x80059F87
;   1 unreferenced function. VERT part 1 (plane intersection).
; -----------------------------------------------------------------------------
.org 0x80059E70
    sw ra,0x24(sp)                     ; 80059E70
    sw s0,0x10(sp)                     ; 80059E74
    sw s1,0x14(sp)                     ; 80059E78
    sw s2,0x18(sp)                     ; 80059E7C
    sw s3,0x1C(sp)                     ; 80059E80
    lui s0,0x801F                      ; 80059E84
    ori s0,s0,0xC900                   ; 80059E88  [0x801FC900 VARS]
    lw t0,0x54(s0)                     ; 80059E8C  [0x801F0054]
    addiu t1,a0,0x1                    ; 80059E90
    bne t1,t0,V_J                      ; 80059E94
    nop                                ; 80059E98
    or t1,zero,zero                    ; 80059E9C
V_J:
    addiu s3,s0,0x60                   ; 80059EA0  [0x801F0060]
    addiu t2,zero,0xC                  ; 80059EA4
    mult a0,t2                         ; 80059EA8
    mflo t3                            ; 80059EAC
    addu s1,s3,t3                      ; 80059EB0
    addiu s1,s1,0xC                    ; 80059EB4
    mult t1,t2                         ; 80059EB8
    mflo t3                            ; 80059EBC
    addu s2,s3,t3                      ; 80059EC0
    addiu s2,s2,0xC                    ; 80059EC4
    sw a0,0x20(sp)                     ; 80059EC8
    sw t1,0xC(sp)                      ; 80059ECC
    or a0,s1,zero                      ; 80059ED0
    or a1,s2,zero                      ; 80059ED4
    jal CROSS                          ; 80059ED8
    addiu a2,s0,0xC0                   ; 80059EDC  [0x801F00C0]
    or a0,s2,zero                      ; 80059EE0
    or a1,s3,zero                      ; 80059EE4
    jal CROSS                          ; 80059EE8
    addiu a2,s0,0xCC                   ; 80059EEC  [0x801F00CC]
    or a0,s3,zero                      ; 80059EF0
    or a1,s1,zero                      ; 80059EF4
    jal CROSS                          ; 80059EF8
    addiu a2,s0,0xD8                   ; 80059EFC  [0x801F00D8]
    lw t0,0x0(s3)                      ; 80059F00
    lw t1,0xC0(s0)                     ; 80059F04  [0x801F00C0]
    nop                                ; 80059F08
    mult t0,t1                         ; 80059F0C
    mflo t2                            ; 80059F10
    lw t0,0x4(s3)                      ; 80059F14
    lw t1,0xC4(s0)                     ; 80059F18  [0x801F00C4]
    nop                                ; 80059F1C
    mult t0,t1                         ; 80059F20
    mflo t3                            ; 80059F24
    addu t2,t2,t3                      ; 80059F28
    lw t0,0x8(s3)                      ; 80059F2C
    lw t1,0xC8(s0)                     ; 80059F30  [0x801F00C8]
    nop                                ; 80059F34
    mult t0,t1                         ; 80059F38
    mflo t3                            ; 80059F3C
    addu t2,t2,t3                      ; 80059F40
    sra t9,t2,12                       ; 80059F44
    addiu t0,t9,0x8                    ; 80059F48
    sltiu t0,t0,0x11                   ; 80059F4C
    bne t0,zero,V1_BAD                 ; 80059F50
    nop                                ; 80059F54
    j V_2                              ; 80059F58
    nop                                ; 80059F5C
V1_BAD:
    j V_BAD                            ; 80059F60
    nop                                ; 80059F64

; -----------------------------------------------------------------------------
; CAVE 0x8005A468-0x8005A507
;   3 unreferenced functions. CROSS (cross product).
; -----------------------------------------------------------------------------
.org 0x8005A468
CROSS:
    lw t0,0x4(a0)                      ; 8005A468
    lw t1,0x8(a1)                      ; 8005A46C
    lw t2,0x8(a0)                      ; 8005A470
    lw t3,0x4(a1)                      ; 8005A474
    mult t0,t1                         ; 8005A478
    mflo t4                            ; 8005A47C
    nop                                ; 8005A480
    nop                                ; 8005A484
    mult t2,t3                         ; 8005A488
    mflo t5                            ; 8005A48C
    subu t4,t4,t5                      ; 8005A490
    sra t4,t4,12                       ; 8005A494
    sw t4,0x0(a2)                      ; 8005A498
    lw t0,0x8(a0)                      ; 8005A49C
    lw t1,0x0(a1)                      ; 8005A4A0
    lw t2,0x0(a0)                      ; 8005A4A4
    lw t3,0x8(a1)                      ; 8005A4A8
    mult t0,t1                         ; 8005A4AC
    mflo t4                            ; 8005A4B0

.org 0x8005A4B8
    nop                                ; 8005A4B8
    mult t2,t3                         ; 8005A4BC
    mflo t5                            ; 8005A4C0
    subu t4,t4,t5                      ; 8005A4C4
    sra t4,t4,12                       ; 8005A4C8
    sw t4,0x4(a2)                      ; 8005A4CC
    lw t0,0x0(a0)                      ; 8005A4D0
    lw t1,0x4(a1)                      ; 8005A4D4
    lw t2,0x4(a0)                      ; 8005A4D8
    lw t3,0x0(a1)                      ; 8005A4DC
    mult t0,t1                         ; 8005A4E0
    mflo t4                            ; 8005A4E4
    nop                                ; 8005A4E8
    nop                                ; 8005A4EC
    mult t2,t3                         ; 8005A4F0
    mflo t5                            ; 8005A4F4
    subu t4,t4,t5                      ; 8005A4F8
    sra t4,t4,12                       ; 8005A4FC
    jr ra                              ; 8005A500
    sw t4,0x8(a2)                      ; 8005A504

; -----------------------------------------------------------------------------
; CAVE 0x8005A590-0x8005A5E3
;   2 unreferenced functions. MARK part 2.
; -----------------------------------------------------------------------------
.org 0x8005A590
MARK2:
    sh t1,0x142(s0)                    ; 8005A590
    sh t2,0x144(s0)                    ; 8005A594
    addiu t4,t3,0x28                   ; 8005A598
    sh t4,0x146(s0)                    ; 8005A59C
    sh t1,0x148(s0)                    ; 8005A5A0
    sh t2,0x14A(s0)                    ; 8005A5A4
    sh t3,0x14C(s0)                    ; 8005A5A8
    sh t1,0x14E(s0)                    ; 8005A5AC
    addiu t4,t2,-0x78                  ; 8005A5B0
    sh t4,0x150(s0)                    ; 8005A5B4
    sh t3,0x152(s0)                    ; 8005A5B8
    jal SEG                            ; 8005A5BC
    addiu a1,s0,0x12A                  ; 8005A5C0
    jal SEG                            ; 8005A5C4
    addiu a1,s0,0x136                  ; 8005A5C8
    jal SEG                            ; 8005A5CC
    addiu a1,s0,0x142                  ; 8005A5D0
    lw ra,0x1C(sp)                     ; 8005A5D4
    lw s0,0x10(sp)                     ; 8005A5D8
    jr ra                              ; 8005A5DC
    addiu sp,sp,0x20                   ; 8005A5E0

.close

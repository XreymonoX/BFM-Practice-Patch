; =============================================================================
; Brave Fencer Musashi (USA, SLUS-007.26) - Practice Patch v1.0.17
; Complete source of every change to the main executable, for the armips assembler.
;
; One source, five builds, selected with armips -definelabel (tools/build.py does this):
;   --patch practice              v1.0.17 with INPUT display, menu on L3       INPUT_DISPLAY=1
;   --patch practice-l1l3         v1.0.17 with INPUT display, menu on L1+L3    INPUT_DISPLAY=1 MENU_L1L3=1
;   --patch practice-v1.0.14      v1.0.14 without INPUT display, menu on L3    (all 0)
;   --patch practice-v1.0.14-l1l3 v1.0.14 without INPUT display, menu on L1+L3 MENU_L1L3=1
;   --patch practice-v1.0.13      v1.0.13 (older release)                      PRACTICE_V1013=1
;
; Assemble with tools/build.py --patch <variant>, which extracts SLUS_007.26 from the original Track 1
; to build/, runs armips on this file (from the repository root) and writes the result back
; into the disc image.
;
; Conventions
;  * Every block starts with .org <RAM address>. The EXE header is 0x800 bytes and the
;    file is loaded at 0x80010000, so file offset = address - 0x8000F800.
;  * Only the words that differ from the original EXE are written. Inside the code
;    caves the original contents (dead game functions) are simply overwritten; at the
;    hook points outside the caves, "orig:" shows the instruction that was replaced.
;  * .if blocks hold the words that differ between the builds. A branch that keeps the
;    original game word writes nothing there.
;  * R3000 load delay slots and branch delay slots are written out explicitly;
;    armips does not reorder or insert anything. GTE (COP2) instructions are .word.
;  * Comments in brackets [..] resolve lui/offset pairs to RAM addresses.
;  * See docs/practice/MEMORY_MAP.md for the free regions, RAM variables and safety checks.
; =============================================================================
.psx
.open "build/SLUS_007.26", 0x8000F800

; -----------------------------------------------------------------------------
; HOOK: main loop
;   The per-frame call at 0x80010604 (originally jal 0x80015498) now calls PracticeFrame.
;   The original target 0x80015498 is still reached through the tail jump at 0x800389C8.
; -----------------------------------------------------------------------------
.org 0x80010604
Hook_MainLoop:
    jal PracticeFrame                  ; 80010604  orig: jal 0x80015498

; -----------------------------------------------------------------------------
; CAVE 0x80016C28-0x80016EAF (v1.0.x)
;   Two unreferenced game functions (0x80016C28, 0x80016D78). 588 bytes used of 648.
;   LoadRestart (NWR): when a slot load / restart is pending, decide between full restore and restart, blank the display (GP1 0x03000001).
;   BlankCounterReset: resets the v1.0.13 blank-frame counter (0x801FBA05) while no load is pending.
;   SpdOnGround: SPD shows vertical speed 0 while Musashi is on the ground (actor+0x122 bit 0).
;   L3PauseGuard: L3 is ignored while the START pause menu is open (0x800B9A15 != 0).
;   EventRestartWatch (v1.0.6): if a room event starts right after a full restore, redo the load as a restart.
; -----------------------------------------------------------------------------
.org 0x80016C28
LoadRestart:
    addiu sp,sp,-0x18                  ; 80016C28
    sw ra,0x10(sp)                     ; 80016C2C
    jal PracticeInit                   ; 80016C30
    nop                                ; 80016C34
    lui t7,0x8020                      ; 80016C38
    lbu t1,-0x4FF2(t7)                 ; 80016C3C  [0x801FB00E Practice state +0xE]
    lui t0,0x800C                      ; 80016C40
    lhu t0,-0x6610(t0)                 ; 80016C44  [0x800B99F0 game sub-mode]
    lui t2,0x800A                      ; 80016C48
    lbu t2,0x4F50(t2)                  ; 80016C4C  [0x800A4F50]
    lbu t5,-0x45FE(t7)                 ; 80016C50  [0x801FBA02 display-blank counter]
    lui t6,0x1F80                      ; 80016C54
    beq t1,zero,BlankCounterReset      ; 80016C58
    addiu t0,t0,-0x8                   ; 80016C5C  [0x800BFFF8]
    sltiu t3,t0,0x2                    ; 80016C60
    beq t3,zero,L_80016C84             ; 80016C64
    addiu t3,zero,0x2D                 ; 80016C68
    bne t2,t3,L_80016C84               ; 80016C6C
    nop                                ; 80016C70
    j BlankLimiter                     ; 80016C74
    nop                                ; 80016C78
    nop                                ; 80016C7C
    nop                                ; 80016C80
L_80016C84:
    beq t5,zero,L_80016CA4             ; 80016C84
    nop                                ; 80016C88
    addiu t5,t5,-0x1                   ; 80016C8C
L_80016C90:
    sb t5,-0x45FE(t7)                  ; 80016C90  [0x801FBA02 display-blank counter]
    lui t4,0x300                       ; 80016C94
    sltu t3,zero,t5                    ; 80016C98
    or t4,t4,t3                        ; 80016C9C
    sw t4,0x1814(t6)                   ; 80016CA0  [0x1F801814 GP1 (display control)]
L_80016CA4:
    lui t7,0x8020                      ; 80016CA4
    lbu t1,-0x45FF(t7)                 ; 80016CA8  [0x801FBA01 load sync flag]
    lui t0,0x800C                      ; 80016CAC
    lhu t0,-0x6610(t0)                 ; 80016CB0  [0x800B99F0 game sub-mode]
    addiu t2,zero,0x8                  ; 80016CB4
    bne t0,t2,L_80016CC8               ; 80016CB8
    addiu t3,zero,0x1                  ; 80016CBC
    beq zero,zero,L_80016D44           ; 80016CC0
    sb t3,-0x45FF(t7)                  ; 80016CC4  [0x801FBA01 load sync flag]
L_80016CC8:
    beq t1,zero,L_80016D44             ; 80016CC8
    addiu t2,zero,0x9                  ; 80016CCC
    bne t0,t2,L_80016D44               ; 80016CD0
    lui t0,0x800A                      ; 80016CD4
    lbu t0,0x4F50(t0)                  ; 80016CD8  [0x800A4F50]
    addiu t2,zero,-0x1                 ; 80016CDC
    beq t0,t2,L_80016D44               ; 80016CE0
    lui t2,0x8008                      ; 80016CE4
    lbu a0,-0x7140(t2)                 ; 80016CE8  [0x80078EC0]
    lui t3,0x8007                      ; 80016CEC
    andi a0,a0,0x7F                    ; 80016CF0
    addiu t4,a0,-0x1                   ; 80016CF4
    sltiu t4,t4,0x6                    ; 80016CF8
    beq t4,zero,L_80016D40             ; 80016CFC
    lw t3,0x2C7C(t3)                   ; 80016D00  [0x80072C7C]
    nop                                ; 80016D04
    lw t3,0x0(t3)                      ; 80016D08  [0x80070000]
    addiu t4,a0,0x2F                   ; 80016D0C
    beq t3,t4,L_80016D40               ; 80016D10
    addiu t2,zero,0x1                  ; 80016D14
    bne t1,t2,L_80016D30               ; 80016D18
    sw a0,0x14(sp)                     ; 80016D1C
    addiu t2,zero,0x2                  ; 80016D20
    jal 0x8014AA28                     ; 80016D24
    sb t2,-0x45FF(t7)                  ; 80016D28  [0x801FBA01 load sync flag]
    lw a0,0x14(sp)                     ; 80016D2C
L_80016D30:
    jal 0x800D0488                     ; 80016D30
    nop                                ; 80016D34
    beq v0,zero,L_80016D44             ; 80016D38
    lui t7,0x8020                      ; 80016D3C
L_80016D40:
    sb zero,-0x45FF(t7)                ; 80016D40  [0x801FBA01 load sync flag]
L_80016D44:
    lw ra,0x10(sp)                     ; 80016D44
    addiu sp,sp,0x18                   ; 80016D48
    jr ra                              ; 80016D4C
    nop                                ; 80016D50
BlankCounterReset:
    sb zero,-0x45FB(t7)                ; 80016D54  [0x801FBA05 blank-frame limiter]
    j L_80016C84                       ; 80016D58
    nop                                ; 80016D5C
SpdOnGround:
    xori t3,t0,0x36                    ; 80016D60
    bne t3,zero,L_80016D84             ; 80016D64
    lui t3,0x8012                      ; 80016D68
    lbu t3,0x6C7A(t3)                  ; 80016D6C  [0x80126C7A]
    nop                                ; 80016D70
    andi t3,t3,0x1                     ; 80016D74
    beq t3,zero,L_80016D84             ; 80016D78
    nop                                ; 80016D7C
    or a0,zero,zero                    ; 80016D80
L_80016D84:
    j L_8002C7D0                       ; 80016D84
    nop                                ; 80016D88
L3PauseGuard:
    lui t0,0x800C                      ; 80016D8C
    lbu t0,-0x65EB(t0)                 ; 80016D90  [0x800B9A15 START pause menu open]
    nop                                ; 80016D94
    beq t0,zero,L_80016DA4             ; 80016D98
    nop                                ; 80016D9C
    andi t3,t3,0xFDFF                  ; 80016DA0
L_80016DA4:
    lhu t0,-0x4FF8(t9)                 ; 80016DA4
    j L_800289A4                       ; 80016DA8
    nop                                ; 80016DAC
EventRestartWatch:
    lui t7,0x8020                      ; 80016DB0
    lbu t1,-0x45FC(t7)                 ; 80016DB4  [0x801FBA04 event watch counter]
    nop                                ; 80016DB8
    beq t1,zero,L_80016E6C             ; 80016DBC
    addiu t1,t1,-0x1                   ; 80016DC0
    sb t1,-0x45FC(t7)                  ; 80016DC4  [0x801FBA04 event watch counter]
    lui t0,0x800C                      ; 80016DC8
    lhu t0,-0x6610(t0)                 ; 80016DCC  [0x800B99F0 game sub-mode]
    addiu t2,zero,0x9                  ; 80016DD0
    bne t0,t2,L_80016E6C               ; 80016DD4
    lui t0,0x800A                      ; 80016DD8
    lbu t2,0x4F50(t0)                  ; 80016DDC  [0x800A4F50]
    addiu t3,zero,0x2D                 ; 80016DE0
    bne t2,t3,L_80016E6C               ; 80016DE4
    lbu t2,0x4F1A(t0)                  ; 80016DE8  [0x800A4F1A]
    lui t3,0x800C                      ; 80016DEC
    bne t2,zero,L_80016E6C             ; 80016DF0
    lbu t3,-0x65EB(t3)                 ; 80016DF4  [0x800B9A15 START pause menu open]
    nop                                ; 80016DF8
    bne t3,zero,L_80016E6C             ; 80016DFC
    nop                                ; 80016E00
    sb zero,-0x45FC(t7)                ; 80016E04  [0x801FBA04 event watch counter]
    addiu sp,sp,-0x18                  ; 80016E08
    sw ra,0x10(sp)                     ; 80016E0C
    lbu a0,-0x4FFD(t7)                 ; 80016E10  [0x801FB003 Practice state +0x3]
    lui t0,0x8020                      ; 80016E14
    addiu t0,t0,-0x7000                ; 80016E18  [0x801F9000 slot 0]
    sll a0,a0,11                       ; 80016E1C
    addu a0,a0,t0                      ; 80016E20
    addiu a1,zero,0x0                  ; 80016E24
    addiu a2,zero,0x7                  ; 80016E28
    jal LoadLoop                       ; 80016E2C
    addiu a3,zero,0x1                  ; 80016E30
    lui t0,0x8008                      ; 80016E34
    lhu t4,-0x71B0(t0)                 ; 80016E38  [0x80078E50 last transition record]
    lui t5,0x800C                      ; 80016E3C
    lhu t5,-0x65F8(t5)                 ; 80016E40  [0x800B9A08 current zone]
    lbu t1,-0x71AE(t0)                 ; 80016E44  [0x80078E52]
    addiu t0,t0,-0x71B0                ; 80016E48  [0x80078E50 last transition record]
    bne t4,t5,L_80016E5C               ; 80016E4C
    lui t2,0x800B                      ; 80016E50
    sb t1,-0x1942(t2)                  ; 80016E54  [0x800AE6BE entrance index]
    sw t0,-0x1950(t2)                  ; 80016E58  [0x800AE6B0 guess_g_CurrentEvent]
L_80016E5C:
    jal 0x80011B7C                     ; 80016E5C
    addiu a0,zero,0x0                  ; 80016E60
    lw ra,0x10(sp)                     ; 80016E64
    addiu sp,sp,0x18                   ; 80016E68
L_80016E6C:
    j LoadRestart                      ; 80016E6C
    nop                                ; 80016E70

; -----------------------------------------------------------------------------
; HOOK: pad read
;   Entry of the pad-read routine at 0x80018E9C jumps to PadHook (L3 menu, combos, input masking).
;   PadHook ends by jumping back into the original routine at 0x80018EA4.
; -----------------------------------------------------------------------------
.org 0x80018E9C
Hook_PadRead:
    j PadHook                          ; 80018E9C  orig: addiu sp,sp,-0x18
    nop                                ; 80018EA0  orig: lui v0,0x8008

; -----------------------------------------------------------------------------
; CAVE 0x800193B8-0x8001971B (base Practice)
;   One unreferenced game function.
;   Save-state combos (L1+START save, R3 load) and the position save/load buffer at 0x801FC000.
; -----------------------------------------------------------------------------
.org 0x800193B8
StateCombos:
    addiu sp,sp,-0x18                  ; 800193B8
    sw ra,0x14(sp)                     ; 800193BC
    addiu a0,zero,0x1                  ; 800193C0
    jal 0x80029774                     ; 800193C4
    nop                                ; 800193C8
    lui t0,0x800C                      ; 800193CC
    lh t1,-0x65F8(t0)                  ; 800193D0  [0x800B9A08 current zone]
    lui t2,0x8003                      ; 800193D4
    addiu t2,t2,-0x7738                ; 800193D8  [0x800288C8]
    sh t1,0x0(t2)                      ; 800193DC  [0x80030000]
    lui t0,0x8003                      ; 800193E0
    addiu t1,zero,0x1                  ; 800193E4
    sb t1,-0x7731(t0)                  ; 800193E8  [0x800288CF]
    lui a0,0x8006                      ; 800193EC
    addiu a0,a0,0x2BD0                 ; 800193F0  [0x80062BD0 guess_g_RumblePatternShort]
    jal 0x80019064                     ; 800193F4  ; game: guess_StartPadVibration
    nop                                ; 800193F8
    lw ra,0x14(sp)                     ; 800193FC
    addiu sp,sp,0x18                   ; 80019400
    jr ra                              ; 80019404
    nop                                ; 80019408
sub_8001940C:
    addiu sp,sp,-0x18                  ; 8001940C
    sw ra,0x14(sp)                     ; 80019410
    lui t0,0x8003                      ; 80019414
    lbu t1,-0x7731(t0)                 ; 80019418  [0x800288CF]
    nop                                ; 8001941C
    beq t1,zero,L_80019478             ; 80019420
    nop                                ; 80019424
    lui t0,0x800C                      ; 80019428
    lh t1,-0x65F8(t0)                  ; 8001942C  [0x800B9A08 current zone]
    lui t2,0x8003                      ; 80019430
    addiu t2,t2,-0x7738                ; 80019434  [0x800288C8]
    lh t2,0x0(t2)                      ; 80019438  [0x80030000]
    nop                                ; 8001943C
    bne t1,t2,L_80019478               ; 80019440
    nop                                ; 80019444
    lui t4,0x8003                      ; 80019448
    addiu t5,zero,0x2                  ; 8001944C
    sb t5,-0x7733(t4)                  ; 80019450  [0x800288CD]
    addiu a0,zero,0x1                  ; 80019454
    jal 0x8002992C                     ; 80019458
    nop                                ; 8001945C
    jal LoadSync                       ; 80019460
    lui a0,0x8006                      ; 80019464
    jal 0x80019064                     ; 80019468  ; game: guess_StartPadVibration
    addiu a0,a0,0x2C04                 ; 8001946C  [0x80062C04 guess_g_RumblePatternFade]
    beq zero,zero,L_80019488           ; 80019470
    nop                                ; 80019474
L_80019478:
    lui a0,0x8006                      ; 80019478
    addiu a0,a0,0x2BC0                 ; 8001947C  [0x80062BC0]
    jal 0x80019064                     ; 80019480  ; game: guess_StartPadVibration
    nop                                ; 80019484
L_80019488:
    lw ra,0x14(sp)                     ; 80019488
    addiu sp,sp,0x18                   ; 8001948C
    jr ra                              ; 80019490
    nop                                ; 80019494
sub_80019498:
    lui t0,0x800C                      ; 80019498
    lhu t1,-0x6622(t0)                 ; 8001949C  [0x800B99DE game mode]
    addiu t2,zero,0xB                  ; 800194A0
    bne t1,t2,L_800194F8               ; 800194A4
    lhu t1,-0x6610(t0)                 ; 800194A8  [0x800B99F0 game sub-mode]
    addiu t2,zero,0x9                  ; 800194AC
    bne t1,t2,L_800194F8               ; 800194B0
    lhu t4,-0x65F8(t0)                 ; 800194B4  [0x800B9A08 current zone]
    lui t3,0x8003                      ; 800194B8
    addiu t1,zero,0x2                  ; 800194BC
    sb t1,-0x7732(t3)                  ; 800194C0  [0x800288CE]
    lui t3,0x8008                      ; 800194C4
    lhu t2,-0x71B0(t3)                 ; 800194C8  [0x80078E50 last transition record]
    lbu t1,-0x71AE(t3)                 ; 800194CC  [0x80078E52]
    bne t2,t4,L_800194F0               ; 800194D0
    lui t5,0x800B                      ; 800194D4
    lw t6,-0x1950(t5)                  ; 800194D8  [0x800AE6B0 guess_g_CurrentEvent]
    addiu t3,t3,-0x71B0                ; 800194DC  [0x80078E50 last transition record]
    bne t6,zero,L_800194F0             ; 800194E0
    nop                                ; 800194E4
    sb t1,-0x1942(t5)                  ; 800194E8  [0x800AE6BE entrance index]
    sw t3,-0x1950(t5)                  ; 800194EC  [0x800AE6B0 guess_g_CurrentEvent]
L_800194F0:
    j 0x80011B7C                       ; 800194F0
    or a0,zero,zero                    ; 800194F4
L_800194F8:
    lui a0,0x8006                      ; 800194F8
    j 0x80019064                       ; 800194FC
    addiu a0,a0,0x2BC0                 ; 80019500  [0x80062BC0]
    nop                                ; 80019504
sub_80019508:
    addiu sp,sp,-0x18                  ; 80019508
    sw ra,0x14(sp)                     ; 8001950C
    lui t0,0x800C                      ; 80019510
    lhu t1,-0x6622(t0)                 ; 80019514  [0x800B99DE game mode]
    nop                                ; 80019518
    addiu t2,zero,0xB                  ; 8001951C
    bne t1,t2,L_800195CC               ; 80019520
    nop                                ; 80019524
    lhu t1,-0x6610(t0)                 ; 80019528  [0x800B99F0 game sub-mode]
    nop                                ; 8001952C
    addiu t2,zero,0x9                  ; 80019530
    bne t1,t2,L_800195CC               ; 80019534
    nop                                ; 80019538
    lhu t1,-0x65F8(t0)                 ; 8001953C  [0x800B9A08 current zone]
    nop                                ; 80019540
    sltiu t2,t1,0x1000                 ; 80019544
    bne t2,zero,L_800195CC             ; 80019548
    nop                                ; 8001954C
    lui t3,0x8020                      ; 80019550
    addiu t3,t3,-0x4000                ; 80019554  [0x801FC000 quick-save buffer]
    sw zero,0x0(t3)                    ; 80019558  [0x80200000]
    sh t1,0x4(t3)                      ; 8001955C  [0x80200004]
    addiu t2,zero,0x1                  ; 80019560
    sh t2,0x6(t3)                      ; 80019564  [0x80200006]
    addiu t2,zero,0x2B8                ; 80019568
    sh t2,0xC(t3)                      ; 8001956C  [0x8020000C]
    lui a0,0x8012                      ; 80019570
    addiu a0,a0,0x6B58                 ; 80019574  [0x80126B58 player actor]
    addiu a1,t3,0x10                   ; 80019578  [0x80200010]
    jal sub_800288D0                   ; 8001957C
    nop                                ; 80019580
    lui t0,0x8012                      ; 80019584
    ori t0,t0,0x70C4                   ; 80019588  [0x801270C4]
    lhu t1,0x0(t0)                     ; 8001958C  [0x80120000]
    nop                                ; 80019590
    lui t3,0x8020                      ; 80019594
    addiu t3,t3,-0x4000                ; 80019598  [0x801FC000 quick-save buffer]
    sh t1,0x2C2(t3)                    ; 8001959C  [0x802002C2]
    xor v0,v0,t1                       ; 800195A0
    jal sub_80028924                   ; 800195A4
    nop                                ; 800195A8
    sw v0,0x8(t3)                      ; 800195AC  [0x80200008]
    lui t2,0x3153                      ; 800195B0
    ori t2,t2,0x4F50                   ; 800195B4  [0x31534F50]
    sw t2,0x0(t3)                      ; 800195B8  [0x80200000]
    lui a0,0x8006                      ; 800195BC
    addiu a0,a0,0x2BD0                 ; 800195C0  [0x80062BD0 guess_g_RumblePatternShort]
    jal 0x80019064                     ; 800195C4  ; game: guess_StartPadVibration
    nop                                ; 800195C8
L_800195CC:
    lw ra,0x14(sp)                     ; 800195CC
    addiu sp,sp,0x18                   ; 800195D0
    jr ra                              ; 800195D4
    nop                                ; 800195D8
sub_800195DC:
    addiu sp,sp,-0x18                  ; 800195DC
    sw ra,0x14(sp)                     ; 800195E0
    lui t0,0x800C                      ; 800195E4
    lhu t1,-0x6622(t0)                 ; 800195E8  [0x800B99DE game mode]
    addiu t2,zero,0xB                  ; 800195EC
    bne t1,t2,L_800196E8               ; 800195F0
    lhu t1,-0x6610(t0)                 ; 800195F4  [0x800B99F0 game sub-mode]
    addiu t2,zero,0x9                  ; 800195F8
    bne t1,t2,L_800196E8               ; 800195FC
    lhu t4,-0x65F8(t0)                 ; 80019600  [0x800B9A08 current zone]
    lui t3,0x8020                      ; 80019604
    lw t0,-0x4000(t3)                  ; 80019608  [0x801FC000 quick-save buffer]
    lui t1,0x3153                      ; 8001960C
    ori t1,t1,0x4F50                   ; 80019610  [0x31534F50]
    bne t0,t1,L_800196E8               ; 80019614
    lhu t0,-0x3FFA(t3)                 ; 80019618  [0x801FC006 quick-save buffer +0x6]
    addiu t1,zero,0x1                  ; 8001961C
    bne t0,t1,L_800196E8               ; 80019620
    lhu t0,-0x3FF4(t3)                 ; 80019624  [0x801FC00C quick-save buffer +0xC]
    addiu t1,zero,0x2B8                ; 80019628
    bne t0,t1,L_800196E8               ; 8001962C
    lhu t0,-0x3FFC(t3)                 ; 80019630  [0x801FC004 quick-save buffer +0x4]
    nop                                ; 80019634
    bne t0,t4,L_800196E8               ; 80019638
    nop                                ; 8001963C
    addiu a0,t3,-0x3FF0                ; 80019640  [0x801FC010 quick-save buffer +0x10]
    jal sub_800288D0                   ; 80019644
    or a1,zero,zero                    ; 80019648
    lui t3,0x8020                      ; 8001964C
    lhu t0,-0x3D3E(t3)                 ; 80019650  [0x801FC2C2 quick-save buffer +0x2C2]
    lhu t1,-0x3D3C(t3)                 ; 80019654  [0x801FC2C4 quick-save buffer +0x2C4]
    lhu t2,-0x3D3A(t3)                 ; 80019658  [0x801FC2C6 quick-save buffer +0x2C6]
    xor v0,v0,t0                       ; 8001965C
    lw t5,-0x3FF8(t3)                  ; 80019660  [0x801FC008 quick-save buffer +0x8]
    xor v0,v0,t1                       ; 80019664
    xor v0,v0,t2                       ; 80019668
    bne v0,t5,L_800196E8               ; 8001966C
    nop                                ; 80019670
    addiu a0,t3,-0x3FF0                ; 80019674  [0x801FC010 quick-save buffer +0x10]
    lui a1,0x8012                      ; 80019678
    jal sub_800288D0                   ; 8001967C
    addiu a1,a1,0x6B58                 ; 80019680  [0x80126B58 player actor]
    lui t3,0x8020                      ; 80019684
    lhu t0,-0x3D3E(t3)                 ; 80019688  [0x801FC2C2 quick-save buffer +0x2C2]
    lhu t1,-0x3D3C(t3)                 ; 8001968C  [0x801FC2C4 quick-save buffer +0x2C4]
    lhu t2,-0x3D3A(t3)                 ; 80019690  [0x801FC2C6 quick-save buffer +0x2C6]
    lui t4,0x8012                      ; 80019694
    sh t0,0x70C4(t4)                   ; 80019698  [0x801270C4]
    lw t4,0x6B78(t4)                   ; 8001969C  [0x80126B78]
    lui t5,0x8011                      ; 800196A0
    sh t2,0x52A0(t5)                   ; 800196A4  [0x801152A0]
    sh t1,0x12(t4)                     ; 800196A8  [0x80120012]
    lw t5,-0x4020(t3)                  ; 800196AC  [0x801FBFE0]
    lw t6,-0x401C(t3)                  ; 800196B0  [0x801FBFE4]
    lw t7,-0x4018(t3)                  ; 800196B4  [0x801FBFE8]
    sw t5,0x34(t4)                     ; 800196B8  [0x80120034]
    lw t5,-0x4014(t3)                  ; 800196BC  [0x801FBFEC]
    sw t6,0x38(t4)                     ; 800196C0  [0x80120038]
    lw t6,-0x4010(t3)                  ; 800196C4  [0x801FBFF0]
    sw t7,0x3C(t4)                     ; 800196C8  [0x8012003C]
    sw t5,0x40(t4)                     ; 800196CC  [0x80120040]
    sw t6,0x44(t4)                     ; 800196D0  [0x80120044]
    lui a0,0x8006                      ; 800196D4
    jal 0x80019064                     ; 800196D8  ; game: guess_StartPadVibration
    addiu a0,a0,0x2C04                 ; 800196DC  [0x80062C04 guess_g_RumblePatternFade]
    beq zero,zero,L_800196F4           ; 800196E0
    nop                                ; 800196E4
L_800196E8:
    lui a0,0x8006                      ; 800196E8
    jal 0x80019064                     ; 800196EC  ; game: guess_StartPadVibration
    addiu a0,a0,0x2BC0                 ; 800196F0  [0x80062BC0]
L_800196F4:
    lw ra,0x14(sp)                     ; 800196F4
    addiu sp,sp,0x18                   ; 800196F8
    jr ra                              ; 800196FC
    nop                                ; 80019700
LoadTransitionB:
    nop                                ; 80019704
    nop                                ; 80019708
    nop                                ; 8001970C
    nop                                ; 80019710
    nop                                ; 80019714

; -----------------------------------------------------------------------------
; CAVE 0x8001C448-0x8001C80F (base Practice)
;   Seven game functions. 0x8001C448 is still called from an overlay and is kept as the Practice save/load entry.
;   SAVE/LOAD slot copy, the load sequencer at 0x8001C570, the region table (14 game regions copied per slot) at 0x8001C6FC,
;   region sizes at 0x8001C734, menu strings, and the load transition stub at 0x8001C7FC.
; -----------------------------------------------------------------------------
.org 0x8001C448
SaveLoadEntry:
    addiu sp,sp,-0x20                  ; 8001C448
    sw ra,0x1C(sp)                     ; 8001C44C
    sw s1,0x18(sp)                     ; 8001C450
    sw s2,0x14(sp)                     ; 8001C454
    addiu t0,a0,-0x4                   ; 8001C458
    srl s2,t0,1                        ; 8001C45C
    andi s1,t0,0x1                     ; 8001C460
    lui t1,0x800C                      ; 8001C464
    lhu t2,-0x6610(t1)                 ; 8001C468  [0x800B99F0 game sub-mode]
    lui t3,0x800B                      ; 8001C46C
    lw t4,-0x1950(t3)                  ; 8001C470  [0x800AE6B0 guess_g_CurrentEvent]
    addiu t5,zero,0x9                  ; 8001C474
    bne t2,t5,L_8001C54C               ; 8001C478
    lui t6,0x80FF                      ; 8001C47C
    ori t6,t6,0xFFFF                   ; 8001C480  [0x80FFFFFF]
    and t4,t4,t6                       ; 8001C484
    bne t4,zero,L_8001C54C             ; 8001C488
    addiu t0,zero,0x3                  ; 8001C48C
    beq s2,t0,L_8001C538               ; 8001C490
    sll a0,s2,11                       ; 8001C494
    lui t0,0x8020                      ; 8001C498
    addiu t0,t0,-0x7000                ; 8001C49C  [0x801F9000 slot 0]
    addu a0,a0,t0                      ; 8001C4A0
    bne s1,zero,L_8001C4E0             ; 8001C4A4
    lbu t7,0xF(s0)                     ; 8001C4A8
    or a1,zero,zero                    ; 8001C4AC
    addiu a2,zero,0xE                  ; 8001C4B0
    jal LoadLoop                       ; 8001C4B4
    or a3,zero,zero                    ; 8001C4B8
    addiu t0,zero,0x1                  ; 8001C4BC
    sllv t0,t0,s2                      ; 8001C4C0
    lbu t7,0xF(s0)                     ; 8001C4C4
    nop                                ; 8001C4C8
    or t7,t7,t0                        ; 8001C4CC
    sb t7,0xF(s0)                      ; 8001C4D0
    lui a0,0x8006                      ; 8001C4D4
    beq zero,zero,L_8001C554           ; 8001C4D8
    addiu a0,a0,0x2BD0                 ; 8001C4DC  [0x80062BD0 guess_g_RumblePatternShort]
L_8001C4E0:
    nop                                ; 8001C4E0
    srlv t7,t7,s2                      ; 8001C4E4
    andi t7,t7,0x1                     ; 8001C4E8
    beq t7,zero,L_8001C54C             ; 8001C4EC
    or a1,zero,zero                    ; 8001C4F0
    addiu a2,zero,0x7                  ; 8001C4F4
    jal LoadLoop                       ; 8001C4F8
    addiu a3,zero,0x1                  ; 8001C4FC
    lui t0,0x8008                      ; 8001C500
    lhu t4,-0x71B0(t0)                 ; 8001C504  [0x80078E50 last transition record]
    lui t5,0x800C                      ; 8001C508
    lhu t5,-0x65F8(t5)                 ; 8001C50C  [0x800B9A08 current zone]
    lbu t1,-0x71AE(t0)                 ; 8001C510  [0x80078E52]
    j LoadEntranceStub                 ; 8001C514
    addiu t3,s2,0x1                    ; 8001C518
L_8001C51C:
    sb t3,0xE(s0)                      ; 8001C51C
    sb zero,0x0(s0)                    ; 8001C520
    jal 0x80011B7C                     ; 8001C524
    or a0,zero,zero                    ; 8001C528
    lui a0,0x8006                      ; 8001C52C
    beq zero,zero,L_8001C554           ; 8001C530
    addiu a0,a0,0x2C04                 ; 8001C534  [0x80062C04 guess_g_RumblePatternFade]
L_8001C538:
    sb zero,0x0(s0)                    ; 8001C538
    jal 0x80015144                     ; 8001C53C
    sb zero,0xE(s0)                    ; 8001C540
    beq zero,zero,L_8001C55C           ; 8001C544
    nop                                ; 8001C548
L_8001C54C:
    lui a0,0x8006                      ; 8001C54C
    addiu a0,a0,0x2BC0                 ; 8001C550  [0x80062BC0]
L_8001C554:
    jal 0x80019064                     ; 8001C554  ; game: guess_StartPadVibration
    nop                                ; 8001C558
L_8001C55C:
    lw ra,0x1C(sp)                     ; 8001C55C
    lw s2,0x14(sp)                     ; 8001C560
    lw s1,0x18(sp)                     ; 8001C564
    jr ra                              ; 8001C568
    addiu sp,sp,0x20                   ; 8001C56C
LoadSequencer:
    lbu t0,0xE(s0)                     ; 8001C570
    lui t1,0x800C                      ; 8001C574
    beq t0,zero,LoadExit               ; 8001C578
    lhu t2,-0x6610(t1)                 ; 8001C57C  [0x800B99F0 game sub-mode]
    lhu t4,-0x65F8(t1)                 ; 8001C580  [0x800B9A08 current zone]
    addiu t3,t2,-0x8                   ; 8001C584
    sltiu t3,t3,0x2                    ; 8001C588
    beq t3,zero,LoadExit               ; 8001C58C
    sll a0,t0,11                       ; 8001C590
    lui t5,0x8020                      ; 8001C594
    addiu t5,t5,-0x7800                ; 8001C598  [0x801F8800]
    addu a0,a0,t5                      ; 8001C59C
    lhu t6,0x24(a0)                    ; 8001C5A0
    nop                                ; 8001C5A4
    bne t6,t4,LoadExit                 ; 8001C5A8
    addiu a1,zero,0x2                  ; 8001C5AC
    addiu a2,zero,0xE                  ; 8001C5B0
    addiu a3,zero,0x1                  ; 8001C5B4
    j LoadTransition                   ; 8001C5B8
    addiu t3,t2,-0x9                   ; 8001C5BC
LoadExit:
    jr ra                              ; 8001C5C0
    nop                                ; 8001C5C4
LoadLoop:
    lui t0,0x8002                      ; 8001C5C8
    addiu t0,t0,-0x3904                ; 8001C5CC  [0x8001C6FC]
    lui t1,0x8002                      ; 8001C5D0
    addiu t1,t1,-0x38CC                ; 8001C5D4  [0x8001C734]
    or t2,zero,zero                    ; 8001C5D8
    or t3,a0,zero                      ; 8001C5DC
L_8001C5E0:
    lw t4,0x0(t0)                      ; 8001C5E0  [0x80020000]
    lhu t5,0x0(t1)                     ; 8001C5E4  [0x80020000]
    sltu t6,t2,a1                      ; 8001C5E8
    bne t6,zero,L_8001C628             ; 8001C5EC
    sltu t6,t2,a2                      ; 8001C5F0
    beq t6,zero,L_8001C628             ; 8001C5F4
    or v0,t4,zero                      ; 8001C5F8
    beq a3,zero,L_8001C60C             ; 8001C5FC
    or v1,t3,zero                      ; 8001C600
    or v0,t3,zero                      ; 8001C604
    or v1,t4,zero                      ; 8001C608
L_8001C60C:
    or t9,t5,zero                      ; 8001C60C
L_8001C610:
    lbu t6,0x0(v0)                     ; 8001C610
    addiu t9,t9,-0x1                   ; 8001C614
    sb t6,0x0(v1)                      ; 8001C618
    addiu v0,v0,0x1                    ; 8001C61C
    bne t9,zero,L_8001C610             ; 8001C620
    addiu v1,v1,0x1                    ; 8001C624
L_8001C628:
    addu t3,t3,t5                      ; 8001C628
    addiu t2,t2,0x1                    ; 8001C62C
    addiu t0,t0,0x4                    ; 8001C630  [0x80020004]
    sltiu t6,t2,0xE                    ; 8001C634
    bne t6,zero,L_8001C5E0             ; 8001C638
    addiu t1,t1,0x2                    ; 8001C63C  [0x80020002]
    jr ra                              ; 8001C640
    nop                                ; 8001C644
L_8001C648:
    bne a0,zero,L_8001C678             ; 8001C648
    lui t0,0x8002                      ; 8001C64C
    addiu t0,t0,-0x3850                ; 8001C650  [0x8001C7B0]
    lw t1,0x0(t0)                      ; 8001C654  [0x80020000]
    lw t2,0x4(t0)                      ; 8001C658  [0x80020004]
    lw t3,0x8(t0)                      ; 8001C65C  [0x80020008]
    lw t4,0xC(t0)                      ; 8001C660  [0x8002000C]
    sw t1,0x0(a1)                      ; 8001C664
    sw t2,0x4(a1)                      ; 8001C668
    sw t3,0x8(a1)                      ; 8001C66C
    jr ra                              ; 8001C670
    sw t4,0xC(a1)                      ; 8001C674
L_8001C678:
    addiu a0,a0,-0x1                   ; 8001C678
    lbu t1,0x1(s0)                     ; 8001C67C
    lui t2,0x2020                      ; 8001C680
    ori t2,t2,0x2020                   ; 8001C684  [0x20202020]
    bne t1,a0,L_8001C698               ; 8001C688
    sw t2,0x0(a1)                      ; 8001C68C
    addiu t3,zero,0x2D                 ; 8001C690
    sb t3,0x0(a1)                      ; 8001C694
L_8001C698:
    sll t1,a0,2                        ; 8001C698
    lui t0,0x8002                      ; 8001C69C
    addiu t0,t0,-0x38B0                ; 8001C6A0  [0x8001C750]
    addu t0,t0,t1                      ; 8001C6A4
    lw t3,0x0(t0)                      ; 8001C6A8
    lw t5,0x2C(t0)                     ; 8001C6AC
    lbu t7,0x3(s0)                     ; 8001C6B0
    addiu t6,zero,0x8                  ; 8001C6B4
    sw t3,0x4(a1)                      ; 8001C6B8
    bne a0,t6,L_8001C6C8               ; 8001C6BC
    sll t7,t7,8                        ; 8001C6C0
    addu t5,t5,t7                      ; 8001C6C4
L_8001C6C8:
    bne t5,zero,L_8001C6F0             ; 8001C6C8
    lbu t4,0x2(s0)                     ; 8001C6CC
    nop                                ; 8001C6D0
    srlv t4,t4,a0                      ; 8001C6D4
    andi t4,t4,0x1                     ; 8001C6D8
    sll t4,t4,2                        ; 8001C6DC
    lui t0,0x8002                      ; 8001C6E0
    addiu t0,t0,-0x3858                ; 8001C6E4  [0x8001C7A8]
    addu t0,t0,t4                      ; 8001C6E8
    lw t5,0x0(t0)                      ; 8001C6EC
L_8001C6F0:
    sb zero,0xC(a1)                    ; 8001C6F0
    jr ra                              ; 8001C6F4
    sw t5,0x8(a1)                      ; 8001C6F8
SlotRegionTable:
    .word 0x80078E50                   ; 8001C6FC
    .word 0x800B9A08                   ; 8001C700
    .word 0x80078E78                   ; 8001C704
    .word 0x800A6588                   ; 8001C708
    .word 0x800AE648                   ; 8001C70C
    .word 0x800BA1B8                   ; 8001C710
    .word 0x800BA2B8                   ; 8001C714
    .word 0x80126948                   ; 8001C718
    .word 0x80126B58                   ; 8001C71C
    .word 0x801270C4                   ; 8001C720
    .word 0x801152A0                   ; 8001C724
    .word 0x800AFAF8                   ; 8001C728
    .word 0x800AFB1C                   ; 8001C72C
    .word 0x80078980                   ; 8001C730
SlotRegionSizes:
    .word 0x00060024                   ; 8001C734
    .word 0x00800098                   ; 8001C738
    .word 0x01000040                   ; 8001C73C
    .word 0x02100060                   ; 8001C740
    .word 0x000202B2                   ; 8001C744
    .word 0x00080002                   ; 8001C748
    .word 0x00040014                   ; 8001C74C
MenuText:
    .word 0x20534F50                   ; 8001C750  "POS "
    .word 0x20445053                   ; 8001C754  "SPD "
    .word 0x20444E47                   ; 8001C758  "GND "
    .word 0x20474E52                   ; 8001C75C  "RNG "
    .word 0x45564153                   ; 8001C760  "SAVE"
    .word 0x44414F4C                   ; 8001C764  "LOAD"
    .word 0x45564153                   ; 8001C768  "SAVE"
    .word 0x44414F4C                   ; 8001C76C  "LOAD"
    .word 0x544F4C53                   ; 8001C770  "SLOT"
    .word 0x55424544                   ; 8001C774  "DEBU"
    .word 0x4C544954                   ; 8001C778  "TITL"
    .word 0x00000000                   ; 8001C77C
    .word 0x00000000                   ; 8001C780
    .word 0x00000000                   ; 8001C784
    .word 0x00000000                   ; 8001C788
    .word 0x00003120                   ; 8001C78C  " 1.."
    .word 0x00003120                   ; 8001C790  " 1.."
    .word 0x00003220                   ; 8001C794  " 2.."
    .word 0x00003220                   ; 8001C798  " 2.."
    .word 0x00003120                   ; 8001C79C  " 1.."
    .word 0x00000047                   ; 8001C7A0  "G..."
    .word 0x00000045                   ; 8001C7A4  "E..."
    .word 0x0046464F                   ; 8001C7A8  "OFF."
    .word 0x004E4F20                   ; 8001C7AC  " ON."
    .word 0x43415250                   ; 8001C7B0  "PRAC"
    .word 0x45434954                   ; 8001C7B4  "TICE"
    .word 0x4E454D20                   ; 8001C7B8  " MEN"
    .word 0x00000055                   ; 8001C7BC  "U..."
PracticeNew:
    lbu t0,0xB(s0)                     ; 8001C7C0
    lui t1,0x800C                      ; 8001C7C4
    beq t0,zero,L_8001C7F4             ; 8001C7C8
    lbu t2,-0x65ED(t1)                 ; 8001C7CC  [0x800B9A13 guess_g_ActiveMenu]
    nop                                ; 8001C7D0
    bne t2,zero,L_8001C7F4             ; 8001C7D4
    lhu t3,-0x6610(t1)                 ; 8001C7D8  [0x800B99F0 game sub-mode]
    addiu t4,zero,0x9                  ; 8001C7DC
    bne t3,t4,L_8001C7F4               ; 8001C7E0
    nop                                ; 8001C7E4
    sb zero,0xB(s0)                    ; 8001C7E8
    j 0x80011818                       ; 8001C7EC
    addiu a0,zero,0x7                  ; 8001C7F0
L_8001C7F4:
    j LoadSequencer                    ; 8001C7F4
    nop                                ; 8001C7F8
LoadTransition:
    lui t5,0x800A                      ; 8001C7FC
    lbu t5,0x4F50(t5)                  ; 8001C800  [0x800A4F50]
    j RoomRestartList                  ; 8001C804
    nop                                ; 8001C808

; -----------------------------------------------------------------------------
; CAVE 0x80028694-0x80028A2F (base Practice)
;   One unreferenced game function.
;   PadHook body: menu input, combos, input masking so combo buttons never reach the game, L3 handling, position save/load.
; -----------------------------------------------------------------------------
.org 0x80028694
PadHook:
    addiu sp,sp,-0x30                  ; 80028694
    sw ra,0x2C(sp)                     ; 80028698
    sw a0,0x28(sp)                     ; 8002869C
    sw zero,0x20(sp)                   ; 800286A0
    andi t0,a0,0x40                    ; 800286A4
    bne t0,zero,L_80028864             ; 800286A8
    nop                                ; 800286AC
    jal sub_80028978                   ; 800286B0
    nop                                ; 800286B4
    lhu t0,0x3A(a0)                    ; 800286B8
    lhu t1,0x32(a0)                    ; 800286BC
    andi t0,t0,0xFDFF                  ; 800286C0
    sh t0,0x3A(a0)                     ; 800286C4
    lui t0,0x800C                      ; 800286C8
    sw t1,0x24(sp)                     ; 800286CC
    lhu t0,-0x65F8(t0)                 ; 800286D0  [0x800B9A08 current zone]
    nop                                ; 800286D4
    sltiu t2,t0,0x1000                 ; 800286D8
    bne t2,zero,L_80028864             ; 800286DC
    nop                                ; 800286E0
    lw a0,0x24(sp)                     ; 800286E4
    addiu a1,zero,0x801                ; 800286E8
    lui t4,0x8003                      ; 800286EC
    addiu t4,t4,-0x7736                ; 800286F0  [0x800288CA]
    addiu a2,t4,0x2                    ; 800286F4  [0x80030002]
    bgezal zero,L_8002887C             ; 800286F8
    nop                                ; 800286FC
    beq v0,zero,L_80028728             ; 80028700
    lw t0,0x20(sp)                     ; 80028704
    nop                                ; 80028708
    ori t0,t0,0x801                    ; 8002870C  [0x800C0801]
    sw t0,0x20(sp)                     ; 80028710
    addiu t0,zero,0x1                  ; 80028714
    bne v0,t0,L_80028728               ; 80028718
    nop                                ; 8002871C
    jal StateCombos                    ; 80028720
    nop                                ; 80028724
L_80028728:
    lw a0,0x24(sp)                     ; 80028728
    addiu a1,zero,0x101                ; 8002872C
    lui t4,0x8003                      ; 80028730
    addiu t4,t4,-0x7736                ; 80028734  [0x800288CA]
    addiu a2,t4,0x3                    ; 80028738  [0x80030003]
    bgezal zero,L_8002887C             ; 8002873C
    nop                                ; 80028740
    beq v0,zero,L_8002876C             ; 80028744
    lw t0,0x20(sp)                     ; 80028748
    nop                                ; 8002874C
    ori t0,t0,0x101                    ; 80028750  [0x800C0101]
    sw t0,0x20(sp)                     ; 80028754
    addiu t0,zero,0x1                  ; 80028758
    bne v0,t0,L_8002876C               ; 8002875C
    nop                                ; 80028760
    jal sub_8001940C                   ; 80028764
    nop                                ; 80028768
L_8002876C:
    lw a0,0x24(sp)                     ; 8002876C
    addiu a1,zero,0x104                ; 80028770
    lui t4,0x8003                      ; 80028774
    addiu t4,t4,-0x7736                ; 80028778  [0x800288CA]
    addiu a2,t4,0x4                    ; 8002877C  [0x80030004]
    bgezal zero,L_8002887C             ; 80028780
    nop                                ; 80028784
    beq v0,zero,L_800287B0             ; 80028788
    lw t0,0x20(sp)                     ; 8002878C
    nop                                ; 80028790
    ori t0,t0,0x104                    ; 80028794  [0x800C0104]
    sw t0,0x20(sp)                     ; 80028798
    addiu t0,zero,0x1                  ; 8002879C
    bne v0,t0,L_800287B0               ; 800287A0
    nop                                ; 800287A4
    jal sub_80019498                   ; 800287A8
    nop                                ; 800287AC
L_800287B0:
    lw a0,0x24(sp)                     ; 800287B0
    addiu a1,zero,0x808                ; 800287B4
    lui t4,0x8003                      ; 800287B8
    addiu t4,t4,-0x7736                ; 800287BC  [0x800288CA]
    addiu a2,t4,0x0                    ; 800287C0  [0x80030000]
    bgezal zero,L_8002887C             ; 800287C4
    nop                                ; 800287C8
    beq v0,zero,L_800287F4             ; 800287CC
    lw t0,0x20(sp)                     ; 800287D0
    nop                                ; 800287D4
    ori t0,t0,0x808                    ; 800287D8  [0x800C0808]
    sw t0,0x20(sp)                     ; 800287DC
    addiu t0,zero,0x1                  ; 800287E0
    bne v0,t0,L_800287F4               ; 800287E4
    nop                                ; 800287E8
    jal sub_80019508                   ; 800287EC
    nop                                ; 800287F0
L_800287F4:
    lw a0,0x24(sp)                     ; 800287F4
    addiu a1,zero,0x108                ; 800287F8
    lui t4,0x8003                      ; 800287FC
    addiu t4,t4,-0x7736                ; 80028800  [0x800288CA]
    addiu a2,t4,0x1                    ; 80028804  [0x80030001]
    bgezal zero,L_8002887C             ; 80028808
    nop                                ; 8002880C
    beq v0,zero,L_80028838             ; 80028810
    lw t0,0x20(sp)                     ; 80028814
    nop                                ; 80028818
    ori t0,t0,0x108                    ; 8002881C  [0x800C0108]
    sw t0,0x20(sp)                     ; 80028820
    addiu t0,zero,0x1                  ; 80028824
    bne v0,t0,L_80028838               ; 80028828
    nop                                ; 8002882C
    jal sub_800195DC                   ; 80028830
    nop                                ; 80028834
L_80028838:
    lw a0,0x28(sp)                     ; 80028838
    jal sub_8002D730                   ; 8002883C
    lw t0,0x20(sp)                     ; 80028840
    beq zero,zero,L_80028864           ; 80028844
    nop                                ; 80028848
LoadEntranceStub:
    addiu t0,t0,-0x71B0                ; 8002884C  [0x800B8E50]
    bne t4,t5,L_8001C51C               ; 80028850
    lui t2,0x800B                      ; 80028854
    sb t1,-0x1942(t2)                  ; 80028858  [0x800AE6BE entrance index]
    j L_8001C51C                       ; 8002885C
    sw t0,-0x1950(t2)                  ; 80028860  [0x800AE6B0 guess_g_CurrentEvent]
L_80028864:
    lw ra,0x2C(sp)                     ; 80028864
    addiu sp,sp,0x30                   ; 80028868
    addiu sp,sp,-0x18                  ; 8002886C
    lui v0,0x8008                      ; 80028870
    j 0x80018EA4                       ; 80028874
    nop                                ; 80028878
L_8002887C:
    and t0,a0,a1                       ; 8002887C
    bne t0,a1,L_800288B8               ; 80028880
    nop                                ; 80028884
    lbu t0,0x0(a2)                     ; 80028888
    nop                                ; 8002888C
    bne t0,zero,L_800288AC             ; 80028890
    nop                                ; 80028894
    addiu t0,zero,0x1                  ; 80028898
    sb t0,0x0(a2)                      ; 8002889C
    addiu v0,zero,0x1                  ; 800288A0
    jr ra                              ; 800288A4
    nop                                ; 800288A8
L_800288AC:
    addiu v0,zero,0x2                  ; 800288AC
    jr ra                              ; 800288B0
    nop                                ; 800288B4
L_800288B8:
    sb zero,0x0(a2)                    ; 800288B8
    or v0,zero,zero                    ; 800288BC
    jr ra                              ; 800288C0
    nop                                ; 800288C4
    nop                                ; 800288C8
    nop                                ; 800288CC
sub_800288D0:
    or v0,zero,zero                    ; 800288D0
    addiu t2,zero,0xAC                 ; 800288D4
L_800288D8:
    lw t0,0x0(a0)                      ; 800288D8
    nop                                ; 800288DC
    xor v0,v0,t0                       ; 800288E0
    beq a1,zero,L_800288F4             ; 800288E4
    nop                                ; 800288E8
    sw t0,0x0(a1)                      ; 800288EC
    addiu a1,a1,0x4                    ; 800288F0
L_800288F4:
    addiu a0,a0,0x4                    ; 800288F4
    addiu t2,t2,-0x1                   ; 800288F8  [0x800AFFFF]
    bne t2,zero,L_800288D8             ; 800288FC

.org 0x80028904
    lhu t0,0x0(a0)                     ; 80028904
    nop                                ; 80028908
    xor v0,v0,t0                       ; 8002890C
    beq a1,zero,L_8002891C             ; 80028910
    nop                                ; 80028914
    sh t0,0x0(a1)                      ; 80028918
L_8002891C:
    jr ra                              ; 8002891C
    nop                                ; 80028920
sub_80028924:
    lui t0,0x8012                      ; 80028924
    lw t0,0x6B78(t0)                   ; 80028928  [0x80126B78]
    lui t2,0x8011                      ; 8002892C
    lhu t2,0x52A0(t2)                  ; 80028930  [0x801152A0]
    lhu t1,0x12(t0)                    ; 80028934  [0x80120012]
    lui t4,0x8020                      ; 80028938
    sh t2,-0x3D3A(t4)                  ; 8002893C  [0x801FC2C6 quick-save buffer +0x2C6]
    sh t1,-0x3D3C(t4)                  ; 80028940  [0x801FC2C4 quick-save buffer +0x2C4]
    xor v0,v0,t1                       ; 80028944
    xor v0,v0,t2                       ; 80028948
    lw t5,0x34(t0)                     ; 8002894C  [0x80120034]
    lw t6,0x38(t0)                     ; 80028950  [0x80120038]
    lw t7,0x3C(t0)                     ; 80028954  [0x8012003C]
    sw t5,-0x4020(t4)                  ; 80028958  [0x801FBFE0]
    lw t5,0x40(t0)                     ; 8002895C  [0x80120040]
    sw t6,-0x401C(t4)                  ; 80028960  [0x801FBFE4]
    lw t6,0x44(t0)                     ; 80028964  [0x80120044]
    sw t7,-0x4018(t4)                  ; 80028968  [0x801FBFE8]
    sw t5,-0x4014(t4)                  ; 8002896C  [0x801FBFEC]
    jr ra                              ; 80028970
.if PRACTICE_V1013
    sw t6,-0x1010(t4)                  ; 80028974  [0x801FEFF0]  position save, 5th model word (v1.0.13: wrong address 0x801FEFF0; fixed in v1.0.14)
.else
    sw t6,-0x4010(t4)                  ; 80028974  [0x801FBFF0]  position save, 5th model word (v1.0.13: wrong address 0x801FEFF0; fixed in v1.0.14)
.endif
.org 0x80028978
sub_80028978:
    lui t7,0x800C                      ; 80028978
    lhu t8,-0x6622(t7)                 ; 8002897C  [0x800B99DE game mode]
    lhu t7,-0x65F8(t7)                 ; 80028980  [0x800B9A08 current zone]
    lui t9,0x8020                      ; 80028984
    addiu t6,zero,0xB                  ; 80028988
    bne t8,t6,L_80028A04               ; 8002898C
    sltiu t6,t7,0x1000                 ; 80028990
    bne t6,zero,L_80028A04             ; 80028994
    lhu t3,0x2A(a0)                    ; 80028998
    j L3PauseGuard                     ; 8002899C
    lbu t1,-0x5000(t9)                 ; 800289A0  [0x801FB000 Practice state]
L_800289A4:
    nor t0,t0,zero                     ; 800289A4
    and t0,t0,t3                       ; 800289A8
.if MENU_L1L3
    j MenuL1L3                         ; 800289AC
    sh t3,-0x4FF8(t9)                  ; 800289B0  [0x801FB008 Practice state +0x8]
.else
    andi t2,t0,0x200                   ; 800289AC
    beq t2,zero,L_800289C0             ; 800289B0
.endif
.org 0x800289B4
    sh t3,-0x4FF8(t9)                  ; 800289B4
L_800289B8:
    xori t1,t1,0x1                     ; 800289B8
    sb t1,-0x5000(t9)                  ; 800289BC
L_800289C0:
    lhu t5,-0x4FF4(t9)                 ; 800289C0
    xor t0,t0,t2                       ; 800289C4
    or t5,t5,t0                        ; 800289C8
    sh t5,-0x4FF4(t9)                  ; 800289CC
    lhu t6,-0x3D18(t9)                 ; 800289D0
    bne t1,zero,L_800289F0             ; 800289D4
    andi t4,t3,0x804                   ; 800289D8
    xori t4,t4,0x804                   ; 800289DC
    bne t4,zero,L_80028A08             ; 800289E0
    ori t6,t6,0x804                    ; 800289E4
    jr ra                              ; 800289E8
    sh t6,-0x3D18(t9)                  ; 800289EC
L_800289F0:
    sh zero,0x32(a0)                   ; 800289F0
    or t6,t6,t3                        ; 800289F4
    sh t6,-0x3D18(t9)                  ; 800289F8
    jr ra                              ; 800289FC
    sh zero,0x3A(a0)                   ; 80028A00
L_80028A04:
    sb zero,-0x5000(t9)                ; 80028A04
L_80028A08:
    jr ra                              ; 80028A08
    nop                                ; 80028A0C
L_80028A10:
    sb zero,0x0(s0)                    ; 80028A10
    addiu t0,zero,0x1                  ; 80028A14
    j L_8002C64C                       ; 80028A18
    sb t0,0xB(s0)                      ; 80028A1C
PositionSnapshot:
    nop                                ; 80028A20
    nop                                ; 80028A24
    nop                                ; 80028A28

; -----------------------------------------------------------------------------
; CAVE 0x8002C410-0x8002C8BB (base Practice)
;   One game function that overlays call every frame; it is kept as the per-frame Practice entry (PracticeFrame).
;   Menu drawing, HUD text (POS/SPD/GND/RNG/EXP/SWS RNG), hotkeys, SlotWriteSync at 0x8002C870.
; -----------------------------------------------------------------------------
.org 0x8002C410
PracticeFrame:
    addiu sp,sp,-0x28                  ; 8002C410
    sw ra,0x24(sp)                     ; 8002C414
    sw s0,0x10(sp)                     ; 8002C418
    sw s1,0x14(sp)                     ; 8002C41C
    sw s2,0x18(sp)                     ; 8002C420
    sw s3,0x1C(sp)                     ; 8002C424
    sw s4,0x20(sp)                     ; 8002C428
    lui t0,0x800C                      ; 8002C42C
    lhu t1,-0x65F8(t0)                 ; 8002C430  [0x800B9A08 current zone]
    lhu t2,-0x6622(t0)                 ; 8002C434  [0x800B99DE game mode]
    sltiu t1,t1,0x1000                 ; 8002C438
    bne t1,zero,L_8002C64C             ; 8002C43C
    addiu t3,zero,0xB                  ; 8002C440
    bne t2,t3,L_8002C64C               ; 8002C444
    lui s0,0x8020                      ; 8002C448
    addiu s0,s0,-0x5000                ; 8002C44C  [0x801FB000 Practice state]
    jal EventRestartWatch              ; 8002C450
    nop                                ; 8002C454
    lbu t1,0x0(s0)                     ; 8002C458  [0x80200000]
    lhu t0,0xC(s0)                     ; 8002C45C  [0x8020000C]
    beq t1,zero,L_8002C510             ; 8002C460
    sh zero,0xC(s0)                    ; 8002C464  [0x8020000C]
    jal Menu_Nav                       ; 8002C468
    andi t2,t0,0xA040                  ; 8002C46C
    j L_8002C4A4                       ; 8002C470

.org 0x8002C478
    addiu t4,t4,-0x1                   ; 8002C478
    beq t5,zero,L_8002C488             ; 8002C47C
    andi t2,t0,0xA040                  ; 8002C480
    addiu t4,t4,0x1                    ; 8002C484
L_8002C488:
    bgez t4,L_8002C498                 ; 8002C488
    sltiu t6,t4,0xD                    ; 8002C48C
    addiu t4,zero,0xC                  ; 8002C490
    addiu t6,zero,0x1                  ; 8002C494
L_8002C498:
    bne t6,zero,L_8002C4A4             ; 8002C498

.org 0x8002C4A0
    or t4,zero,zero                    ; 8002C4A0
L_8002C4A4:
    sb t4,0x1(s0)                      ; 8002C4A4
    beq t2,zero,L_8002C4FC             ; 8002C4A8
    sltiu t6,t4,0x4                    ; 8002C4AC
    bne t6,zero,L_8002C4E8             ; 8002C4B0
    addiu t6,zero,0x9                  ; 8002C4B4
    beq t4,t6,L_80028A10               ; 8002C4B8
    addiu t6,zero,0x8                  ; 8002C4BC
    bne t4,t6,L_8002C4D8               ; 8002C4C0
    lbu t5,0x3(s0)                     ; 8002C4C4
    nop                                ; 8002C4C8
    xori t5,t5,0x1                     ; 8002C4CC
    beq zero,zero,L_8002C4FC           ; 8002C4D0
    sb t5,0x3(s0)                      ; 8002C4D4
L_8002C4D8:
    jal Exp_Toggle                     ; 8002C4D8
    or a0,t4,zero                      ; 8002C4DC
    beq zero,zero,L_8002C550           ; 8002C4E0
    nop                                ; 8002C4E4
L_8002C4E8:
    lbu t5,0x2(s0)                     ; 8002C4E8
    addiu t6,zero,0x1                  ; 8002C4EC
    sllv t6,t6,t4                      ; 8002C4F0
    xor t5,t5,t6                       ; 8002C4F4
    sb t5,0x2(s0)                      ; 8002C4F8
L_8002C4FC:
    andi t2,t0,0x30                    ; 8002C4FC
    beq t2,zero,L_8002C550             ; 8002C500
    nop                                ; 8002C504
    beq zero,zero,L_8002C550           ; 8002C508
    sb zero,0x0(s0)                    ; 8002C50C
L_8002C510:
    lbu t4,0x3(s0)                     ; 8002C510
    andi t2,t0,0x400                   ; 8002C514
    sll t4,t4,1                        ; 8002C518
    bne t2,zero,L_8002C548             ; 8002C51C
    addiu a0,t4,0x5                    ; 8002C520
    andi t2,t0,0x804                   ; 8002C524
    beq t2,zero,L_8002C550             ; 8002C528
    lui t3,0x8008                      ; 8002C52C
    lhu t3,-0x723E(t3)                 ; 8002C530  [0x80078DC2 pad buttons (game pad block)]
    addiu a0,t4,0x4                    ; 8002C534
    andi t3,t3,0x804                   ; 8002C538
    xori t3,t3,0x804                   ; 8002C53C
    bne t3,zero,L_8002C550             ; 8002C540
    nop                                ; 8002C544
L_8002C548:
    jal SaveLoadEntry                  ; 8002C548
    nop                                ; 8002C54C
L_8002C550:
    or s1,zero,zero                    ; 8002C550
    addiu s2,zero,0xC                  ; 8002C554
L_8002C558:
    sll t0,s1,4                        ; 8002C558
    sll t1,s1,5                        ; 8002C55C
    addu t0,t0,t1                      ; 8002C560
    addu s3,s0,t0                      ; 8002C564
    addiu s3,s3,0x80                   ; 8002C568
    sltiu t0,s1,0x4                    ; 8002C56C
    beq t0,zero,L_8002C5A4             ; 8002C570
    lbu t1,0x2(s0)                     ; 8002C574
    nop                                ; 8002C578
    srlv t1,t1,s1                      ; 8002C57C
    andi t1,t1,0x1                     ; 8002C580
    beq t1,zero,L_8002C620             ; 8002C584
    or a0,s1,zero                      ; 8002C588
    jal sub_8002C6C4                   ; 8002C58C
    or a1,s3,zero                      ; 8002C590
    lui s4,0x8                         ; 8002C594
    or s4,s4,s2                        ; 8002C598
    beq zero,zero,L_8002C5D8           ; 8002C59C
    addiu s2,s2,0xA                    ; 8002C5A0
L_8002C5A4:
    lbu t1,0x0(s0)                     ; 8002C5A4
    addiu a0,s1,-0x3                   ; 8002C5A8
    beq t1,zero,L_8002C620             ; 8002C5AC

.org 0x8002C5B4
    jal Exp_MenuText                   ; 8002C5B4
    or a1,s3,zero                      ; 8002C5B8
    jal Menu_RowY                      ; 8002C5BC

.org 0x8002C5C4
    sll t2,t2,2                        ; 8002C5C4
    addu t2,t2,t3                      ; 8002C5C8
    addiu t2,t2,0x3C                   ; 8002C5CC
    lui s4,0x60                        ; 8002C5D0
    or s4,s4,t2                        ; 8002C5D4
L_8002C5D8:
    jal sub_8002C670                   ; 8002C5D8
    nop                                ; 8002C5DC
    bne v0,zero,L_8002C610             ; 8002C5E0
    nop                                ; 8002C5E4
    jal 0x8001544C                     ; 8002C5E8
    nop                                ; 8002C5EC
    beq v0,zero,L_8002C63C             ; 8002C5F0
    addiu t0,zero,0x1                  ; 8002C5F4
    sh t0,0x0(v0)                      ; 8002C5F8
    sw s3,0x8(v0)                      ; 8002C5FC
    sh zero,0xC(v0)                    ; 8002C600
    sll t1,s1,2                        ; 8002C604
    addu t1,t1,s0                      ; 8002C608
.if INPUT_DISPLAY
    sw v0,0x400(t1)                    ; 8002C60C
.else
    sw v0,0x3B0(t1)                    ; 8002C60C
.endif
.org 0x8002C610
L_8002C610:
    srl t0,s4,16                       ; 8002C610
    sh t0,0x2(v0)                      ; 8002C614
    beq zero,zero,L_8002C63C           ; 8002C618
    sh s4,0x4(v0)                      ; 8002C61C
L_8002C620:
    j Exp_Hud                          ; 8002C620
    nop                                ; 8002C624
L_8002C628:
    beq v0,zero,L_8002C63C             ; 8002C628
    sll t1,s1,2                        ; 8002C62C
    sh zero,0x0(v0)                    ; 8002C630
    addu t1,t1,s0                      ; 8002C634
.if INPUT_DISPLAY
    sw zero,0x400(t1)                  ; 8002C638
.else
    sw zero,0x3B0(t1)                  ; 8002C638
.endif
.org 0x8002C63C
L_8002C63C:
    addiu s1,s1,0x1                    ; 8002C63C
.if INPUT_DISPLAY
    sltiu t0,s1,0x12                   ; 8002C640
.else
    sltiu t0,s1,0x11                   ; 8002C640
.endif
.org 0x8002C644
    bne t0,zero,L_8002C558             ; 8002C644
    nop                                ; 8002C648
L_8002C64C:
    lw s0,0x10(sp)                     ; 8002C64C
    lw s1,0x14(sp)                     ; 8002C650
    lw s2,0x18(sp)                     ; 8002C654
    lw s3,0x1C(sp)                     ; 8002C658
    lw s4,0x20(sp)                     ; 8002C65C
    lw ra,0x24(sp)                     ; 8002C660
    addiu sp,sp,0x28                   ; 8002C664
    j L_80038958                       ; 8002C668
    nop                                ; 8002C66C
sub_8002C670:
    sll t0,s1,2                        ; 8002C670
    addu t0,t0,s0                      ; 8002C674
.if INPUT_DISPLAY
    lw v0,0x400(t0)                    ; 8002C678
.else
    lw v0,0x3B0(t0)                    ; 8002C678
.endif
.org 0x8002C67C
    lui t1,0x800C                      ; 8002C67C
    addiu t1,t1,-0x6C28                ; 8002C680  [0x800B93D8]
    sltu t2,v0,t1                      ; 8002C684
    bne t2,zero,L_8002C6B8             ; 8002C688
    addiu t1,t1,0x400                  ; 8002C68C  [0x800C0400]
    sltu t2,v0,t1                      ; 8002C690
    beq t2,zero,L_8002C6B8             ; 8002C694
    nop                                ; 8002C698
    lh t3,0x0(v0)                      ; 8002C69C
    lw t4,0x8(v0)                      ; 8002C6A0
    addiu t2,zero,0x1                  ; 8002C6A4
    bne t3,t2,L_8002C6B8               ; 8002C6A8
    nop                                ; 8002C6AC
    beq t4,s3,L_8002C6BC               ; 8002C6B0

.org 0x8002C6B8
L_8002C6B8:
    or v0,zero,zero                    ; 8002C6B8
L_8002C6BC:
    jr ra                              ; 8002C6BC

.org 0x8002C6C4
sub_8002C6C4:
    addiu sp,sp,-0x18                  ; 8002C6C4
    sw ra,0x14(sp)                     ; 8002C6C8
    lui t0,0x8003                      ; 8002C6CC
    addiu t0,t0,-0x37AC                ; 8002C6D0  [0x8002C854]
    sll t1,a0,2                        ; 8002C6D4
    addu t0,t0,t1                      ; 8002C6D8
    lw t2,0x0(t0)                      ; 8002C6DC
    addiu t3,zero,0x3                  ; 8002C6E0
    sw t2,0x0(a1)                      ; 8002C6E4
    beq a0,t3,L_8002C73C               ; 8002C6E8
    addiu a1,a1,0x4                    ; 8002C6EC
    lui a2,0x8003                      ; 8002C6F0
    addiu a2,a2,-0x379C                ; 8002C6F4  [0x8002C864]
    sll t1,a0,2                        ; 8002C6F8
    addu a2,a2,t1                      ; 8002C6FC
L_8002C700:
    lbu t0,0x0(a2)                     ; 8002C700
    lui t1,0x8012                      ; 8002C704
    addiu t2,zero,0xFF                 ; 8002C708
    beq t0,t2,L_8002C7BC               ; 8002C70C
    addiu t1,t1,0x6B58                 ; 8002C710  [0x80126B58 player actor]
    addu t1,t1,t0                      ; 8002C714
    lh a0,0x0(t1)                      ; 8002C718
    xori t3,t0,0x2E                    ; 8002C71C
    bne t3,zero,L_8002C72C             ; 8002C720
    addiu a2,a2,0x1                    ; 8002C724
    subu a0,zero,a0                    ; 8002C728
L_8002C72C:
    jal SpdOnGround                    ; 8002C72C
    nop                                ; 8002C730
    beq zero,zero,L_8002C700           ; 8002C734
    nop                                ; 8002C738
L_8002C73C:
    lui t0,0x8008                      ; 8002C73C
    lw a0,-0x7680(t0)                  ; 8002C740  [0x80078980]
    lw a3,0x4(s0)                      ; 8002C744
    sw a0,0x4(s0)                      ; 8002C748
    jal sub_8002C81C                   ; 8002C74C
    or t8,a0,zero                      ; 8002C750
    lui t5,0x41C6                      ; 8002C754
    ori t5,t5,0x4E6D                   ; 8002C758  [0x41C64E6D]
    or t6,zero,zero                    ; 8002C75C
L_8002C760:
    beq a3,t8,L_8002C798               ; 8002C760
    nop                                ; 8002C764
    multu a3,t5                        ; 8002C768
    mflo a3                            ; 8002C76C
    addiu t6,t6,0x1                    ; 8002C770
    addiu a3,a3,0x3039                 ; 8002C774
    sltiu t7,t6,0x64                   ; 8002C778
    bne t7,zero,L_8002C760             ; 8002C77C
    nop                                ; 8002C780
    addiu t0,zero,0x2D                 ; 8002C784
    sb t0,0x0(a1)                      ; 8002C788
    sb t0,0x1(a1)                      ; 8002C78C
    beq zero,zero,L_8002C7BC           ; 8002C790
    addiu a1,a1,0x2                    ; 8002C794
L_8002C798:
    addiu t7,zero,0xA                  ; 8002C798
    divu t6,t7                         ; 8002C79C
    mflo t0                            ; 8002C7A0
    mfhi t1                            ; 8002C7A4
    addiu t0,t0,0x30                   ; 8002C7A8
    addiu t1,t1,0x30                   ; 8002C7AC
    sb t0,0x0(a1)                      ; 8002C7B0
    sb t1,0x1(a1)                      ; 8002C7B4
    addiu a1,a1,0x2                    ; 8002C7B8
L_8002C7BC:
    sb zero,0x0(a1)                    ; 8002C7BC
    lw ra,0x14(sp)                     ; 8002C7C0
    addiu sp,sp,0x18                   ; 8002C7C4
    jr ra                              ; 8002C7C8
    nop                                ; 8002C7CC
L_8002C7D0:
    bgez a0,L_8002C7E0                 ; 8002C7D0
    addiu t1,zero,0x20                 ; 8002C7D4
    addiu t1,zero,0x2D                 ; 8002C7D8
    subu a0,zero,a0                    ; 8002C7DC
L_8002C7E0:
    sb t1,0x0(a1)                      ; 8002C7E0
    addiu t2,a1,0x5                    ; 8002C7E4
    addiu t3,zero,0xA                  ; 8002C7E8
L_8002C7EC:
    divu a0,t3                         ; 8002C7EC
    mfhi t4                            ; 8002C7F0
    mflo a0                            ; 8002C7F4
    addiu t4,t4,0x30                   ; 8002C7F8
    sb t4,0x0(t2)                      ; 8002C7FC
    addiu t2,t2,-0x1                   ; 8002C800
    bne t2,a1,L_8002C7EC               ; 8002C804
    nop                                ; 8002C808
    addiu t1,zero,0x20                 ; 8002C80C
    sb t1,0x6(a1)                      ; 8002C810
    jr ra                              ; 8002C814
    addiu a1,a1,0x7                    ; 8002C818
sub_8002C81C:
    addiu t2,a1,0x7                    ; 8002C81C
L_8002C820:
    andi t0,a0,0xF                     ; 8002C820
    sltiu t1,t0,0xA                    ; 8002C824
    bne t1,zero,L_8002C834             ; 8002C828
    addiu t0,t0,0x30                   ; 8002C82C
    addiu t0,t0,0x7                    ; 8002C830
L_8002C834:
    sb t0,0x0(t2)                      ; 8002C834
    srl a0,a0,4                        ; 8002C838
    bne t2,a1,L_8002C820               ; 8002C83C
    addiu t2,t2,-0x1                   ; 8002C840
    addiu t0,zero,0x20                 ; 8002C844
    sb t0,0x8(a1)                      ; 8002C848
    jr ra                              ; 8002C84C
    addiu a1,a1,0x9                    ; 8002C850
HudText:
    .word 0x20534F50                   ; 8002C854  "POS "
    .word 0x20445053                   ; 8002C858  "SPD "
    .word 0x20444E47                   ; 8002C85C  "GND "
    .word 0x20474E52                   ; 8002C860  "RNG "
    .word 0xFF9C9A98                   ; 8002C864
    .word 0x00FF362E                   ; 8002C868
    .word 0xFFA4A2A0                   ; 8002C86C
SlotWriteSync:
    addiu sp,sp,-0x18                  ; 8002C870
    sw ra,0x10(sp)                     ; 8002C874
    jal PracticeInit                   ; 8002C878
    nop                                ; 8002C87C
    lui t0,0x800C                      ; 8002C880
    lhu t0,-0x6610(t0)                 ; 8002C884  [0x800B99F0 game sub-mode]
    lui t7,0x8020                      ; 8002C888
    lbu t1,-0x45FF(t7)                 ; 8002C88C  [0x801FBA01 load sync flag]
    addiu t2,zero,0x8                  ; 8002C890
    beq t0,t2,L_8002C8A4               ; 8002C894
    nop                                ; 8002C898
    beq t1,zero,L_8002C8AC             ; 8002C89C

.org 0x8002C8A4
L_8002C8A4:
    jal LoadSync                       ; 8002C8A4
    sb zero,-0x45FF(t7)                ; 8002C8A8
L_8002C8AC:
    lw ra,0x10(sp)                     ; 8002C8AC
    addiu sp,sp,0x18                   ; 8002C8B0

; -----------------------------------------------------------------------------
; CAVE 0x8002D678-0x8002D7F3 (base Practice)
;   Two unreferenced game functions.
;   LoadFade (camera/actor freeze during the fade-in) at 0x8002D768, PracticeInit at 0x8002D7C4.
; -----------------------------------------------------------------------------
.org 0x8002D67C
    sw ra,0x14(sp)                     ; 8002D67C

.org 0x8002D684
    lui t0,0x800C                      ; 8002D684
    lhu t0,-0x65FE(t0)                 ; 8002D688  [0x800B9A02 guess_g_DoubleBufferIndex]
    lui s0,0x8020                      ; 8002D68C
    addiu s0,s0,-0x5000                ; 8002D690  [0x801FB000 Practice state]
    sll t1,t0,2                        ; 8002D694
    sll t0,t0,4                        ; 8002D698
    addu t0,t0,t1                      ; 8002D69C
    lui t1,0x800A                      ; 8002D6A0
    addu t1,t1,t0                      ; 8002D6A4
    lui t2,0x800B                      ; 8002D6A8
    addu t2,t2,t0                      ; 8002D6AC
    lw t2,-0x1844(t2)                  ; 8002D6B0
    lw t3,0x54(s0)                     ; 8002D6B4  [0x80200054]
    sll t5,t0,9                        ; 8002D6B8
    sw t1,0xC(sp)                      ; 8002D6BC
    addu t3,t3,t5                      ; 8002D6C0
    sw t2,0x651C(t1)                   ; 8002D6C4
    lui t4,0x800A                      ; 8002D6C8
    jal PracticeFrame                  ; 8002D6CC
    sw t3,0x5E60(t4)                   ; 8002D6D0  [0x800A5E60]
    lw t1,0xC(sp)                      ; 8002D6D4
    lw t2,0x50(s0)                     ; 8002D6D8  [0x80200050]
    lbu t3,0x0(s0)                     ; 8002D6DC  [0x80200000]
    sw t2,0x651C(t1)                   ; 8002D6E0
    bne t3,zero,L_8002D720             ; 8002D6E4
    lui t4,0x800C                      ; 8002D6E8
    lhu t6,-0x65FC(t4)                 ; 8002D6EC  [0x800B9A04]
    lhu t7,-0x6610(t4)                 ; 8002D6F0  [0x800B99F0 game sub-mode]
    bne t6,zero,L_8002D71C             ; 8002D6F4
    addiu t8,zero,0x9                  ; 8002D6F8
    bne t7,t8,L_8002D71C               ; 8002D6FC
    lhu t5,-0x65FE(t4)                 ; 8002D700  [0x800B9A02 guess_g_DoubleBufferIndex]
    lui t6,0x800A                      ; 8002D704
    addiu t6,t6,0x6610                 ; 8002D708  [0x800A6610]
    sll t5,t5,14                       ; 8002D70C
    addu t5,t5,t6                      ; 8002D710
    bne t5,t2,L_8002D720               ; 8002D714
    nop                                ; 8002D718
L_8002D71C:
    sb zero,-0x65ED(t4)                ; 8002D71C  [0x800B9A13 guess_g_ActiveMenu]
L_8002D720:
    lw ra,0x14(sp)                     ; 8002D720
    lw s0,0x10(sp)                     ; 8002D724
    jr ra                              ; 8002D728
    addiu sp,sp,0x18                   ; 8002D72C
sub_8002D730:
    lui t4,0x8020                      ; 8002D730
    lhu t5,-0x3D18(t4)                 ; 8002D734  [0x801FC2E8 quick-save buffer +0x2E8]
    lhu t7,0x2A(a0)                    ; 8002D738
    or t5,t5,t0                        ; 8002D73C
    lhu t1,0x32(a0)                    ; 8002D740
    and t5,t5,t7                       ; 8002D744
    lhu t3,0x3A(a0)                    ; 8002D748
    nor t2,t5,zero                     ; 8002D74C
    sh t5,-0x3D18(t4)                  ; 8002D750  [0x801FC2E8 quick-save buffer +0x2E8]
    and t1,t1,t2                       ; 8002D754
    and t3,t3,t2                       ; 8002D758
    sh t1,0x32(a0)                     ; 8002D75C
    jr ra                              ; 8002D760
    sh t3,0x3A(a0)                     ; 8002D764
LoadFade:
    addiu t6,zero,0x2D                 ; 8002D768
    beq t5,t6,LoadFadeRet              ; 8002D76C
    nop                                ; 8002D770
    j CamFix_Fade                      ; 8002D774
    addiu v0,a0,0x2E2                  ; 8002D778
LoadFadeRet:
    jr ra                              ; 8002D77C
    nop                                ; 8002D780
CamCopy:
    lui v1,0x8012                      ; 8002D784
    addiu v1,v1,0x6948                 ; 8002D788  [0x80126948 camera head]
    addiu t9,zero,0x2C4                ; 8002D78C
L_8002D790:
    lbu t6,0x0(v0)                     ; 8002D790
    addiu t9,t9,-0x1                   ; 8002D794
    sb t6,0x0(v1)                      ; 8002D798  [0x80120000]
    addiu v0,v0,0x1                    ; 8002D79C
    bne t9,zero,L_8002D790             ; 8002D7A0
    addiu v1,v1,0x1                    ; 8002D7A4  [0x80120001]
    jr ra                              ; 8002D7A8
    nop                                ; 8002D7AC
    nop                                ; 8002D7B0
    nop                                ; 8002D7B4
    nop                                ; 8002D7B8

.org 0x8002D7C0
    nop                                ; 8002D7C0
PracticeInit:
    lw t0,0x7C(s0)                     ; 8002D7C4
    lui t1,0x5052                      ; 8002D7C8
    ori t1,t1,0x4143                   ; 8002D7CC  [0x50524143]
    beq t0,t1,PracticeNew              ; 8002D7D0
    nop                                ; 8002D7D4
    sw zero,0x0(s0)                    ; 8002D7D8
    sw zero,0x4(s0)                    ; 8002D7DC
    sw zero,0x8(s0)                    ; 8002D7E0
    sw zero,0xC(s0)                    ; 8002D7E4
    j PracticeNew                      ; 8002D7E8
    sw t1,0x7C(s0)                     ; 8002D7EC

; -----------------------------------------------------------------------------
; CAVE 0x800301C8-0x8003046F (v1.0.17, INPUT_DISPLAY only)
;   One unreferenced game function (static scan of the EXE and all overlays, plus a run-time trap test).
;   STK: left analog stick in the INPUT display, a 3x3 grid with O at the stick direction and the X / Y values, shown only outside a small dead zone.
; -----------------------------------------------------------------------------
.org 0x800301C8
.if INPUT_DISPLAY
Stick:
    addiu t0,s1,-0xC                   ; 800301C8
    sltiu t1,t0,0x3                    ; 800301CC
    beq t1,zero,Stick_Skip             ; 800301D0
    lbu t2,0x2(s0)                     ; 800301D4
    lui t3,0x8008                      ; 800301D8
    andi t2,t2,0x40                    ; 800301DC
    beq t2,zero,Stick_Skip             ; 800301E0
    nop                                ; 800301E4
    lbu t4,-0x723A(t3)                 ; 800301E8  [0x80078DC6 left stick X]
    lbu t5,-0x7239(t3)                 ; 800301EC  [0x80078DC7 left stick Y]
    addiu t6,zero,0x80                 ; 800301F0
    addiu t4,t4,-0x80                  ; 800301F4
    subu t5,t6,t5                      ; 800301F8
    addiu t6,t4,0x13                   ; 800301FC
    sltiu t6,t6,0x27                   ; 80030200
    addiu t7,t5,0x13                   ; 80030204
    sltiu t7,t7,0x27                   ; 80030208
    and t6,t6,t7                       ; 8003020C
    bne t6,zero,Stick_Empty            ; 80030210
    nop                                ; 80030214
    addiu t1,zero,0x20                 ; 80030218
    sb t1,0x0(s3)                      ; 8003021C
    sb t1,0x1(s3)                      ; 80030220
    sb t1,0x2(s3)                      ; 80030224
    addiu t6,zero,0x1                  ; 80030228
    slti t7,t5,0x31                    ; 8003022C
    bne t7,zero,L_8003023C             ; 80030230
    nop                                ; 80030234
    addiu t6,zero,0x0                  ; 80030238
L_8003023C:
    slti t7,t5,-0x30                   ; 8003023C
    beq t7,zero,L_8003024C             ; 80030240
    nop                                ; 80030244
    addiu t6,zero,0x2                  ; 80030248
L_8003024C:
    bne t6,t0,L_80030284               ; 8003024C
    nop                                ; 80030250
    addiu t7,zero,0x1                  ; 80030254
    slti t8,t4,0x31                    ; 80030258
    bne t8,zero,L_80030268             ; 8003025C
    nop                                ; 80030260
    addiu t7,zero,0x2                  ; 80030264
L_80030268:
    slti t8,t4,-0x30                   ; 80030268
    beq t8,zero,L_80030278             ; 8003026C
    nop                                ; 80030270
    addiu t7,zero,0x0                  ; 80030274
L_80030278:
    addu t8,s3,t7                      ; 80030278
    addiu t9,zero,0x4F                 ; 8003027C
    sb t9,0x0(t8)                      ; 80030280
L_80030284:
    addiu t1,zero,0x1                  ; 80030284
    beq t0,t1,L_80030308               ; 80030288
    nop                                ; 8003028C
    addiu t8,t4,0x0                    ; 80030290
    beq t0,zero,L_800302A4             ; 80030294
    addiu t9,zero,0x58                 ; 80030298
    addiu t8,t5,0x0                    ; 8003029C
    addiu t9,zero,0x59                 ; 800302A0
L_800302A4:
    addiu t1,zero,0x20                 ; 800302A4
    sb t1,0x3(s3)                      ; 800302A8
    sb t9,0x4(s3)                      ; 800302AC
    bgez t8,L_800302C0                 ; 800302B0
    nop                                ; 800302B4
    addiu t1,zero,0x2D                 ; 800302B8
    subu t8,zero,t8                    ; 800302BC
L_800302C0:
    sb t1,0x5(s3)                      ; 800302C0
    sltiu t1,t8,0x64                   ; 800302C4
    xori t1,t1,0x1                     ; 800302C8
    addiu t2,t1,0x30                   ; 800302CC
    sb t2,0x6(s3)                      ; 800302D0
    beq t1,zero,L_800302E0             ; 800302D4
    nop                                ; 800302D8
    addiu t8,t8,-0x64                  ; 800302DC
L_800302E0:
    addiu t1,zero,0xA                  ; 800302E0
    divu t8,t1                         ; 800302E4
    mflo t2                            ; 800302E8
    mfhi t3                            ; 800302EC
    addiu t2,t2,0x30                   ; 800302F0
    addiu t3,t3,0x30                   ; 800302F4
    sb t2,0x7(s3)                      ; 800302F8
    sb t3,0x8(s3)                      ; 800302FC
    beq zero,zero,Stick_Draw           ; 80030300
    sb zero,0x9(s3)                    ; 80030304
L_80030308:
    beq zero,zero,Stick_Draw           ; 80030308
    sb zero,0x3(s3)                    ; 8003030C
Stick_Empty:
    addiu t1,zero,0x20                 ; 80030310
    sb t1,0x0(s3)                      ; 80030314
    sb zero,0x1(s3)                    ; 80030318
Stick_Draw:
    addiu t1,s1,-0x8                   ; 8003031C
    sll t2,t1,3                        ; 80030320
    sll t3,t1,1                        ; 80030324
    addu t2,t2,t3                      ; 80030328
    addiu t2,t2,0xC                    ; 8003032C
    lui s4,0xD0                        ; 80030330
    or s4,s4,t2                        ; 80030334
    j L_8002C5D8                       ; 80030338
    nop                                ; 8003033C
Stick_Skip:
    j Sws_HudSkip                      ; 80030340
    nop                                ; 80030344
.else
.endif

; -----------------------------------------------------------------------------
; CAVE 0x80038958-0x80038A57 (base Practice)
;   Two unreferenced game functions.
;   LoadDecide at 0x800389D0 (full restore vs. keep the room start), LoadSync, RedoAsRestart at 0x80038A38.
; -----------------------------------------------------------------------------
.org 0x80038958
L_80038958:
    lui t0,0x800C                      ; 80038958
    lbu t2,-0x65ED(t0)                 ; 8003895C  [0x800B9A13 guess_g_ActiveMenu]
    lhu t3,-0x6610(t0)                 ; 80038960  [0x800B99F0 game sub-mode]
    lui t9,0x8020                      ; 80038964
    lbu t1,-0x5000(t9)                 ; 80038968  [0x801FB000 Practice state]
    lhu t4,-0x65FE(t0)                 ; 8003896C  [0x800B9A02 guess_g_DoubleBufferIndex]
    bne t2,zero,L_800389C8             ; 80038970
    addiu t5,zero,0x9                  ; 80038974
    beq t1,zero,L_800389C8             ; 80038978
    sll t6,t4,14                       ; 8003897C
    bne t3,t5,L_800389C8               ; 80038980
    lui t7,0x800A                      ; 80038984
    addiu t7,t7,0x6610                 ; 80038988  [0x800A6610]
    addu t6,t6,t7                      ; 8003898C
    sw t6,-0x4FB0(t9)                  ; 80038990  [0x801FB050 Practice state +0x50]
    lui t7,0x800A                      ; 80038994
    beq t4,zero,L_800389A8             ; 80038998
    addiu t7,t7,-0x7D10                ; 8003899C  [0x800982F0]
    lui t7,0x8008                      ; 800389A0
    addiu t7,t7,0x4A70                 ; 800389A4  [0x80084A70]
L_800389A8:
    sw t7,-0x4FAC(t9)                  ; 800389A8  [0x801FB054 Practice state +0x54]
    lui t8,0x8003                      ; 800389AC
    addiu t8,t8,-0x2988                ; 800389B0  [0x8002D678]
    lui t6,0x8012                      ; 800389B4
    sw t8,-0x24DC(t6)                  ; 800389B8  [0x8011DB24]
    addiu t2,zero,0x40                 ; 800389BC
    jr ra                              ; 800389C0
    sb t2,-0x65ED(t0)                  ; 800389C4  [0x800B9A13 guess_g_ActiveMenu]
L_800389C8:
    j 0x80015498                       ; 800389C8
    nop                                ; 800389CC
LoadDecide:
    bne t3,zero,LoadFade8              ; 800389D0
    lui t7,0x8020                      ; 800389D4
    addiu t6,zero,0x2D                 ; 800389D8
    bne t5,t6,LoadDoRestore            ; 800389DC
    lui t8,0x800A                      ; 800389E0
    lbu t8,0x4F1A(t8)                  ; 800389E4  [0x800A4F1A]
    lbu t9,-0x4600(t7)                 ; 800389E8  [0x801FBA00 load wait counter]
    bne t8,zero,LoadCancel             ; 800389EC
    addiu t9,t9,0x1                    ; 800389F0
    sltiu t8,t9,0x5A                   ; 800389F4
    beq t8,zero,LoadCancel             ; 800389F8

.org 0x80038A00
    jr ra                              ; 80038A00
    sb t9,-0x4600(t7)                  ; 80038A04
LoadCancel:
    jr ra                              ; 80038A08
    sb zero,0xE(s0)                    ; 80038A0C
LoadDoRestore:
    j RedoAsRestart                    ; 80038A10
    sb zero,0xE(s0)                    ; 80038A14
    j LoadLoop                         ; 80038A18
    sb t6,-0x45FF(t7)                  ; 80038A1C
LoadFade8:
    j LoadFade                         ; 80038A20
    sb zero,-0x4600(t7)                ; 80038A24
LoadSync:
    lui t7,0x8020                      ; 80038A28
    addiu t6,zero,0x1                  ; 80038A2C
    jr ra                              ; 80038A30
    sb t6,-0x45FF(t7)                  ; 80038A34  [0x801FBA01 load sync flag]
RedoAsRestart:
    addiu t6,zero,0x1                  ; 80038A38
    sb t6,-0x45FF(t7)                  ; 80038A3C  [0x801FBA01 load sync flag]
    addiu t6,zero,0x3C                 ; 80038A40
    j CamFix_Redo                      ; 80038A44
    sb t6,-0x45FC(t7)                  ; 80038A48  [0x801FBA04 event watch counter]
    nop                                ; 80038A4C
    nop                                ; 80038A50

; -----------------------------------------------------------------------------
; CAVE 0x8004A794-0x8004AA17 (v1.0.9, v1.0.15-v1.0.17)
;   Two unreferenced GPU library functions (GsPrstF3LFG and its neighbour).
;   SWS RNG: HUD line, menu row and toggle (bit 0x40 of the frame counter 0x800B99DA + frames until it flips).
;   INPUT_DISPLAY: the INPUT HUD lines (INPH) and the button-label table at 0x8004A9A8 fill the rest of the cave (0x8004A900-0x8004AA17).
; -----------------------------------------------------------------------------
; -----------------------------------------------------------------------------
; INPUT_DISPLAY: button display (v1.0.15-v1.0.17)
;   Four HUD text lines at the top right (text slots 8-11, free while the menu is closed), HUD bit 0x40.
;   Each label (L2, L1, R1, R2, U, SL, ST, T, L, R, L3, R3, S, O, D, X) is shown only while its button is held.
;   Input_Table: 4 lines x (14 characters + 14 button indices, 0xFF = fixed space).
; -----------------------------------------------------------------------------
.org 0x8004A794
Sws_Hud:
    addiu t0,zero,0x10                 ; 8004A794
.if INPUT_DISPLAY
    bne s1,t0,Input_Hud                ; 8004A798
.else
    bne s1,t0,Sws_HudSkip              ; 8004A798
.endif
.org 0x8004A79C
    lbu t2,0x2(s0)                     ; 8004A79C
    nop                                ; 8004A7A0
    andi t2,t2,0x20                    ; 8004A7A4
.if INPUT_DISPLAY
    beq t2,zero,Input_Hud              ; 8004A7A8
.else
    beq t2,zero,Sws_HudSkip            ; 8004A7A8
.endif
.org 0x8004A7AC
    nop                                ; 8004A7AC
    jal Sws_Text                       ; 8004A7B0
    or a1,s3,zero                      ; 8004A7B4
    lui s4,0x8                         ; 8004A7B8
    or s4,s4,s2                        ; 8004A7BC
    j L_8002C5D8                       ; 8004A7C0
    addiu s2,s2,0xA                    ; 8004A7C4
Sws_HudSkip:
    jal sub_8002C670                   ; 8004A7C8
    nop                                ; 8004A7CC
    j L_8002C628                       ; 8004A7D0
    nop                                ; 8004A7D4
Sws_Text:
    lui t0,0x800C                      ; 8004A7D8
    lhu t1,-0x6626(t0)                 ; 8004A7DC  [0x800B99DA frame counter (u16)]
    lui t2,0x2053                      ; 8004A7E0
    ori t2,t2,0x5753                   ; 8004A7E4  [0x20535753]
    sw t2,0x0(a1)                      ; 8004A7E8
    lui t2,0x2047                      ; 8004A7EC
    ori t2,t2,0x4E52                   ; 8004A7F0  [0x20474E52]
    sw t2,0x4(a1)                      ; 8004A7F4
    sll t3,t1,0                        ; 8004A7F8
    andi t3,t3,0x40                    ; 8004A7FC
    beq t3,zero,L_8004A80C             ; 8004A800
    addiu t4,zero,0x30                 ; 8004A804
    addiu t4,zero,0x31                 ; 8004A808
L_8004A80C:
    sb t4,0x8(a1)                      ; 8004A80C
    addiu t4,zero,0x20                 ; 8004A810
    sb t4,0x9(a1)                      ; 8004A814
    addiu t4,zero,0x28                 ; 8004A818
    sb t4,0xA(a1)                      ; 8004A81C
    andi t1,t1,0x3F                    ; 8004A820
    addiu t5,zero,0x40                 ; 8004A824
    subu t5,t5,t1                      ; 8004A828
    addiu t6,zero,0xA                  ; 8004A82C
    divu t5,t6                         ; 8004A830
    mflo t7                            ; 8004A834
    mfhi t6                            ; 8004A838
    addiu t7,t7,0x30                   ; 8004A83C
    addiu t4,zero,0x30                 ; 8004A840
    bne t7,t4,L_8004A850               ; 8004A844
    nop                                ; 8004A848
    addiu t7,zero,0x20                 ; 8004A84C
L_8004A850:
    sb t7,0xB(a1)                      ; 8004A850
    addiu t6,t6,0x30                   ; 8004A854
    sb t6,0xC(a1)                      ; 8004A858
    addiu t4,zero,0x29                 ; 8004A85C
    sb t4,0xD(a1)                      ; 8004A860
    jr ra                              ; 8004A864
    sb zero,0xE(a1)                    ; 8004A868
Sws_Toggle:
    addiu t0,zero,0xC                  ; 8004A86C
    bne a0,t0,Sws_ToggleNext           ; 8004A870
    lbu t1,0x2(s0)                     ; 8004A874
    nop                                ; 8004A878
    xori t1,t1,0x20                    ; 8004A87C
    jr ra                              ; 8004A880
    sb t1,0x2(s0)                      ; 8004A884
.if INPUT_DISPLAY
Sws_ToggleNext:
    j Input_Toggle                     ; 8004A888
.else
Sws_ToggleNext:
    j SaveLoadEntry                    ; 8004A888
.endif
.org 0x8004A88C
    nop                                ; 8004A88C
Sws_MenuText:
    addiu t0,zero,0xD                  ; 8004A890
    bne a0,t0,Sws_MenuTextNext         ; 8004A894
    lui t1,0x2020                      ; 8004A898
    ori t1,t1,0x2020                   ; 8004A89C  [0x20202020]
    sw t1,0x0(a1)                      ; 8004A8A0
    lbu t2,0x1(s0)                     ; 8004A8A4
    addiu t3,zero,0xC                  ; 8004A8A8
    bne t2,t3,L_8004A8B8               ; 8004A8AC
    addiu t3,zero,0x2D                 ; 8004A8B0
    sb t3,0x0(a1)                      ; 8004A8B4
L_8004A8B8:
    lui t2,0x2053                      ; 8004A8B8
    ori t2,t2,0x5753                   ; 8004A8BC  [0x20535753]
    sw t2,0x4(a1)                      ; 8004A8C0
    lui t2,0x2047                      ; 8004A8C4
    ori t2,t2,0x4E52                   ; 8004A8C8  [0x20474E52]
    sw t2,0x8(a1)                      ; 8004A8CC
    lbu t2,0x2(s0)                     ; 8004A8D0
    lui t0,0x8002                      ; 8004A8D4
    andi t2,t2,0x20                    ; 8004A8D8
    beq t2,zero,L_8004A8E8             ; 8004A8DC
    lw t1,-0x3858(t0)                  ; 8004A8E0  [0x8001C7A8]
    lw t1,-0x3854(t0)                  ; 8004A8E4  [0x8001C7AC]
L_8004A8E8:
    nop                                ; 8004A8E8
    sw t1,0xC(a1)                      ; 8004A8EC
    jr ra                              ; 8004A8F0
    sb zero,0x10(a1)                   ; 8004A8F4
.if INPUT_DISPLAY
Sws_MenuTextNext:
    j Input_MenuText                   ; 8004A8F8
.else
Sws_MenuTextNext:
    j L_8001C648                       ; 8004A8F8
.endif
.org 0x8004A8FC
    nop                                ; 8004A8FC
.if INPUT_DISPLAY
Input_Hud:
    addiu t0,s1,-0x8                   ; 8004A900
    sltiu t1,t0,0x4                    ; 8004A904
    beq t1,zero,Input_HudSkip          ; 8004A908
    lbu t2,0x2(s0)                     ; 8004A90C
    lui t3,0x8008                      ; 8004A910
    andi t2,t2,0x40                    ; 8004A914
    beq t2,zero,Input_HudSkip          ; 8004A918
    nop                                ; 8004A91C
    lhu t3,-0x723E(t3)                 ; 8004A920  [0x80078DC2 pad buttons (game pad block)]
    sll t4,t0,5                        ; 8004A924
    sll t5,t0,2                        ; 8004A928
    subu t4,t4,t5                      ; 8004A92C
    lui t5,0x8005                      ; 8004A930
    addiu t5,t5,-0x5658                ; 8004A934  [0x8004A9A8]
    addu t4,t4,t5                      ; 8004A938
    or t6,s3,zero                      ; 8004A93C
    addiu t7,zero,0xE                  ; 8004A940
L_8004A944:
    lbu t8,0x0(t4)                     ; 8004A944
    lbu t9,0xE(t4)                     ; 8004A948
    addiu v1,zero,0xFF                 ; 8004A94C
    beq t9,v1,L_8004A968               ; 8004A950
    srlv v1,t3,t9                      ; 8004A954
    andi v1,v1,0x1                     ; 8004A958
    bne v1,zero,L_8004A968             ; 8004A95C
    nop                                ; 8004A960
    addiu t8,zero,0x20                 ; 8004A964
L_8004A968:
    sb t8,0x0(t6)                      ; 8004A968
    addiu t4,t4,0x1                    ; 8004A96C
    addiu t7,t7,-0x1                   ; 8004A970
    bne t7,zero,L_8004A944             ; 8004A974
    addiu t6,t6,0x1                    ; 8004A978
    sb zero,0x0(t6)                    ; 8004A97C
    sll t1,t0,3                        ; 8004A980
    sll t2,t0,1                        ; 8004A984
    addu t1,t1,t2                      ; 8004A988
    addiu t1,t1,0xC                    ; 8004A98C
    lui s4,0xD0                        ; 8004A990
    or s4,s4,t1                        ; 8004A994
    j L_8002C5D8                       ; 8004A998
    nop                                ; 8004A99C
Input_HudSkip:
    j Stick                            ; 8004A9A0
.else
.endif

.org 0x8004A9A8
.if INPUT_DISPLAY
Input_Table:
    .word 0x4C20324C                   ; 8004A9A8  "L2 L"
    .word 0x20202031                   ; 8004A9AC  "1   "
    .word 0x20315220                   ; 8004A9B0  " R1 "
    .word 0x00003252                   ; 8004A9B4  "R2.."
    .word 0xFF0202FF                   ; 8004A9B8
    .word 0x03FFFFFF                   ; 8004A9BC
    .word 0x0101FF03                   ; 8004A9C0
    .word 0x20205520                   ; 8004A9C4  " U  "
    .word 0x53204C53                   ; 8004A9C8  "SL S"
    .word 0x20202054                   ; 8004A9CC  "T   "
    .word 0x0CFF2054                   ; 8004A9D0
    .word 0x0808FFFF                   ; 8004A9D4
    .word 0xFF0B0BFF                   ; 8004A9D8
    .word 0xFF04FFFF                   ; 8004A9DC
    .word 0x2052204C                   ; 8004A9E0  "L R "
    .word 0x5220334C                   ; 8004A9E4  "L3 R"
    .word 0x53202033                   ; 8004A9E8  "3  S"
    .word 0xFF0F4F20                   ; 8004A9EC
    .word 0x0909FF0D                   ; 8004A9F0
    .word 0xFF0A0AFF                   ; 8004A9F4
    .word 0x05FF07FF                   ; 8004A9F8
    .word 0x20204420                   ; 8004A9FC  " D  "
    .word 0x20202020                   ; 8004AA00
    .word 0x20202020                   ; 8004AA04
    .word 0x0EFF2058                   ; 8004AA08
    .word 0xFFFFFFFF                   ; 8004AA0C
    .word 0xFFFFFFFF                   ; 8004AA10
    .word 0xFF06FFFF                   ; 8004AA14
.else
.endif

; -----------------------------------------------------------------------------
; CAVE 0x8004ACCC-0x8004AF5B (v1.0.10-v1.0.13)
;   Two unreferenced GTE helper functions (GsPrstF4LFG and its neighbour).
;   Menu_Nav / Menu_RowY + order tables (v1.0.10), CamFix (v1.0.11: event camera on load),
;   RoomRestartList (v1.0.12: rooms that always restart on load, currently 0x308E), BlankLimiter (v1.0.13).
;   MENU_L1L3: L1+L3 menu check at 0x8004AE70. INPUT_DISPLAY: INPUT menu text and toggle at 0x8004AEAC; the order tables hold 14 rows.
; -----------------------------------------------------------------------------
.org 0x8004ACCC
Menu_Nav:
    lbu t4,0x1(s0)                     ; 8004ACCC
    lui t7,0x8005                      ; 8004ACD0
    addiu t7,t7,-0x52B4                ; 8004ACD4  [0x8004AD4C]
    addu t1,t7,t4                      ; 8004ACD8
    lbu t4,0x0(t1)                     ; 8004ACDC
    andi t1,t0,0x1000                  ; 8004ACE0
    beq t1,zero,L_8004ACF0             ; 8004ACE4
    andi t3,t0,0x4000                  ; 8004ACE8
    addiu t4,t4,-0x1                   ; 8004ACEC
L_8004ACF0:
    beq t3,zero,L_8004ACFC             ; 8004ACF0
    nop                                ; 8004ACF4
    addiu t4,t4,0x1                    ; 8004ACF8
L_8004ACFC:
    bgez t4,L_8004AD0C                 ; 8004ACFC
.if INPUT_DISPLAY
    sltiu t1,t4,0xE                    ; 8004AD00
    addiu t4,zero,0xD                  ; 8004AD04
.else
    sltiu t1,t4,0xD                    ; 8004AD00
    addiu t4,zero,0xC                  ; 8004AD04
.endif
.org 0x8004AD08
    addiu t1,zero,0x1                  ; 8004AD08
L_8004AD0C:
    bne t1,zero,L_8004AD18             ; 8004AD0C
    nop                                ; 8004AD10
    or t4,zero,zero                    ; 8004AD14
L_8004AD18:
    lui t7,0x8005                      ; 8004AD18
    addiu t7,t7,-0x52A4                ; 8004AD1C  [0x8004AD5C]
    addu t1,t7,t4                      ; 8004AD20
    lbu t4,0x0(t1)                     ; 8004AD24
    jr ra                              ; 8004AD28
    nop                                ; 8004AD2C
Menu_RowY:
    lui t7,0x8005                      ; 8004AD30
    addiu t7,t7,-0x52B4                ; 8004AD34  [0x8004AD4C]
    addu t7,t7,s1                      ; 8004AD38
    lbu t2,-0x4(t7)                    ; 8004AD3C
    nop                                ; 8004AD40
    jr ra                              ; 8004AD44
    sll t3,t2,3                        ; 8004AD48
Menu_DisplayPos:
    .word 0x03020100                   ; 8004AD4C
.if INPUT_DISPLAY
    .word 0x0A090807                   ; 8004AD50
    .word 0x040D0C0B                   ; 8004AD54
    .word 0x00000605                   ; 8004AD58
.else
    .word 0x09080706                   ; 8004AD50
    .word 0x040C0B0A                   ; 8004AD54
    .word 0x00000005                   ; 8004AD58
.endif
.org 0x8004AD5C
Menu_Order:
    .word 0x03020100                   ; 8004AD5C
.if INPUT_DISPLAY
    .word 0x040D0C0B                   ; 8004AD60
    .word 0x08070605                   ; 8004AD64
    .word 0x00000A09                   ; 8004AD68
.else
    .word 0x05040C0B                   ; 8004AD60
    .word 0x09080706                   ; 8004AD64
    .word 0x0000000A                   ; 8004AD68
.endif

.org 0x8004AD70
CamFix_Fade:
    addiu v0,a0,0x2E2                  ; 8004AD70
    lhu t7,0x2(v0)                     ; 8004AD74
    ori t8,zero,0x8017                 ; 8004AD78
    bne t7,t8,L_8004ADBC               ; 8004AD7C
    lhu t7,0x0(v0)                     ; 8004AD80
    ori t8,zero,0xBE60                 ; 8004AD84
    bne t7,t8,L_8004ADBC               ; 8004AD88
    lui v1,0x8012                      ; 8004AD8C
    addiu v1,v1,0x6948                 ; 8004AD90  [0x80126948 camera head]
    lhu t7,0x0(v1)                     ; 8004AD94  [0x80120000]
    addiu t9,zero,0x52                 ; 8004AD98
    beq t7,t8,L_8004ADBC               ; 8004AD9C
    or t8,v0,zero                      ; 8004ADA0
L_8004ADA4:
    lhu t6,0x0(v1)                     ; 8004ADA4  [0x80120000]
    addiu t9,t9,-0x1                   ; 8004ADA8
    sh t6,0x0(t8)                      ; 8004ADAC
    addiu v1,v1,0x2                    ; 8004ADB0  [0x80120002]
    bne t9,zero,L_8004ADA4             ; 8004ADB4
    addiu t8,t8,0x2                    ; 8004ADB8
L_8004ADBC:
    j CamCopy                          ; 8004ADBC
    nop                                ; 8004ADC0
CamFix_Redo:
    addiu v0,a0,0x2E2                  ; 8004ADC4
    lhu t7,0x2(v0)                     ; 8004ADC8
    ori t8,zero,0x8017                 ; 8004ADCC
    bne t7,t8,L_8004AE10               ; 8004ADD0
    lhu t7,0x0(v0)                     ; 8004ADD4
    ori t8,zero,0xBE60                 ; 8004ADD8
    bne t7,t8,L_8004AE10               ; 8004ADDC
    lui v1,0x8012                      ; 8004ADE0
    addiu v1,v1,0x6948                 ; 8004ADE4  [0x80126948 camera head]
    lhu t7,0x0(v1)                     ; 8004ADE8  [0x80120000]
    addiu t9,zero,0x52                 ; 8004ADEC
    beq t7,t8,L_8004AE10               ; 8004ADF0
    or t8,v0,zero                      ; 8004ADF4
L_8004ADF8:
    lhu t6,0x0(v1)                     ; 8004ADF8  [0x80120000]
    addiu t9,t9,-0x1                   ; 8004ADFC
    sh t6,0x0(t8)                      ; 8004AE00
    addiu v1,v1,0x2                    ; 8004AE04  [0x80120002]
    bne t9,zero,L_8004ADF8             ; 8004AE08
    addiu t8,t8,0x2                    ; 8004AE0C
L_8004AE10:
    j LoadLoop                         ; 8004AE10
    nop                                ; 8004AE14
RoomRestartList:
    ori t6,zero,0x308E                 ; 8004AE18
    beq t4,t6,L_8004AE2C               ; 8004AE1C

.org 0x8004AE24
    j LoadDecide                       ; 8004AE24
    nop                                ; 8004AE28
L_8004AE2C:
    j LoadDecide                       ; 8004AE2C
    ori t5,zero,0x2D                   ; 8004AE30

.org 0x8004AE38
BlankLimiter:
    bne t0,zero,L_8004AE60             ; 8004AE38
    nop                                ; 8004AE3C
    lbu t3,-0x45FB(t7)                 ; 8004AE40
    nop                                ; 8004AE44
    sltiu t4,t3,0x6                    ; 8004AE48
    beq t4,zero,L_8004AE64             ; 8004AE4C
    addiu t3,t3,0x1                    ; 8004AE50
    sb t3,-0x45FB(t7)                  ; 8004AE54
    j L_80016C90                       ; 8004AE58
    addiu t5,zero,0x1                  ; 8004AE5C
L_8004AE60:
    sb zero,-0x45FB(t7)                ; 8004AE60
L_8004AE64:
    j L_80016C84                       ; 8004AE64
    nop                                ; 8004AE68

; -----------------------------------------------------------------------------
; MENU_L1L3 variant: L1+L3 menu toggle (v1.0.14)
;   The pad hook at 0x800289AC jumps here before the normal L3 toggle. The menu toggles only when L1 and L3
;   are both held (t3 & 0x204) and one of them was pressed this frame (t0 & 0x204), and not in the START pause menu.
; -----------------------------------------------------------------------------
.org 0x8004AE70
.if MENU_L1L3
MenuL1L3:
    andi t4,t3,0x204                   ; 8004AE70
    xori t4,t4,0x204                   ; 8004AE74
    bne t4,zero,MenuL1L3_No            ; 8004AE78
    andi t2,t0,0x204                   ; 8004AE7C
    beq t2,zero,MenuL1L3_No            ; 8004AE80
    nop                                ; 8004AE84
    lui t4,0x800C                      ; 8004AE88
    lbu t4,-0x65EB(t4)                 ; 8004AE8C  [0x800B9A15 START pause menu open]
.else
.endif

; -----------------------------------------------------------------------------
; INPUT_DISPLAY: INPUT menu row (v1.0.15)
;   Menu text "INPUT ON/OFF" (logical row 13) and its toggle of HUD bit 0x40.
; -----------------------------------------------------------------------------
.org 0x8004AE94
.if MENU_L1L3
    bne t4,zero,MenuL1L3_No            ; 8004AE94
    nop                                ; 8004AE98
    j L_800289B8                       ; 8004AE9C
    nop                                ; 8004AEA0
MenuL1L3_No:
    j L_800289C0                       ; 8004AEA4
    or t2,zero,zero                    ; 8004AEA8
.else
.endif
.org 0x8004AEAC
.if INPUT_DISPLAY
Input_MenuText:
    addiu t0,zero,0xE                  ; 8004AEAC
    bne a0,t0,Input_MenuTextNext       ; 8004AEB0
    lui t1,0x2020                      ; 8004AEB4
    ori t1,t1,0x2020                   ; 8004AEB8  [0x20202020]
    sw t1,0x0(a1)                      ; 8004AEBC
    lbu t2,0x1(s0)                     ; 8004AEC0
    addiu t3,zero,0xD                  ; 8004AEC4
    bne t2,t3,L_8004AED4               ; 8004AEC8
    addiu t3,zero,0x2D                 ; 8004AECC
    sb t3,0x0(a1)                      ; 8004AED0
L_8004AED4:
    lui t2,0x5550                      ; 8004AED4
    ori t2,t2,0x4E49                   ; 8004AED8  [0x55504E49]
    sw t2,0x4(a1)                      ; 8004AEDC
    lui t2,0x2020                      ; 8004AEE0
    ori t2,t2,0x2054                   ; 8004AEE4  [0x20202054]
    sw t2,0x8(a1)                      ; 8004AEE8
    lbu t2,0x2(s0)                     ; 8004AEEC
    lui t0,0x8002                      ; 8004AEF0
    andi t2,t2,0x40                    ; 8004AEF4
    beq t2,zero,L_8004AF04             ; 8004AEF8
    lw t1,-0x3858(t0)                  ; 8004AEFC  [0x8001C7A8]
    lw t1,-0x3854(t0)                  ; 8004AF00  [0x8001C7AC]
L_8004AF04:
    nop                                ; 8004AF04
    swr t1,0xA(a1)                     ; 8004AF08
    swl t1,0xD(a1)                     ; 8004AF0C
    jr ra                              ; 8004AF10
    sb zero,0xE(a1)                    ; 8004AF14
Input_MenuTextNext:
    j L_8001C648                       ; 8004AF18
    nop                                ; 8004AF1C
Input_Toggle:
    addiu t0,zero,0xD                  ; 8004AF20
    bne a0,t0,Input_ToggleNext         ; 8004AF24
    lbu t1,0x2(s0)                     ; 8004AF28
    nop                                ; 8004AF2C
    xori t1,t1,0x40                    ; 8004AF30
    jr ra                              ; 8004AF34
    sb t1,0x2(s0)                      ; 8004AF38
Input_ToggleNext:
    j SaveLoadEntry                    ; 8004AF3C
    nop                                ; 8004AF40
.else
.endif

; -----------------------------------------------------------------------------
; CAVE 0x80059074-0x80059233 (v1.0.8)
;   Two unreferenced debug functions (DumpDrawEnv, DumpDispEnv).
;   EXP display text routine and the BODY/MIND/FUS/LUM name and table offsets.
; -----------------------------------------------------------------------------
.org 0x80059074
Exp_Text:
    lui t0,0x8006                      ; 80059074
    addiu t0,t0,-0x6DFC                ; 80059078  [0x80059204]
    sll t1,a0,2                        ; 8005907C
    addu t0,t0,t1                      ; 80059080
    lw t2,0x0(t0)                      ; 80059084
    nop                                ; 80059088
    sw t2,0x0(a1)                      ; 8005908C
    lui t3,0x8008                      ; 80059090
    sll t1,a0,3                        ; 80059094
    addu t3,t3,t1                      ; 80059098
    lw t4,-0x711C(t3)                  ; 8005909C
    lw t5,-0x7118(t3)                  ; 800590A0
    addiu t6,zero,0x20                 ; 800590A4
    sb t6,0x4(a1)                      ; 800590A8
    sb t6,0x9(a1)                      ; 800590AC
    addiu t6,zero,0x4C                 ; 800590B0
    sb t6,0x5(a1)                      ; 800590B4
    addiu t6,zero,0x56                 ; 800590B8
    sb t6,0x6(a1)                      ; 800590BC
    addiu t7,t4,0x1                    ; 800590C0
    addiu t8,zero,0xA                  ; 800590C4
    divu t7,t8                         ; 800590C8
    mflo t9                            ; 800590CC
    mfhi t6                            ; 800590D0
    addiu t6,t6,0x30                   ; 800590D4
    sb t6,0x8(a1)                      ; 800590D8
    beq t9,zero,L_800590E8             ; 800590DC
    addiu t6,zero,0x20                 ; 800590E0
    addiu t6,t9,0x30                   ; 800590E4
L_800590E8:
    sb t6,0x7(a1)                      ; 800590E8
    sltiu t6,t4,0x1D                   ; 800590EC
    beq t6,zero,L_800591A8             ; 800590F0
    lui t0,0x8006                      ; 800590F4
    addiu t0,t0,-0x6DEC                ; 800590F8  [0x80059214]
    addu t0,t0,a0                      ; 800590FC
    lbu t6,0x0(t0)                     ; 80059100
    sll t1,t4,4                        ; 80059104
    addu t1,t1,t6                      ; 80059108
    lui t0,0x8006                      ; 8005910C
    addu t0,t0,t1                      ; 80059110
    lhu a2,0x38F8(t0)                  ; 80059114
    addiu t6,zero,0x20                 ; 80059118
    sb t6,0xA(a1)                      ; 8005911C
    sb t6,0xB(a1)                      ; 80059120
    sb t6,0xC(a1)                      ; 80059124
    sb t6,0xD(a1)                      ; 80059128
    addiu a3,a1,0xD                    ; 8005912C
    or v0,t5,zero                      ; 80059130
L_80059134:
    divu v0,t8                         ; 80059134
    mfhi t6                            ; 80059138
    mflo v0                            ; 8005913C
    addiu t6,t6,0x30                   ; 80059140
    sb t6,0x0(a3)                      ; 80059144
    bne v0,zero,L_80059134             ; 80059148
    addiu a3,a3,-0x1                   ; 8005914C
    addiu t6,zero,0x2F                 ; 80059150
    sb t6,0xE(a1)                      ; 80059154
    or v0,a2,zero                      ; 80059158
    or v1,zero,zero                    ; 8005915C
L_80059160:
    divu v0,t8                         ; 80059160
    mflo v0                            ; 80059164
    addiu v1,v1,0x1                    ; 80059168
    bne v0,zero,L_80059160             ; 8005916C
    nop                                ; 80059170
    addiu a3,a1,0xE                    ; 80059174
    addu a3,a3,v1                      ; 80059178
    sb zero,0x1(a3)                    ; 8005917C
    or v0,a2,zero                      ; 80059180
L_80059184:
    divu v0,t8                         ; 80059184
    mfhi t6                            ; 80059188
    mflo v0                            ; 8005918C
    addiu t6,t6,0x30                   ; 80059190
    sb t6,0x0(a3)                      ; 80059194
    bne v0,zero,L_80059184             ; 80059198
    addiu a3,a3,-0x1                   ; 8005919C
    jr ra                              ; 800591A0
    nop                                ; 800591A4
L_800591A8:
    addiu t6,zero,0x20                 ; 800591A8
    sb t6,0xA(a1)                      ; 800591AC
    addiu t6,zero,0x4D                 ; 800591B0
    sb t6,0xB(a1)                      ; 800591B4
    addiu t6,zero,0x41                 ; 800591B8
    sb t6,0xC(a1)                      ; 800591BC
    addiu t6,zero,0x58                 ; 800591C0
    sb t6,0xD(a1)                      ; 800591C4
    jr ra                              ; 800591C8
    sb zero,0xE(a1)                    ; 800591CC

.org 0x80059204
Exp_Names:
    .word 0x59444F42                   ; 80059204  "BODY"
    .word 0x444E494D                   ; 80059208  "MIND"
    .word 0x20535546                   ; 8005920C  "FUS "
    .word 0x204D554C                   ; 80059210  "LUM "
Exp_TableOffsets:
    .word 0x080C0400                   ; 80059214

; -----------------------------------------------------------------------------
; CAVE 0x80059E6C-0x80059F87 (v1.0.8)
;   One unreferenced function (DrawOTagEnv).
;   EXP HUD line, menu text and toggle.
; -----------------------------------------------------------------------------
.org 0x80059E6C
Exp_Hud:
    lbu t0,0x0(s0)                     ; 80059E6C
    addiu t1,s1,-0x4                   ; 80059E70
    bne t0,zero,Exp_HudSkip            ; 80059E74
    sltiu t1,t1,0x4                    ; 80059E78
    beq t1,zero,Exp_HudSkip            ; 80059E7C
    lbu t2,0x2(s0)                     ; 80059E80
    nop                                ; 80059E84
    andi t2,t2,0x10                    ; 80059E88
    beq t2,zero,Exp_HudSkip            ; 80059E8C
    addiu a0,s1,-0x4                   ; 80059E90
    jal Exp_Text                       ; 80059E94
    or a1,s3,zero                      ; 80059E98
    lui s4,0x8                         ; 80059E9C
    or s4,s4,s2                        ; 80059EA0
    j L_8002C5D8                       ; 80059EA4
    addiu s2,s2,0xA                    ; 80059EA8
Exp_HudSkip:
    j Sws_Hud                          ; 80059EAC
    nop                                ; 80059EB0
    j L_8002C628                       ; 80059EB4

.org 0x80059EBC
Exp_MenuText:
    addiu t0,zero,0xC                  ; 80059EBC
    bne a0,t0,Exp_MenuTextNext         ; 80059EC0
    lui t1,0x2020                      ; 80059EC4
    ori t1,t1,0x2020                   ; 80059EC8  [0x20202020]
    sw t1,0x0(a1)                      ; 80059ECC
    lbu t2,0x1(s0)                     ; 80059ED0
    addiu t3,zero,0xB                  ; 80059ED4
    bne t2,t3,L_80059EE4               ; 80059ED8
    addiu t3,zero,0x2D                 ; 80059EDC
    sb t3,0x0(a1)                      ; 80059EE0
L_80059EE4:
    lui t1,0x2050                      ; 80059EE4
    ori t1,t1,0x5845                   ; 80059EE8  [0x20505845]
    sw t1,0x4(a1)                      ; 80059EEC
    lbu t2,0x2(s0)                     ; 80059EF0
    lui t0,0x8002                      ; 80059EF4
    andi t2,t2,0x10                    ; 80059EF8
    beq t2,zero,L_80059F08             ; 80059EFC
    lw t1,-0x3858(t0)                  ; 80059F00  [0x8001C7A8]
    lw t1,-0x3854(t0)                  ; 80059F04  [0x8001C7AC]
L_80059F08:
    nop                                ; 80059F08
    sw t1,0x8(a1)                      ; 80059F0C
    jr ra                              ; 80059F10
    sb zero,0xC(a1)                    ; 80059F14
Exp_MenuTextNext:
    j Sws_MenuText                     ; 80059F18
    nop                                ; 80059F1C
Exp_Toggle:
    addiu t0,zero,0xB                  ; 80059F20
    bne a0,t0,Exp_ToggleNext           ; 80059F24
    lbu t1,0x2(s0)                     ; 80059F28
    nop                                ; 80059F2C
    xori t1,t1,0x10                    ; 80059F30
    jr ra                              ; 80059F34
    sb t1,0x2(s0)                      ; 80059F38
Exp_ToggleNext:
    j Sws_Toggle                       ; 80059F3C
    nop                                ; 80059F40

.close

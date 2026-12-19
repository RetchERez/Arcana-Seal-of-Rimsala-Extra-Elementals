; Layer C: Call menus, cursor checks and graphics selection for 8 spirits.
; Call cursor value c: 0 = card put away, 1-4 = Sylph..Efrite, 5-8 = IDs $0A-$0D.
; Object types: 5-8 vanilla spirits, $6C-$6F new spirits (gen_layerc.asm).

incsrc "gen_layerc.asm"

; --- cursor routines ---------------------------------------------------------
org $879198 : JML GetActiveCursor               ; Get_active_spirit_ID
org $87A59B : dw $0008                          ; field Call: wrap left to last
org $87A5A8 : dw $0008                          ; field Call: wrap right after last
org $87A5D8 : dw $0008                          ; battle Call ($11BB)
org $87A5E5 : dw $0008
org $87A5FB : JSL OwnedCheckC : RTS             ; Spirit_check (JSR'd: keep RTS)
org $87A639 : JML TornCheckC                    ; Sub_07A639 (RTL)
org $87ABBA : JML Slot2PanelIndex               ; Get_Slot2_WeirdOffset

; --- Call menu graphics: far script call into 9-entry tables -----------------
org $81A041 : db $24,$03, $04 : dl FieldCallGfx : db $1A : dw $A013
org $859A6F : db $04 : dl BattleCallGfx : db $1A : dw $9A3D

org $A1D000

; A = current cursor value for the spirit slot (0 if none).
GetActiveCursor:
    LDA.w $155D
    CMP #$0009 : BEQ .none
    CMP #$000A : BCC +
    SBC #$0005
+   RTL
.none
    LDA #$0000
    RTL

; A = cursor c. Returns 1 if spirit c is not owned (menu skips it), else 0.
OwnedCheckC:
    PHX
    CMP #$0000 : BEQ .no
    CMP #$0009 : BCS .yes
    DEC A : ASL A : TAX
    LDA.l $808C34,x : AND.w $13A7 : BNE .yes
.no LDA #$0000
    BRA .out
.yes LDA #$0001
.out PLX
    ORA #$0000                                  ; flags from result, as vanilla
    RTL

; A = cursor c. Returns 1 if spirit c's card is torn, else 0.
TornCheckC:
    PHX
    CMP #$0000 : BEQ .no
    CMP #$0009 : BCS .no
    DEC A : ASL A : TAX
    LDA.l $808C44,x : AND.w $13A7 : BNE .yes
.no LDA #$0000
    BRA .out
.yes LDA #$0001
.out PLX
    ORA #$0000                                  ; flags from result, as vanilla
    RTL

; Field panel / portrait switches (5 entries: spirit 0-3, 4 = empty).
; New spirits use their base spirit's art until custom art exists.
Slot2PanelIndex:
    PHX
    LDA.w $155D
    CMP #$0009 : BEQ .none
    CMP #$000A : BCC .old
    SEC : SBC #$000A : ASL A : TAX
    LDA.l .base,x
    PLX
    RTL
.old DEC A
    PLX
    RTL
.none LDA #$0004
    PLX
    RTL
.base dw 0, 2, 0, 3                             ; Raiko<-Sylph, Ferro<-Marid, Astra<-Sylph, Shade<-Efrite

; Called by a script with the ID-load native: remap for the 13-entry switches.
LoadIdRemap:
    JSL $87B4A1                                 ; Load_Object_Var_2b (reads its inline arg)
    CMP #$0009 : BEQ .nine
    CMP #$000A : BCC .done
    DEC A                                       ; 10-13 -> 9-12
.done RTL
.nine LDA #$000D                                ; empty slot: beyond the table
    RTL

; --- script code (runs in bank $A1 after opcode 04) ---------------------------
macro CallCase(type, tornsub, gfxbank)
    db $1B : dw <tornsub>&$FFFF
    db $07 : dl <gfxbank> : db $0E : dw <type> : db 0,0,0,0,0,0,0,0,0,0
    db $1C
endmacro

FieldCallGfx:                                   ; accumulator = cursor ($0A0F,x)
    db $12, 9
    dw .c0&$FFFF, .c1&$FFFF, .c2&$FFFF, .c3&$FFFF, .c4&$FFFF
    dw .c5&$FFFF, .c6&$FFFF, .c7&$FFFF, .c8&$FFFF
    db $05                                      ; far return
.c0 db $07 : dl $009CBC : db $0E : dw $000D : db 0,0,0,0,0,0,0,0,0,0
    db $1C
.c1 %CallCase($0005, .torn, $009CBC)
.c2 %CallCase($0006, .torn, $009CBC)
.c3 %CallCase($0007, .torn, $009CBC)
.c4 %CallCase($0008, .torn, $009CBC)
.c5 %CallCase($006C, .torn, $009CBC)
.c6 %CallCase($006D, .torn, $009CBC)
.c7 %CallCase($006E, .torn, $009CBC)
.c8 %CallCase($006F, .torn, $009CBC)
.torn
    db $24, $03
    db $07 : dl TornCheckC
    db $0C : dw .t1&$FFFF
    db $0F, $01 : dw $0000
    db $1C
.t1 db $0F, $01 : dw $0001
    db $1C

BattleCallGfx:                                  ; accumulator = cursor ($11BB)
    db $12, 9
    dw .c0&$FFFF, .c1&$FFFF, .c2&$FFFF, .c3&$FFFF, .c4&$FFFF
    dw .c5&$FFFF, .c6&$FFFF, .c7&$FFFF, .c8&$FFFF
    db $05
.c0 db $07 : dl $809CBC : db $0E : dw $000D : db 0,0,0,0,0,0,0,0,0,0
    db $1C
.c1 %CallCase($0005, .torn, $809CBC)
.c2 %CallCase($0006, .torn, $809CBC)
.c3 %CallCase($0007, .torn, $809CBC)
.c4 %CallCase($0008, .torn, $809CBC)
.c5 %CallCase($006C, .torn, $809CBC)
.c6 %CallCase($006D, .torn, $809CBC)
.c7 %CallCase($006E, .torn, $809CBC)
.c8 %CallCase($006F, .torn, $809CBC)
.torn
    db $1F : dw $11BB
    db $07 : dl TornCheckC
    db $0C : dw .t1&$FFFF
    db $0F, $01 : dw $0000
    db $1C
.t1 db $0F, $01 : dw $0001
    db $1C

; --- Field panel: base spirit palette -> new spirit's recoloured palette -------
org $80A148 : JSL PalSwap : NOP                 ; replaces STA $1A / JSR GetASMCode_1b

org $A1D800
PalSwap:                                        ; $18 = source low word, A = source bank
    STA $1A
    PHX
    LDA.w $155D
    CMP #$000A : BCC .done
    CMP #$000E : BCS .done
    STA.w $1D26
    LDX #$0000
-   LDA.l PalSwapTable,x
    CMP #$FFFF : BEQ .done
    CMP.w $1D26 : BNE +
    LDA.l PalSwapTable+2,x : CMP $18 : BNE +
    LDA $1A : AND #$007F : CMP.l PalSwapTable+4,x : BNE +
    LDA.l PalSwapTable+6,x : STA $18            ; replacement address
    LDA.l PalSwapTable+8,x : AND #$00FF : STA $1A
    BRA .done
+   TXA : CLC : ADC #$000A : TAX
    BRA -
.done
    PLX
    JSL $809AF8                                 ; GetASMCode_1b_far (destination argument)
    RTL

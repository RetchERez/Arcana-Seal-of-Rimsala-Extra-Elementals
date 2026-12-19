; ---------------------------------------------------------------------------
; v0.90 fixes
; ---------------------------------------------------------------------------

; Chapter-init (runs on every game load / chapter start) spawns the spirit-slot
; object from Get_Slot2_WeirdOffset. That function is hooked to return the BASE
; spirit's art index for new spirits, so a loaded game respawned Raiko as Sylph
; (and Sylph's script then reset the slot ID). Give this one site its own switch.
org $818418
    db $04 : dl SpawnSlot2Far                   ; far script call
    db $1A : dw $8428                           ; continue with the slot 3 code
    db $1C,$1C,$1C,$1C,$1C,$1C,$1C,$1C,$1C      ; unreachable padding

org $A1F000
Slot2SpawnIndex:                                ; 0-3 vanilla spirits, 4 empty, 5-8 new spirits
    LDA.w $155D
    CMP #$0009 : BEQ .none
    CMP #$000A : BCS .new
    DEC A
    RTL
.new SEC : SBC #$0005
    RTL
.none LDA #$0004
    RTL

macro SpawnCase(type, flag)
    db $07 : dl $009CBC : db $0E : dw <type> : db 0,0,0,0,0,0 : dw <flag> : db 0,0
    db $1C
endmacro

SpawnSlot2Far:
    db $07 : dl Slot2SpawnIndex
    db $12, 9
    dw .c0&$FFFF, .c1&$FFFF, .c2&$FFFF, .c3&$FFFF, .c4&$FFFF
    dw .c5&$FFFF, .c6&$FFFF, .c7&$FFFF, .c8&$FFFF
    db $05
.c0 %SpawnCase($0005, 1)
.c1 %SpawnCase($0006, 1)
.c2 %SpawnCase($0007, 1)
.c3 %SpawnCase($0008, 1)
.c4 %SpawnCase($000D, 0)
.c5 %SpawnCase($006C, 1)
.c6 %SpawnCase($006D, 1)
.c7 %SpawnCase($006E, 1)
.c8 %SpawnCase($006F, 1)

; Spell names / character names loaded as immediates (LDA #lo ... LDA #bank) were still
; pointing at the vanilla tables, so a spirit casting a new spell (or the battle text
; naming a new spirit) read past the old tables: wrong caster name, no spell name, and
; for some IDs an unterminated string that overran the text buffer and stalled battle.
org $878169 : dw SpNames&$FFFF                  ; Get_spell_name_ptr
org $878171 : dw SpNames>>16
org $87C306 : dw SpNames&$FFFF                  ; Spell_CastTheSpellOf
org $87C30E : dw SpNames>>16
org $87B4E8 : dw NewCharNames&$FFFF             ; Get_PC_Name1 (-> $1581)
org $87B4F0 : dw NewCharNames>>16
org $87B506 : dw NewCharNames&$FFFF             ; Get_PC_name2 (-> $1598)
org $87B50E : dw NewCharNames>>16
org $83DF8A : dw NewCharNames&$FFFF             ; spirit healer name list
org $83DF93 : dw NewCharNames>>16

; Battle start: the game picks a random party slot as the "speaker" and indexes three
; 9-entry text tables (COMBAT / Yikes) by that character's ID. A new spirit's ID ($0A-$0D)
; read past the tables, giving a garbage text pointer and a softlock before the
; COMBAT menu (about 1 battle in 4 with a new spirit). All entries hold the same text,
; so new spirit IDs are mapped to entries 5-8.
org $87B648 : JSL SpeakerClamp : NOP           ; was ASL A : TAX : LDA.w $1579

org $A1F1C0
SpeakerClamp:
    JSL IdToSiP1                                ; $0A-$0D -> 5-8, others unchanged
    ASL A : TAX
    LDA.w $1579
    RTL

; SoR's Wind sword was the "Thunder Blade" with lightning flowing from it; the new Lightning element
; owns that theme now, so the Wind sword becomes the Gale Blade (same stats). Same-length text, in place.
org $85D738 : db "Gale Blade      "
org $88A936 : db "a gale swirling around"

; Final boss full heal ($18:CE0D, run by the script before the last fight) healed spirits by writing
; the vanilla 4-spirit HP/MP arrays at $1353/$135B, which this add-on no longer reads (all eight
; spirits live in !SpHP/!SpMP). Without this hook no spirit was healed before the final battle.
; After SoR's own writes, every spirit is set to "full" ($FFFF, as when a spirit joins or at an inn).
; Using "full" instead of copying the current spirit's max also avoids SoR's documented freeze when
; no spirit is summoned (max HP 0). SoR's STZ $13A7 (all spirits owned for the last battle) is kept.
org $98CE40 : JML FinalHealExt                  ; was STA $1361 : RTL (the routine's last 4 bytes)

org $A1F1D0
FinalHealExt:
    STA.w $1361                                 ; replaced instruction (A = spirit max MP)
    PHX
    LDA #$FFFF
    LDX #$000E
-   STA.w !SpHP,x : STA.w !SpMP,x
    DEX : DEX : BPL -
    PLX
    RTL

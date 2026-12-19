; v0.2: extended elements (Lightning, Metal, Light, Dark) and new spells.
;
; Extended element bits: 1 Lightning, 2 Metal, 4 Light, 8 Dark.
; Party slots keep theirs in !ExtElem (indexed like Affinity: slot*2, 0-6).
; Enemy slots have none until enemies are retagged (v0.3).
; Damage uses an 8x8 grid (elements 0-3 vanilla, 4-7 extended) whenever an
; extended element is involved; otherwise the vanilla code runs unchanged.

!ExtElem = $1D30        ; 12 words: battle slots (Rooks, Spirit, Guests, Enemies 1-8)
!ElemBit = $1D22        ; scratch: current attack bit
!ElemTmp = $1D24        ; scratch

incsrc "gen_spells.asm"

; New spirits pass the extended element in bits 4-7 of the element argument.
org $87B169 : JML OrElemExt : NOP

; Spell path: spell has no vanilla element ($00/C2FE: LDA #$0100 / RTS)
org $80C2FE : JML SpellExtElem
; Physical path: attacker has no vanilla element ($00/C32F: LDA #$0100 / RTS)
org $80C32F : JML PhysExtElem
; Shared tail ($00/C33A: LDX $06 / JSL Get_Affinity_Bonus)
org $80C33A : JML ExtTail : NOP : NOP

org $A1E000

OrElemExt:                                      ; A = slot, inline arg = element word
    PHA
    JSL $809B07                                 ; GetASMCode_2b_far
    STA $20
    PLA : ASL A : TAX
    LDA $20 : AND #$00F0 : LSR A : LSR A : LSR A : LSR A
    STA.w !ExtElem,x
+   LDA.w $120B,x : AND #$F0FF : STA.w !ElemTmp
    LDA $20 : AND #$0F00 : ORA.w !ElemTmp
    STA.w $120B,x
    RTL

; No vanilla spell element: use the spell's extended element if it has one.
SpellExtElem:
    LDA.w $1127 : AND #$00FF : TAX
    LDA.l SpExtElem,x : AND #$000F
    BEQ .neutral
    ASL A : ASL A : ASL A : ASL A
    STA $08
    JMP ExtTail
.neutral
    LDA #$0100
    JML $80C3A9                                 ; RTS (C301 is overwritten by our JML)

; No vanilla attacker element (physical): use the attacker's extended element.
PhysExtElem:                                    ; X = attacker ($04)
    LDA.w !ExtElem,x : AND #$000F
    BEQ .neutral
    ASL A : ASL A : ASL A : ASL A
    STA $08
    JMP ExtTail
.neutral
    LDA #$0100
    JML $80C3A9                                 ; RTS (C332 is overwritten by our JML)

; $08 = attack elements (bits 0-3 vanilla, 4-7 extended), $06 = target slot.
; Returns A = multiplier ($100 = x1.0) plus 13 per extra attack element, like vanilla.
ExtTail:
    LDX $06
    JSL $80C3CA                                 ; Get_Affinity_Bonus: target vanilla element
    AND #$000F : STA $0A
    LDX $06
    JSR TargetExt                               ; innate ext element + armor (equipment.asm)
    ASL A : ASL A : ASL A : ASL A
    ORA $0A : STA $0A
    ; count attack elements (Y) and find the target row (first set bit of $0A)
    LDY #$0000 : STZ $04
    LDA $0A : BNE .row
    ; target has no element: neutral multiplier, still count attack elements
    LDA $08 : LDX #$0008
-   LSR A : BCC + : INY
+   DEX : BNE -
    LDA #$0100 : STA $04
    BRA .bonus
.row
    LDX #$0000
-   LSR A : BCS +
    INX : INX
    BRA -
+   STX $06                                     ; row offset = 2 * target element index
    LDA #$0001 : STA.w !ElemBit                        ; attack bit
    LDX $06                                     ; grid index = row + 16 * attack index
-   LDA $08 : AND.w !ElemBit : BEQ +
    INY
    LDA.l ElemGrid,x : CLC : ADC $04 : STA $04
+   TXA : CLC : ADC #$0010 : TAX
    ASL.w !ElemBit
    LDA.w !ElemBit : CMP #$0100 : BCC -
    LDA $04
    TYX
    JSL $80C8C2                                 ; Divide_A_by_X -> quotient in X
    STX $04
.bonus                                          ; + 13 for each attack element past the first
    LDA $04
    CPY #$0002 : BCC .done
    DEY
-   CLC : ADC #$000D
    DEY : BNE -
.done
    JML $80C3A9                                 ; RTS

; Grid: 8 columns (attack element) x 8 rows (target element), $100 = x1.0.
; Element order: Wind, Earth, Water, Fire, Lightning, Metal, Light, Dark.
; Vanilla 4x4 block copied from Seal of Rimsala's table.
ElemGrid:
    ;   target: Wind  Earth Water Fire  Light. Metal Light Dark
    dw $00CC,$019A,$0134,$0066,$0100,$0100,$0100,$0100     ; Wind attacks
    dw $0066,$00CC,$019A,$0134,$019A,$0066,$0100,$0100     ; Earth attacks
    dw $0134,$0066,$00CC,$019A,$0066,$0100,$0100,$0100     ; Water attacks
    dw $019A,$0134,$0066,$00CC,$0100,$019A,$0100,$0100     ; Fire attacks
    dw $0100,$0066,$019A,$0100,$00CC,$0100,$0100,$0100     ; Lightning attacks
    dw $0100,$019A,$0100,$0066,$0100,$00CC,$0100,$0100     ; Metal attacks
    dw $0100,$0100,$0100,$0100,$0100,$0100,$00CC,$019A     ; Light attacks
    dw $0100,$0100,$0100,$0100,$0100,$0100,$019A,$00CC     ; Dark attacks

; --- Status screen: show the extended element name ---------------------------
org $87A733 : JML ElemDisplayExt : NOP : NOP : NOP : NOP
org $87A776 : dl NewElemMenuNames
org $87A77F : dl NewElemMenuNames

org $A1E600
ElemDisplayExt:                                 ; X = slot*2
    LDA.w !ExtElem,x : AND #$000F : BEQ .vanilla
    LDX #$0006                                  ; first set bit -> name 6-9
-   LSR A : BCS +
    INX : BRA -
+   TXA
    JML $87A766                                 ; Load_entry_length
.vanilla
    LDA.w $120B,x : AND #$0F00
    BNE +
    JML $87A766                                 ; no element: "None" (A = 0)
+   JML $87A73B                                 ; vanilla element compare chain

NewElemMenuNames:                               ; 7 bytes each
    db "None  ",0, "Wind  ",0, "Earth ",0, "Water ",0, "Fire  ",0, "------",0
    db "Bolt  ",0, "Metal ",0, "Light ",0, "Dark  ",0

; --- Enemies: retagged enemies take an extended element instead of their vanilla one
org $829147 : JSL EnemyAffExt : NOP : NOP : NOP   ; LDA.L Data_Enemy_Affinity,X / STA Affinity,Y

org $A1E700
EnemyAffExt:                                    ; X = enemy ID*2, Y = slot*2
    PHX
    LDA.l $85C92D,x : STA.w !ElemTmp            ; vanilla affinity
    TXA : LSR A : TAX
    LDA.l ExtEnemyElem,x : AND #$000F
    STA.w !ExtElem,y
    BEQ +
    LDA.w !ElemTmp : AND #$F0FF : STA.w !ElemTmp ; drop the vanilla element
+   LDA.w !ElemTmp
    STA.w $120B,y
    PLX
    RTL

ExtEnemyElem:                                   ; by enemy ID (SoR order): 1 Lightning, 2 Metal, 4 Light, 8 Dark
    ; v1.0: Wight (48), Death Lich (66) Dark; Ghost and Phantom keep SoR's Wind/Earth; Mimic (38), Sword Master (64) Metal; Sphinx (68) Light
    db $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$02,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$01,$00,$00,$00,$00,$00,$01,$00,$00,$00,$00,$00,$02,$00,$00,$00,$00,$02,$00,$00,$08,$00,$08,$08,$04,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$02,$00,$08,$04,$04,$00,$00,$08,$00,$01,$00,$00,$00,$00,$00,$00
    db 0,0,0,0,0,0,0,0

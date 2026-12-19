; ---------------------------------------------------------------------------
; Elemental equipment for the new elements (data: gen_equipment.asm, from tools/gen_equipment.py).
; Weapons attack with their EquipExt element (after a vanilla weapon element, before Barrier,
; matching SoR's order). Body armor defends with it unless a Barrier / vanilla armor attribute
; is active. The equipment screen shows the new element on the Attr lines.
; ---------------------------------------------------------------------------
incsrc "gen_equipment.asm"

!EqWeapon = $1283
!EqArmor  = $129B

; --- attack: Sub_00C30C, after "weapon affinity AND #$F000" ($00/C317) ---------------
org $80C31A : JML WpnExtElem                    ; was BNE $C333 : LDX $04

; --- defense: ExtTail reads the target's extended element through TargetExt -----------
; (patched in elements.asm: "LDX $06 : JSR TargetExt")

; --- equipment screen Attr lines --------------------------------------------------------
org $80E0E3 : JML AttrWpnExt                    ; was AND #$F000 : XBA (weapon)
org $80E11C : JML AttrArmExt                    ; was AND #$F000 : XBA (armor)

org $A1F700
WpnExtElem:                                     ; Z = weapon has no vanilla element; Y = attacker slot*2
    BEQ +
    JML $80C333
+   CPY #$0008 : BCS .no                        ; enemies
    CPY #$0002 : BEQ .no                        ; spirit slot
    LDA.w !EqWeapon,y : AND #$00FF : TAX
    LDA.l EquipExt,x : AND #$000F : BEQ .no
    ASL A : ASL A : ASL A : ASL A
    STA $08
    JML ExtTail
.no
    LDX $04
    JML $80C31E

TargetExt:                                      ; X = target slot*2 -> A = target's ext element bits
    CPX #$0008 : BCS .innate
    CPX #$0002 : BEQ .innate
    LDA.w $120B,x : AND #$F000 : BNE .innate    ; Barrier / vanilla attribute wins
    LDA.w !EqArmor,x : AND #$00FF : TAX
    LDA.l EquipExt,x
    LDX $06
    ORA.w !ExtElem,x : AND #$000F
    RTS
.innate
    LDA.w !ExtElem,x : AND #$000F
    RTS

AttrWpnExt:                                     ; A = weapon affinity
    AND #$F000 : BEQ +
    XBA : JML $80E0E7                           ; vanilla element: vanilla icons
+   LDX.w $1041 : LDY.w $0CB3,x
    LDA.w !EqWeapon,y : AND #$00FF : TAX
    LDA.l EquipExt,x : AND #$000F : BEQ .none
    JSR ExtIconCopy
    LDA.l ExtIconStr+0,x : STA.w $1608
    LDA.l ExtIconStr+2,x : STA.w $160A
    SEP #$20 : LDA.l ExtIconStr+4,x : STA.w $160C : REP #$20
    JML $80E10E                                 ; on to the armor line
.none
    LDA #$0000 : JML $80E0E7                    ; "None"

AttrArmExt:
    AND #$F000 : BEQ +
    XBA : JML $80E120
+   LDX.w $1041 : LDY.w $0CB3,x
    LDA.w !EqArmor,y : AND #$00FF : TAX
    LDA.l EquipExt,x : AND #$000F : BEQ .none
    JSR ExtIconCopy
    LDA.l ExtIconStr+0,x : STA.w $160D
    LDA.l ExtIconStr+2,x : STA.w $160F
    SEP #$20 : LDA.l ExtIconStr+4,x : STA.w $1611 : REP #$20
    JML $80E147                                 ; PLY / REP / RTL
.none
    LDA #$0000 : JML $80E120

ExtIconCopy:                                    ; A = ext bits (non-zero) -> X = 5 * first set bit
    LDX #$0000
-   LSR A : BCS +
    INX : INX : INX : INX : INX
    BRA -
+   RTS

; ExtIconStr (icon codes + glyphs, or text until the icons exist) is in gen_equipment.asm

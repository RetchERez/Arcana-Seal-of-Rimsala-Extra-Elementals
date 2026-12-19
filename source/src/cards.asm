; v0.4: elemental cards for the new elements, sold on a third card-shop page.
; Card IDs: 1-4 Wind/Earth/Water/Fire, 5 Blood, 6 Fog, 7 Call Amulet (vanilla/SoR),
;           8 unused ("Call Amulet" is 11 letters: its terminator is entry 8's first byte),
;           9 Spark, 10 Steel, 11 Holy, 12 Dark (new; need the matching spirit owned).

; --- names (11 bytes per ID, bank $85 so the existing bank-5 immediates still work)
org $87970C : dl NewCardNames
org $879715 : dl NewCardNames
org $87A944 : dl NewCardNames
org $83E00E : dw NewCardNames&$FFFF             ; shop list filler (bank #$0005 kept)
org $85F66D : dw NewCardNames&$FFFF             ; battle card texts (bank #$0005 kept)
org $85F6D5 : dw NewCardNames&$FFFF

org $85B200
NewCardNames:
    db "          ",0, "Wind Card",0,0, "Earth Card",0, "Water Card",0
    db "Fire Card",0,0, "Blood Card",0, "Fog Card  ",0, "Call Amulet",0   ; 12 bytes: ends inside entry 8
    db 0,0,0,0,0,0,0,0,0,0                      ; rest of entry 8
    db "Spark Card",0, "Steel Card",0, "Holy Card",0,0, "Dark Card",0,0

; --- shop list, prices, entry count, page text
org $83DFE3 : dw 11                             ; Shop_Max_Entries: 4 + 4 + 3
org $83DFF4 : dw NewChoices&$FFFF               ; list filler: ADC #choices (bank $03 local)
org $83E02C : dl NewChoices
org $83E066 : dl NewChoices                     ; Buying_Cards
org $83E01B : dw NewPrices&$FFFF                ; LDA $E050,X (bank $03 local)
org $83E072 : dl NewPrices
org $83C074 : dl PageText                       ; previous-page script
org $83C089 : dl PageText                       ; next-page script
org $83E060 : JML BuyCardGate : NOP             ; Buying_Cards entry
org $83C0F7 : dl CantBuyText                    ; Card_No_Money's text call
!CardLocked = $1D2C

org $83EF00
NewChoices:                                     ; card ID per list entry (pages of 4)
    dw 1, 2, 3, 4,  6, 7, 5, 9,  10, 11, 12, 0,  0, 0, 0, 0
NewPrices:                                      ; by card ID
    dw 5, 10, 10, 10, 10, 100, 30, 350,  0, 10, 10, 10, 10

; --- descriptions, use type, effect
org $83E032 : dl NewCardDescPtrs
org $879748 : dl NewCardDescPtrs
org $83E038 : dl NewCardDescBanks
org $87974E : dl NewCardDescBanks
org $85F861 : dl NewCardUseType
org $85F62A : dl NewCardSpells
org $85F5F2 : JML CardEffectExt : NOP : NOP : NOP   ; LDX $18A5 / LDA.L base,X

org $A1EC00

; Shop page text: 4-line page for pages 1-2, 3-line page for page 3.
PageText:                                       ; inline args: 3b text, 1b offset (as Setup_Text_Parser_3b_1b)
    JSL $809B07 : STA $00                       ; GetASMCode_2b_far
    JSL $809AF8 : STA $02                       ; GetASMCode_1b_far
    JSL $809AF8                                 ; parser offset
    PHA
    LDX.w $103F
    LDA.w $09A3,x                               ; list offset of this page (0, 8, 16)
    CMP #$0010 : BCC .four
    LDA #$E081 : BRA +                          ; Healer_3_Items_For_Sale
.four
    LDA #$E033                                  ; Healer_4_Items_For_Sale
+   STA $00
    LDA #$0008 : STA $02
    PLA
    JML $80A688                                 ; Set_Text_Parser_long

; "Can't buy" message: swap in our line when the gate refused a locked card.
CantBuyText:                                    ; inline args as Setup_Text_Parser_3b_1b
    JSL $809B07 : STA $00
    JSL $809AF8 : STA $02
    JSL $809AF8
    PHA
    LDA.w !CardLocked : BEQ +
    STZ.w !CardLocked
    LDA.w #LockedCardText : STA $00
    LDA.w #LockedCardText>>16 : STA $02
+   PLA
    JML $80A688                                 ; Set_Text_Parser_long

LockedCardText: db $10,$BA,$CC,$88, "You must find that", $0D, "card's spirit first.", $7F, 0

; New cards can only be bought once their spirit has been found.
BuyCardGate:
    LDA.w $1885 : ASL A : TAX
    LDA.l NewChoices,x
    CMP #$0009 : BCC .ok
    CMP #$000D : BCS .ok
    SEC : SBC #$0005 : ASL A : TAX              ; card 9-12 -> spirit si 4-7
    LDA.l $808C34,x : AND.w $13A7 : BEQ .ok     ; bit set = not owned
    LDA #$0001 : STA.w !CardLocked              ; message picks the "find the spirit" line
    RTL                                         ; "can't buy" result
.ok
    STZ.w !CardLocked
    LDA.w $1885 : ASL A : TAX
    JML $83E065                                 ; continue: LDA.L choices,X ...

; Battle card effect: new cards pick Shot/Volley/Barrage by power like Wind..Fire.
CardEffectExt:
    LDX.w $18A5
    CPX #$0009 : BCC .vanilla
    CPX #$000D : BCS .vanilla
    TXA : SEC : SBC #$0009
    STA.w $1D26 : ASL A : CLC : ADC.w $1D26     ; (ID-9)*3
    CLC : ADC #$0015                            ; first new entry in NewCardSpells
    CLC : ADC.w $18A7 : DEC A                   ; + power - 1
    JML $85F628                                 ; TAX / LDA.L NewCardSpells,X / cast
.vanilla
    LDA.l $85F645,x
    JML $85F5F9

NewCardSpells:                                  ; vanilla 21 entries, then 3 per new card
    db $00,$01,$02,$03,$04,$05,$06,$07,$08,$09,$0A,$0B,$0C,$27,$3E,$18,$19,$1A,$1B,$59,$5A
    db $60,$61,$62, $64,$65,$66, $68,$69,$6A, $6B,$6C,$6D

NewCardUseType:
    db $00,$03,$03,$03,$03,$00,$00,$00, $00, $03,$03,$03,$03

NewCardDescPtrs:
    dw $90E0,$90F7,$9131,$916C,$91A7,$91E1,$9204,$9237, $90E0
    dw DescSpark&$FFFF, DescSteel&$FFFF, DescHoly&$FFFF, DescDark&$FFFF
NewCardDescBanks:
    dw $0008,$0008,$0008,$0008,$0008,$0008,$0008,$0008, $0008
    dw DescSpark>>16, DescSteel>>16, DescHoly>>16, DescDark>>16

DescSpark: db $10,$D6,$90,$88, "Attack with Lightning.",$0D,"Use more for stronger",$0D,"effect.",0
DescSteel: db $10,$D6,$90,$88, "Attack with Metal magic.",$0D,"Use more for stronger",$0D,"effect.",0
DescHoly:  db $10,$D6,$90,$88, "Attack with Light magic.",$0D,"Use more for stronger",$0D,"effect.",0
DescDark:  db $10,$D6,$90,$88, "Attack with Dark magic.",$0D,"Use more for stronger",$0D,"effect.",0

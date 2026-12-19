; v0.2: finding the new spirits. Chest type 5 = spirit card (value = spirit ID).
; The pickup uses the game's own "Found "..."." message and chest SFX.

org $87A85F : JML TreasureExt : NOP : NOP : NOP  ; replaces CMP #$FFFF / BEQ Empty / BRA Nothing

; Chapter 3, map $0105 (14,24): 800 GP -> Raiko
org $988D07 : dw $0005, $000A
; Chapter 4, map $0112 (7,24): Tent -> Ferro
org $988FC1 : dw $0005, $000B

; Chapter 5, map $0114 (1,24): 4000 GP -> Astra
org $98900B : dw $0005, $000C
; Chapter 5, map $0115 (3,28): Gold Flask -> Shade
org $989077 : dw $0005, $000D

org $A1E400

TreasureExt:                                    ; A = treasure type, X = value
    CMP #$FFFF : BNE +
    JML $87A8AF                                 ; Treasure_Empty
+   CMP #$0005 : BEQ .spirit
    JML $87A8BB                                 ; Treasure_Nothing_Here
.spirit
    TXA
    JSL NewGetNewSpirit                         ; owned, card not torn, full HP/MP
    ; Text_Display = "<name> Card", 0  (name from the 11-byte name table, spaces trimmed)
    LDX #$000B
    JSL $808A39                                 ; MultiplyTo1E00_far: $00 = A * 11
    LDX $00
    LDY #$0000
    SEP #$20
-   LDA.l NewCharNames,x
    BEQ +
    CMP #$20 : BEQ +
    STA.w $15AF,y
    INX : INY
    BRA -
+   LDX #$0000
-   LDA.l .card,x : STA.w $15AF,y
    BEQ +
    INX : INY
    BRA -
+   REP #$20
    JML $87A900                                 ; Sub_Item_Acquired: SFX, chest flag, message
.card
    db " Card", 0

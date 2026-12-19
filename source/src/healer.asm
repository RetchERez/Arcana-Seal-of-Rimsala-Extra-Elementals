; ---------------------------------------------------------------------------
; Spirit Healer: list up to 8 torn spirits, 4 per page (SoR's shop paging).
; Prototyped and tested by the healer investigation; see CHANGELOG.
; ---------------------------------------------------------------------------
; ---- Spirit Healer: list up to 8 torn spirits, 4 per page ----
!ExtTorn = $1D48                ; 8 words: full torn list ((si+1)*2), 0-padded (free WRAM; stack low-water seen $1DC6)

org $83E0DA : JML HealerList8 : NOP : NOP      ; replaces LDY #0 : LDX #0 (vanilla); was JML HealerList
org $83E170 : LDX.w !ExtTorn,y                  ; Sub_03E15E: selected spirit by absolute Shop_selection (was LDX $1895,Y)
org $83BF93 : dw HealerScrPgUp&$FFFF, HealerScrPgDn&$FFFF   ; revive-menu input results 4/5 (were $BF83 = ignore)

org $83F800                                     ; bank $03 free space (FF)
HealerScrPgUp:  db $07 : dl HealerPageUp   : db $1A : dw $BF63   ; then Choose_spirit (names, prompt, sprite, input loop)
HealerScrPgDn:  db $07 : dl HealerPageDown : db $1A : dw $BF63

org $A1C800                                     ; bank $A1 free space (00)
HealerList8:                                    ; out: Y = count*2, $1895 = first page, ExtTorn = all
    LDY #$0000
    LDX #$0000
-   LDA.w $13A7 : AND.l $808C34,x : BNE +       ; not owned
    LDA.w $13A7 : AND.l $808C44,x : BEQ +       ; not torn
    TXA : INC A : INC A
    STA.w !ExtTorn,y
    INY : INY
+   INX : INX
    CPX #$0010 : BCC -
    PHY
    LDA #$0000
-   CPY #$0010 : BCS +
    STA.w !ExtTorn,y : INY : INY : BRA -
+   LDX #$0000                                  ; page 0 -> $1895
-   LDA.w !ExtTorn,x : STA.w $1895,x
    INX : INX : CPX #$0008 : BCC -
    PLY
    JML $83E101                                 ; vanilla: count -> Shop_Max_Entries, pad, names, price

HealerPageDown:                                 ; engine returned 5: cursor on row 3 and more entries below
    LDA.w $1885 : INC A : STA.w $1885           ; Shop_selection -> first entry of next page
    STZ.w $188D                                 ; Shop_Curr_Selection = row 0
    BRA HealerPageLoad
HealerPageUp:                                   ; engine returned 4: cursor on row 0 and entries above
    LDA.w $1885 : DEC A : STA.w $1885           ; -> last entry of previous page
    LDA #$0003 : STA.w $188D                    ; row 3
HealerPageLoad:
    LDA.w $1885 : AND #$FFFC : ASL A : TAX      ; page start *2
    LDY #$0000
-   LDA.w !ExtTorn,x : STA.w $1895,y
    INX : INX : INY : INY : CPY #$0008 : BCC -
    JSL $83E11E                                 ; vanilla Loop_Torn_Spirits: name pointers for the 4 rows (+ price)
    LDY.w $103F                                 ; Selection_offset (cursor object)
    JSL $83E4C4                                 ; vanilla Shop_Update_Cursor_Return_3: move cursor sprite to new row
    RTL

; Layer B: 8-spirit state (ownership, torn, HP/MP), save block, level sync.
;
; Spirit index (si): IDs 1-4 -> si 0-3, new IDs $0A-$0D -> si 4-7.
; "si+1" (1-8) is used where vanilla code does DEC/ASL on the ID, so vanilla
; code that follows such a call keeps working unchanged.
; $13A7: bits 0-7 = spirit si NOT owned, bits 8-15 = spirit si torn
; (vanilla used bits 0-3 and 8-11; the generic bit tables cover all 8).

!SpHP = $1D00           ; 8 words, current HP by si (FFFF = full)
!SpMP = $1D10           ; 8 words, current MP by si
!SpTmp = $1D20          ; scratch word (block checksum)
!Magic = $5338          ; "8S"
!SSFlag = $1D2E         ; set only by the stage-select load (free RAM)
!SSMagic = $5353

; ---------------------------------------------------------------------------
; Call sites: ID -> si conversions
; ---------------------------------------------------------------------------
org $8582FF : JSL GetSlot2Si                    ; Update_SpiritHP: LDA slot2 / DEC
org $858309 : dw !SpHP
org $85830F : dw !SpMP

org $878CF8 : JSL GetSlot2Si                    ; torn flag on spirit death (LDX #2 / LDA $155B,X / DEC)

org $878D0C : JML NewGetNewSpirit               ; Get_New_Spirit_far (A = ID)

; Field regeneration (walk ticks)
org $87A798 : JSL GetSlot2SiP1Cmp9 : NOP : NOP
org $87A7A7 : dw !SpHP
org $87A7B5 : dw !SpHP
org $87A7BB : dw !SpMP
org $87A7C9 : dw !SpMP
org $87A7CC : dw $000E                          ; loop over 8 spirits
org $87A7CF : dl $808C34                        ; owned check table -> generic Bit_flags
org $87A7D8 : dl $808C44                        ; torn check table  -> generic bits 8-15
org $87A7E0 : JSL GetSlot2Si
org $87A7EC : dw !SpHP
org $87A7F4 : dw !SpHP
org $87A7F7 : dw !SpMP
org $87A7FF : dw !SpMP

; Max_HP_MP / Clear_spirit_HP_MP
org $87AAFD : dw $000E
org $87AB00 : dw !SpHP
org $87AB03 : dw !SpMP
org $87AB14 : JSL GetSlot2Si
org $87AB21 : dw !SpHP
org $87AB24 : dw !SpMP

; Set_LVL: new spirits share Rooks' level
org $87B2D5 : JML SetLvlExt : NOP : NOP

; IsNewSpirit / Update_Spirit_HPMP
org $87B961 : JSL GetSlot2Si
org $87B968 : dw !SpHP
org $87B979 : dw !SpMP
org $87B98A : JSL GetSlot2SiP1Cmp9 : NOP : NOP
org $87B999 : dw !SpHP
org $87B99F : dw !SpMP

; Torn checks, revival and "card is torn" text
org $87C26F : JSL GetSlot2SiP1Cmp9 : NOP : NOP
org $87C38C : JSL GetSlot2Si                    ; preceded by CPX #2, so $155B,X = slot 2
org $87C728 : JSL GetSlot2Si
org $87C768 : JSL GetSlot2Si
org $87C774 : dw NewElemNames&$FFFF                   ; spirit element names (6 bytes per si)
org $87C77C : dw NewElemNames>>16
org $87C92F : JSL GetSlot2Si
org $87C94A : dw NewCharNames&$FFFF                   ; name by ID (11 bytes per ID)
org $87C952 : dw NewCharNames>>16
org $87C98A : dw NewCharNames
org $87C992 : dw NewCharNames>>16

; New game: si 4-7 start not owned; HP/MP init covers 8 spirits
org $818085 : dw $00FE
org $818241 : JSL InitSpHPMP : RTS
org $818255 : JSL InitSpHPMP : RTS

; Inn: si 0-3 in the shared loop, si 4-7 in the extension
org $83DE49 : dw !SpHP
org $83DE4C : dw !SpMP
org $83DE52 : JSL InnHealExt : NOP : NOP : NOP

; Spirit healer
; (healer hook moved to healer.asm: HealerList8, up to 8 torn spirits with paging)
org $83E125 : dl NewSpiritNamePtrs
org $83E177 : dl NewSpiritTypes
org $83E195 : JSL IdToSiChk8
org $83E1B4 : dl NewSpiritTypes
org $83E1F1 : dw !SpHP
org $83E1F4 : dw !SpMP
org $83E200 : dl NewSpiritTypes

; Save / load: vanilla copy, then the 8-spirit block
org $80CA7D : JML SaveHook : NOP
org $80CABE : JML LoadHook : NOP

; ---------------------------------------------------------------------------
; Bank $85 free space (old EXP table, unused since layer A)
; ---------------------------------------------------------------------------
org $85A91A
incsrc "gen_bank05.asm"

; ---------------------------------------------------------------------------
; Code and small tables in bank $A1
; ---------------------------------------------------------------------------
org $A1C000

; A = character ID -> A = si+1 (1-8). 0 and 9 are returned unchanged.
IdToSiP1:
    CMP #$000A : BCC +
    SEC : SBC #$0005
+   RTL

; Replaces "LDA slot2 / CMP #9": A = si+1 or 9, flags as CMP #9.
GetSlot2SiP1Cmp9:
    LDA.w $155D
    CMP #$000A : BCC +
    SBC #$0005                                  ; carry is set here
+   CMP #$0009
    RTL

; Replaces "LDA slot2 / DEC A": A = si (8 if the slot is empty, as vanilla).
GetSlot2Si:
    LDA.w $155D
    CMP #$000A : BCC +
    SBC #$0005
+   DEC A
    RTL

; Replaces "DEC A / CMP #4" on an ID: A = si, carry set if not a spirit.
IdToSiChk8:
    JSL IdToSiP1
    DEC A
    CMP #$0008
    RTL

NewGetNewSpirit:                                ; A = ID of the spirit gained
    PHA : PHX : PHY
    JSL IdToSiP1
    DEC A : ASL A : TAX
    LDA.l $808BE4,x : AND.w $13A7 : STA.w $13A7 ; clear "not owned"
    LDA.l $808BF4,x : AND.w $13A7 : STA.w $13A7 ; clear "torn"
    LDA #$FFFF
    STA.w !SpHP,x : STA.w !SpMP,x
    PLY : PLX : PLA
    RTL

InitSpHPMP:
    PHX
    LDA #$FFFF
    LDX #$000E
-   STA.w !SpHP,x : STA.w !SpMP,x
    DEX : DEX : BPL -
    JSR ClearExtElem
    LDA #$FFFF
    PLX
    RTL

ClearExtElem:                                   ; extended elements of party slots
    PHX
    LDX #$0016
-   STZ.w $1D30,x
    DEX : DEX : BPL -
    PLX
    RTS

InnHealExt:
    PHX
    LDX #$000E
-   LDA.w $13A7 : AND.l $808C34,x : BNE +       ; not owned
    LDA.w $13A7 : AND.l $808C44,x : BNE +       ; torn: healer only
    LDA #$FFFF
    STA.w !SpHP,x : STA.w !SpMP,x
+   DEX : DEX
    CPX #$0008 : BCS -
    PLX
    LDA.w $1559 : SEC : SBC.w $189F             ; replaced instructions
    RTL

HealerList:                                     ; builds up to 4 torn spirits in $1895
    LDY #$0000
    LDX #$0000
-   LDA.w $13A7 : AND.l $808C34,x : BNE +       ; not owned
    LDA.w $13A7 : AND.l $808C44,x : BEQ +       ; not torn
    TXA : INC A : INC A
    STA.w $1895,y
    INY : INY
    CPY #$0008 : BCS ++                         ; menu holds 4
+   INX : INX
    CPX #$0010 : BCC -
++  JML $83E101

SetLvlExt:
    CMP #$0008 : BEQ +                          ; Axs (vanilla)
    CMP #$000A : BCC ++
    CMP #$000E : BCS ++
+   JML $87B2DB                                 ; Take_Rooks_LVL
++  RTL

; --- Save block: SRAM $70:1000 + slot*$28, outside the 6 checksummed regions
; layout: magic, HP x8, MP x8, sum (36 bytes)
SaveHook:                                       ; A = slot index
    PHA
    PHK : PER .ret-1                            ; vanilla RTL returns to .ret
    PHB : STA $00 : LDA $00                     ; replaced instructions
    JML $80CA82
.ret
    PLA
    JSR BlkOffset
    LDA #!Magic : STA.l $700000,x : STA.w !SpTmp
    LDY #$0000
-   LDA.w !SpHP,y : STA.l $700002,x
    CLC : ADC.w !SpTmp : STA.w !SpTmp
    INX : INX : INY : INY
    CPY #$0020 : BCC -
    LDA.w !SpTmp : STA.l $700002,x
    LDA #$FFFF
    RTL

LoadHook:
    PHA
    PHK : PER .ret-1
    PHB : STA $00 : LDA $00
    JML $80CAC3
.ret
    PLA
    JSR ClearExtElem
    CMP #$0005 : BNE +                          ; stage select always loads slot 5...
    LDX.w !SSFlag : CPX #!SSMagic : BNE +       ; ...flagged by StageSelLoad (slot 5 is also file 3's backup)
    STZ.w !SSFlag
    BRA .migrate                                ; preset's own HP/MP; new spirits full, not owned
+   JSR BlkOffset
    LDA.l $700000,x : CMP #!Magic : BNE .migrate
    STA.w !SpTmp
    PHX
    LDY #$0000
-   LDA.l $700002,x
    CLC : ADC.w !SpTmp : STA.w !SpTmp
    INX : INX : INY : INY
    CPY #$0020 : BCC -
    LDA.l $700002,x
    PLX                                         ; restore X before comparing:
    CMP.w !SpTmp                                ; PLX would clobber the flags
    BNE .migrate
    LDY #$0000
-   LDA.l $700002,x : STA.w !SpHP,y
    INX : INX : INY : INY
    CPY #$0020 : BCC -
    LDA #$FFFF
    RTL
.migrate                                        ; save from before this add-on
    JSR MigrateOld
    LDA #$FFFF
    RTL

BlkOffset:                                      ; A = slot -> X = SRAM offset
    AND #$0007 : ASL A : TAX
    LDA.l BlkOffs,x : TAX
    RTS
BlkOffs:
    dw $1000,$1028,$1050,$1078,$10A0,$10C8,$10F0,$10F0

MigrateOld:                                     ; vanilla HP/MP -> new arrays; new spirits not owned
    LDX #$0006
-   LDA.w $1353,x : STA.w !SpHP,x
    LDA.w $135B,x : STA.w !SpMP,x
    LDA #$FFFF
    STA.w !SpHP+8,x : STA.w !SpMP+8,x
    DEX : DEX : BPL -
    LDA.w $13A7 : ORA #$00F0 : AND #$0FFF : STA.w $13A7
    RTS

NewSpiritNamePtrs:                              ; by torn value (si+1)*2, bank $05/$85
    dw $9FDE, $9F86, $9F91, $9F9C, $9FA7        ; blank, Sylph, Dao, Marid, Efrite (vanilla table)
    dw (NewCharNames+11*$0A)&$FFFF, (NewCharNames+11*$0B)&$FFFF, (NewCharNames+11*$0C)&$FFFF, (NewCharNames+11*$0D)&$FFFF

NewSpiritTypes:                                 ; object type by (si+1)*2; $0D = skull card
    dw $000D, $0005, $0006, $0007, $0008
    dw $006C, $006D, $006E, $006F               ; new spirit object types (layer C)

NewElemNames:                                   ; 6 bytes per si
    db "Wind",0,0, "Earth",0, "Water",0, "Fire",0,0
    db "Bolt",0,0, "Metal",0, "Light",0, "Dark",0,0

; Stage select: SoR copies the preset to SRAM slot 5 and loads it, but slot 5 is also the automatic
; backup of save file 3, so LoadHook could pick up file 3's new-spirit block. Flag stage-select loads
; so LoadHook ignores that block for them.
org $80D01D : JML StageSelLoad                  ; replaces LDX $18D3 / first byte of LDA.l $80D048,x
org $A1F0E0
StageSelLoad:
    LDA #!SSMagic : STA.w !SSFlag
    LDX.w $18D3
    LDA.l $80D048,x
    JML $80D024

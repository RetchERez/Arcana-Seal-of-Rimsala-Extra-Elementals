; ---------------------------------------------------------------------------
; v1.0 art: the four new spirits' own cards (portrait / battle / attack).
; Every spirit card is loaded through Decomp_Setup2_3b_3b ($00:A035) with the
; source as an inline long pointer. While a new spirit is in the spirit slot,
; a request for its base spirit's card is redirected to the new spirit's card.
; Palettes come from art/final/palette_*.bin via tools/gen_layerc.py.
; ---------------------------------------------------------------------------
!GfxLo = $1D28
!GfxBk = $1D2A

org $80A039 : JSL GfxSwap                      ; was TAX : JSR GetASMCode_1b

org $A1F200
GfxSwap:                                        ; in: A = source low word. out: X = low, A = bank
    STA.w !GfxLo
    JSL $809AF8                                 ; GetASMCode_1b_far: source bank
    AND #$00FF : STA.w !GfxBk
    LDA.w $155D
    CMP #$000A : BCC .done
    CMP #$000E : BCS .done
    LDX #$0000
.loop
    LDA.l GfxSwapTable,x
    CMP #$FFFF : BEQ .done
    CMP.w $155D : BNE .next
    LDA.l GfxSwapTable+2,x : CMP.w !GfxLo : BNE .next
    LDA.w !GfxBk : AND #$007F : CMP.l GfxSwapTable+4,x : BNE .next
    LDA.l GfxSwapTable+6,x : STA.w !GfxLo
    LDA.l GfxSwapTable+8,x : STA.w !GfxBk
    BRA .done
.next
    TXA : CLC : ADC #$000A : TAX
    BRA .loop
.done
    LDX.w !GfxLo
    LDA.w !GfxBk
    RTL

GfxSwapTable:                                   ; spirit ID, base card (lo, bank), new card (lo, bank)
    dw $0A, $0E95A3&$FFFF, ($0E95A3>>16)&$7F, Art_raiko_portrait&$FFFF, Art_raiko_portrait>>16
    dw $0A, $0E99D9&$FFFF, ($0E99D9>>16)&$7F, Art_raiko_battle&$FFFF, Art_raiko_battle>>16
    dw $0A, $0E9D79&$FFFF, ($0E9D79>>16)&$7F, Art_raiko_attack&$FFFF, Art_raiko_attack>>16
    dw $0B, $0EAC91&$FFFF, ($0EAC91>>16)&$7F, Art_ferro_portrait&$FFFF, Art_ferro_portrait>>16
    dw $0B, $0EB08D&$FFFF, ($0EB08D>>16)&$7F, Art_ferro_battle&$FFFF, Art_ferro_battle>>16
    dw $0B, $0EB3D1&$FFFF, ($0EB3D1>>16)&$7F, Art_ferro_attack&$FFFF, Art_ferro_attack>>16
    dw $0C, $0E95A3&$FFFF, ($0E95A3>>16)&$7F, Art_astra_portrait&$FFFF, Art_astra_portrait>>16
    dw $0C, $0E99D9&$FFFF, ($0E99D9>>16)&$7F, Art_astra_battle&$FFFF, Art_astra_battle>>16
    dw $0C, $0E9D79&$FFFF, ($0E9D79>>16)&$7F, Art_astra_attack&$FFFF, Art_astra_attack>>16
    dw $0D, $0EB715&$FFFF, ($0EB715>>16)&$7F, Art_shade_portrait&$FFFF, Art_shade_portrait>>16
    dw $0D, $0EBB0E&$FFFF, ($0EBB0E>>16)&$7F, Art_shade_battle&$FFFF, Art_shade_battle>>16
    dw $0D, $0EBEA9&$FFFF, ($0EBEA9>>16)&$7F, Art_shade_attack&$FFFF, Art_shade_attack>>16
    dw $FFFF

org $A38000
Art_raiko_portrait: incbin "../art/final/raiko_portrait.hal"
Art_raiko_battle: incbin "../art/final/raiko_battle.hal"
Art_raiko_attack: incbin "../art/final/raiko_attack.hal"
Art_ferro_portrait: incbin "../art/final/ferro_portrait.hal"
Art_ferro_battle: incbin "../art/final/ferro_battle.hal"
Art_ferro_attack: incbin "../art/final/ferro_attack.hal"
Art_astra_portrait: incbin "../art/final/astra_portrait.hal"
Art_astra_battle: incbin "../art/final/astra_battle.hal"
Art_astra_attack: incbin "../art/final/astra_attack.hal"
Art_shade_portrait: incbin "../art/final/shade_portrait.hal"
Art_shade_battle: incbin "../art/final/shade_battle.hal"
Art_shade_attack: incbin "../art/final/shade_attack.hal"

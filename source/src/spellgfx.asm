; ---------------------------------------------------------------------------
; v1.0 spell effects: three new effect sheets (sets 13-15) for the new elements.
; Draw_Spellcast ($07:8340) picks set n from Spell_palette (SpPal) and reads three
; 12-entry tables: graphics pointer, graphics bank, palette pointer (palette is
; copied with MVN from bank $0D, so the new palette lives in bank $0D).
; ---------------------------------------------------------------------------
org $87834F : dl SpellGfxBank
org $878354 : dl SpellGfxPtr
org $878370 : dl SpellPalPtr

org $8DE480
SpellPalNew: incbin "../art/spells_final/spell_palette.bin"

org $A1F300
SpellGfxPtr:
    dw WindSheet1&$FFFF, WindSheet2&$FFFF, WindSheet3&$FFFF, $C608, $CB7A, $CB7A, $CD49, $D34C, $D7E5, $DDE9, $DFD6, $DFD6
    dw SpellSheet1&$FFFF, SpellSheet2&$FFFF, SpellSheet3&$FFFF
SpellGfxBank:
    dw WindSheet1>>16, WindSheet2>>16, WindSheet3>>16, $000D, $000D, $000D, $000D, $000D, $000D, $000D, $000D, $000D
    dw SpellSheet1>>16, SpellSheet2>>16, SpellSheet3>>16
SpellPalPtr:
    dw $95F2, $95F2, $95F2, $9612, $9632, $9652, $9672, $9692, $96B2, $96D2, $96F2, $9712
    dw SpellPalNew&$FFFF, SpellPalNew&$FFFF, SpellPalNew&$FFFF

org $A3C000
SpellSheet1: incbin "../art/spells_final/spell_tier1_shot.hal"
SpellSheet2: incbin "../art/spells_final/spell_tier2_volley.hal"
SpellSheet3: incbin "../art/spells_final/spell_tier3_barrage.hal"

; Seal of Rimsala's own sets 1-3 with the lightning quadrant redrawn as wind (Gale Shot/Volley/Barrage
; and the wind combos). Water, fire and rock quadrants are unchanged; palette $0D:95F2 unchanged.
; Built by tools/prep_wind.py from art/wind_src (ChatGPT strips).
org $A3E000
WindSheet1: incbin "../art/wind_final/wind_sheet1.hal"
WindSheet2: incbin "../art/wind_final/wind_sheet2.hal"
WindSheet3: incbin "../art/wind_final/wind_sheet3.hal"

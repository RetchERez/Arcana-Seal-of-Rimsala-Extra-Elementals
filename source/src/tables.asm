; Layer A: per-character tables relocated to bank $A1 with room for IDs $0A-$0D.
; Only the operands that read each table change; vanilla entries are byte-identical.

; --- Character names (11 bytes/ID) --------------------------------------------
org $07A6C3 : dl NewCharNames
org $07A6CC : dl NewCharNames

; --- Job titles (17 bytes/ID) -------------------------------------------------
org $07A6EE : dl NewJobTitles
org $07A6F7 : dl NewJobTitles

; --- EXP to next level (120 bytes/ID) -----------------------------------------
org $07B29C : dl NewExpTable
; Seal of Rimsala's own EXP checks (modifications_v3.asm, bank $87)
org $87FF30 : dl NewExpTable
org $87FF59 : dl NewExpTable
org $87FF8E : dl NewExpTable
org $87FF98 : dl NewExpTable
org $87FFA2 : dl NewExpTable

; --- Level-up stats ($2D0 bytes/ID) --------------------------------------------
org $07B382 : dl NewLevelUpStats
org $07B39A : dl NewLevelUpStats
org $07B3B2 : dl NewLevelUpStats
org $07B3CA : dl NewLevelUpStats
org $07B3E2 : dl NewLevelUpStats
org $07B3FA : dl NewLevelUpStats

; --- Spell pointer tables (2 bytes/ID each) -----------------------------------
org $07809F : dl NewLevelupSpellPtrs
org $07AC12 : dl NewLevelupSpellPtrs
org $0780A5 : dl NewLevelupSpellBanks
org $07AC18 : dl NewLevelupSpellBanks
org $0780CC : dl NewSpellListPtrs
org $07AC3F : dl NewSpellListPtrs
org $0780D2 : dl NewSpellListBanks
org $07AC45 : dl NewSpellListBanks

org $A18000
incsrc "gen_tables.asm"

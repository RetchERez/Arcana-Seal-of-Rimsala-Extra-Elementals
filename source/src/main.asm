; Arcana — 8 Spirits, an add-on for Seal of Rimsala v3.0
; Assemble with Asar onto a copy of Arcana (USA) patched with sor_v3.ips.
; Seal of Rimsala is FastROM and already 2 MiB; its expansion data sits in
; $20:802F-$20:B7D8, so this add-on uses bank $21 ($A1) onward.
; Engine reference: SarahShinespark/arcana-disassembly.

lorom
math pri on

incsrc "tables.asm"
incsrc "spirits.asm"
incsrc "callmenu.asm"
incsrc "elements.asm"
incsrc "acquire.asm"
incsrc "cards.asm"
incsrc "fixes.asm"
incsrc "art.asm"
incsrc "spellgfx.asm"
incsrc "healer.asm"
incsrc "equipment.asm"

# Arcana: Seal of Rimsala - Extra Elementals v1.0
### An add-on patch for *Seal of Rimsala* v3.0

Adds four new summonable spirits and four new elements (Lightning, Metal, Light, Dark) to *Arcana* (SNES, HAL Laboratory, 1992), on top of SarahShinespark's *Seal of Rimsala* v3.0.

*AI-Directed by Retch.*

![Astra casts Radiance](screenshots/Astra%20casts%20Radiance.gif)

| | |
|---|---|
| ![](screenshots/08%20Raiko%20-%20Thunderclap.png) | ![](screenshots/10%20Ferro%20-%20Ironfall.png) |
| ![](screenshots/13%20Astra%20-%20Radiance.png) | ![](screenshots/15%20Shade%20-%20Nightfall.png) |
| ![](screenshots/01%20Status%20-%20Dawn%20Blade%20%28Light%29%20and%20Steel%20Mail%20%28Metal%29.png) | ![](screenshots/05%20Battle%20-%20Weapons%20menu%20with%20the%20new%20gear.png) |

**Download:** the patch is in [`patch/`](patch/) and attached to the v1.0 release.


> **Not affiliated with Seal of Rimsala's creator.** This is an independent fan add-on. It is not affiliated with, endorsed by, or connected to SarahShinespark, the creator of *Seal of Rimsala*, or to HAL Laboratory.

**This is an add-on, not a standalone hack.** It does not contain Seal of Rimsala or any ROM data from it. You must patch your ROM to Seal of Rimsala v3.0 first; this patch only applies on top of that (it checks the ROM and refuses anything else).

| Spirit | Element | Role | Found |
|---|---|---|---|
| Raiko | Lightning | fast, accurate, fragile | Chapter 3, Ice Mine 1F |
| Ferro | Metal | sturdy caster, petrify/silence control | Chapter 4 |
| Astra | Light | healer and support | Chapter 5, Bizance Castle |
| Shade | Dark | glass cannon, drain magic | Chapter 5 |

New spirits share the spirit slot and Call menu with Sylph, Dao, Marid and Ifrit, share Rooks' level, can be torn and revived at the Spirit Healer (which now lists up to 8 torn spirits), and save with your game. Each has its own card art (portrait, battle, attack), its own spells with their own effects, and an element of its own.

## Cards
Every Spirit Healer also sells Spark, Steel, Holy and Dark Cards (10 GP) once you have found the matching spirit.

## Elemental gear
Eight new items carry the new elements, found in chests along the way: Thunder Whip, Spark Bracelet, Titan Maul, Steel Mail, Saint Robe, Shade Shield, Dawn Blade and Night Plate. Weapons add their element to attacks, armour to defence, and the bracelet, shield and Dawn Blade can be raised in battle to cast a spell.

## Elements
Each element resists itself (x0.8). Lightning beats Water and is weak against Earth. Metal beats Earth and is weak against Fire (Fire melts it). Light and Dark hit each other for x1.6. Every other pairing is x1.0, and vanilla element pairs are unchanged. Some regular enemies now carry the new elements (bosses and dragons are unchanged).

Because Lightning is now its own element, Seal of Rimsala's Wind is made fully wind-themed: Gale Shot / Gale Volley / Gale Barrage with new wind animations and a whoosh sound, Sylph's Paralyze Gust All, and the Gale Blade (was Thunder Blade). Stats and effects are unchanged.

## Installing (order matters)
1. Start from an unheadered **Arcana (USA)** ROM: CRC32 `C891B297`.
2. Apply **Seal of Rimsala v3.0** (`sor_v3.ips`, from its romhacking.net page). Result must be: CRC32 `D8F4E882`, SHA-256 `d8d440a9aa4281576b523c04768910800e0d96b47f50ccf1107cb037fa2f8d56`.
3. Apply `Arcana Seal of Rimsala - Extra Elementals v1.0.bps` to that ROM with Flips, beat, or the romhacking.net online patcher.
   Result: CRC32 `610F12A9`, SHA-256 `4435069be02a171f0b67c9c676ff238e5a4f6cbafc30bb6f5601d3fe4f94829c`.

Saves from Seal of Rimsala v3.0 load fine; the new spirits start not yet found.

## Credits
- **AI-Directed by Retch:** concept, design decisions, direction and playtesting.
- Code, reverse engineering, testing and documentation: Claude (Anthropic), under Retch's direction.
- New spirit card, spell-effect and element-icon art: ChatGPT, under Retch's direction.
- *Seal of Rimsala* and the public Arcana disassembly: SarahShinespark. This add-on requires Seal of Rimsala and does not include it.
- *Arcana*: HAL Laboratory.

## Disclaimer
Not affiliated with, endorsed by, or connected to SarahShinespark (creator of *Seal of Rimsala*) or HAL Laboratory. No ROMs or ROM data are distributed: the patch only works on a Seal of Rimsala v3.0 ROM that you make yourself from your own copy of *Arcana*.

---

Unofficial fan project. Ownership, reuse and warranty: [legal notice](LEGAL.md)

# Source

The hand-written assembly (`src/`) and the build tools (`tools/`) for the add-on. The released `.bps` in `patch/` is the supported way to play; building from source is for people who want to study or extend the hack.

**Not included, on purpose:**
- `art/`: the fitted card and spell-effect graphics. They contain pixels from the original game (the card frame and SoR's original spell frames), so they are not redistributed.
- `src/gen_*.asm`: generated at build time from your own Seal of Rimsala v3.0 ROM by `tools/gen_*.py`.

**Building** (needs asar, Python 3 with Pillow, and your own Seal of Rimsala v3.0 ROM, CRC32 D8F4E882): set the `ORIG`, `ASAR` and `DISASM` environment variables, provide the art files, then run `./build.sh 1.0`. The script writes the ROM and the BPS and verifies the round trip.

Built on SarahShinespark's public Arcana disassembly for labels and addresses. Not affiliated with SarahShinespark or HAL Laboratory.

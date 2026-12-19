#!/bin/sh
# Build Arcana Seal of Rimsala - Elementals Add-On. Usage: ./build.sh <version>   e.g. ./build.sh 0.1a
set -e
cd "$(dirname "$0")"
VER=${1:?version}
ORIG=${ORIG:?set ORIG to your Seal of Rimsala v3.0 ROM (CRC32 D8F4E882)}
ASAR=${ASAR:-asar}
OUT=build/Arcana_8Spirits_v$VER.sfc
mkdir -p build
python3 tools/gen_tables.py "$ORIG" src/gen_tables.asm
python3 tools/gen_layerc.py "$ORIG" ${DISASM:?set DISASM to a clone of SarahShinespark/arcana-disassembly}/bank_05.asm src/gen_layerc.asm
python3 tools/gen_spells.py "$ORIG" src/gen_spells.asm
python3 tools/gen_equipment.py "$ORIG" src/gen_equipment.asm
cp "$ORIG" "$OUT"
"$ASAR" --fix-checksum=on src/main.asm "$OUT"
python3 tools/mkbps.py "$ORIG" "$OUT" "build/Arcana_8Spirits_v$VER.bps"
python3 - "$OUT" <<'E'
import sys, zlib, hashlib
b = open(sys.argv[1], 'rb').read()
print(f"{sys.argv[1]}  {len(b)} bytes  CRC32 {zlib.crc32(b):08X}  SHA-256 {hashlib.sha256(b).hexdigest()}")
E

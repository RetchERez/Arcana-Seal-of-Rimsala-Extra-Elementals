import os
#!/usr/bin/env python3
"""Layer C generator: clone spirit object scripts and extend ID-indexed script switches.

usage: gen_layerc.py base.sfc bank05.asm out.asm

- Each new spirit's object script is a relocated copy of a base spirit's script
  (bytes from the base ROM; operand positions from the public disassembly).
  The copy gets the new character ID. Element stays the base's until the
  element system exists (v0.2).
- Clones are placed in bank $85 free space (old level-up stat table, unused
  since layer A).
- The three bank $05 switches on character ID get 13-entry tables. A wrapper
  around the ID load remaps 10-13 -> 9-12 and 9 -> 13 so the empty slot still
  falls through.
"""
import re, sys

BASE, DIS, OUT = sys.argv[1:4]
d = open(BASE, 'rb').read()

def fo(a):
    return ((a >> 16) & 0x7F) * 0x8000 + (a & 0x7FFF)

def w16(a):
    return d[fo(a)] | d[fo(a) + 1] << 8

# vanilla script ranges [start, end) in bank $05; the shared tileset table at
# $05/8834 is not part of any range.
RANGES = {1: (0x058645, 0x058834), 2: (0x05884E, 0x0589EB),
          3: (0x0589EB, 0x058B88), 4: (0x058B88, 0x058D25)}
ELEM = {1: 0x0100, 2: 0x0200, 3: 0x0400, 4: 0x0800}
# new spirit ID -> (object type, base spirit ID)
NEW = {0x0A: (0x6C, 1), 0x0B: (0x6D, 3), 0x0C: (0x6E, 1), 0x0D: (0x6F, 4)}
CLONE_ORG = 0x85AA00          # bank $85 free space start for clones
FREE_END = 0x85C6A2           # end of the old stat table

lines = open(DIS).read().split('\n')
pat = re.compile(r'^\s+(\S+)\s+(\S*)\s*;([0-9A-F]{6})\|([0-9A-F]{6})?;')
BRANCH = {'BRA', 'BEQ', 'BNE', 'BCC', 'BCS', 'BPL', 'BMI', 'BVC', 'BVS', 'BRL', 'PER'}

def relocs(start, end):
    """Operand fixups inside [start,end): list of (offset, size)."""
    out = []
    for l in lines:
        m = pat.match(l)
        if not m or not m.group(4):
            continue
        mn, addr, tgt = m.group(1), int(m.group(3), 16), int(m.group(4), 16)
        if not (start <= addr < end) or not (start <= tgt < end):
            continue
        if mn == 'dw':
            out.append((addr - start, 2))
        elif mn == 'dl':
            out.append((addr - start, 3))
        elif mn == 'db':
            raise SystemExit(f"db with in-range target at {addr:06X}: check by hand")
        else:
            base = mn.split('.')[0]
            if base in BRANCH:
                continue
            size = 3 if (mn.endswith('.L') or base in ('JSL', 'JML')) else 2
            out.append((addr - start + 1, size))
    # 16-bit immediates holding a script address (LDA #$xxxx / LDY #$0005 pairs)
    imm = re.compile(r'^\s+LDA\.W #\$([0-9A-F]{4})\s*;([0-9A-F]{6})\|')
    for l in lines:
        m = imm.match(l)
        if not m:
            continue
        v, addr = int(m.group(1), 16), int(m.group(2), 16)
        if start <= addr < end and (start & 0xFFFF) <= v < (end & 0xFFFF):
            out.append((addr - start + 1, 2))
    return out

def clone(nid, typ, base, org):
    start, end = RANGES[base]
    b = bytearray(d[fo(start):fo(end)])
    fixed = set()
    for off, size in relocs(start, end):
        v = b[off] | b[off + 1] << 8
        if size == 3:
            v |= b[off + 2] << 16
        new = (v & 0xFFFF) - (start & 0xFFFF) + (org & 0xFFFF)
        assert (start & 0xFFFF) <= (v & 0xFFFF) < (end & 0xFFFF), (hex(start + off), hex(v))
        b[off] = new & 0xFF
        b[off + 1] = (new >> 8) & 0xFF
        if size == 3:
            b[off + 2] = 0x85            # FastROM mirror of bank $05
        fixed.update(range(off, off + size))
    # header: 0F 02 01 00 | 07 <Set_character_ID_2b> <ID> | 24 02 | 07 <OR_element> <elem>
    assert b[0:5] == bytes([0x0F, 0x02, 0x01, 0x00, 0x07]) and b[8] == base and b[9] == 0
    assert b[16] | b[17] << 8 == ELEM[base]
    b[8] = nid
    # palette loads: 07 <Gfx_GetPalette> <src 3b> -> recoloured copy for this spirit
    for i in range(len(b) - 7):
        if b[i] == 0x07 and b[i + 1] == PAL_CALL & 0xFF and b[i + 2] == (PAL_CALL >> 8) & 0xFF \
                and (b[i + 3] & 0x7F) == PAL_CALL >> 16:
            src = b[i + 4] | b[i + 5] << 8 | b[i + 6] << 16
            lab = f"Pal_{nid:02X}_{src & 0xFFFFFF:06X}"
            if lab not in [l for l, _ in pal_out]:
                pal_out.append((lab, recolour(src, nid)))
            pal_fix.append((org + i + 4, lab))
    ext = {0x0A: 0x0010, 0x0B: 0x0020, 0x0C: 0x0040, 0x0D: 0x0080}[nid]
    b[16], b[17] = ext & 0xFF, ext >> 8              # extended element only, no vanilla one
    # review: in-range-looking words that were not relocated
    warn = []
    for i in range(len(b) - 1):
        v = b[i] | b[i + 1] << 8
        if i not in fixed and (start & 0xFFFF) <= v < (end & 0xFFFF) and v >= 0x8000 \
                and not (0x80 <= b[i + 1] <= 0x9F and i >= 2 and b[i - 2] == 0x07):  # dl bank byte
            warn.append(f"{start + i:06X}:{v:04X}")
    return bytes(b), warn

import colorsys
# Palette recolours: (hue degrees or None to keep, saturation x, value x)
RECOLOUR = {0x0A: (215, 1.10, 1.05), 0x0B: (210, 0.15, 1.05), 0x0C: (48, 0.40, 1.20), 0x0D: (275, 0.90, 0.72)}
PAL_CALL = 0x00A140            # Gfx_GetPalette_3b_1b_2b
pal_out = []                   # (label, bytes)

ART_PAL = {0x0A: "raiko", 0x0B: "ferro", 0x0C: "astra", 0x0D: "shade"}
def recolour(src, nid):
    raw = d[fo(src):fo(src) + 0x16]
    pf = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art", "final", f"palette_{ART_PAL[nid]}.bin")
    if os.path.exists(pf):                      # final art palette (shared entries 0-3 and 10 kept)
        pal = open(pf, "rb").read()
        assert len(pal) == 0x16 and all(pal[2*i:2*i+2] == raw[2*i:2*i+2] or i not in (0, 1, 2, 3, 10) for i in range(11)), pf
        return pal
    hue, sm, vm = RECOLOUR[nid]
    outb = bytearray()
    for i in range(0, 0x16, 2):
        c = raw[i] | raw[i + 1] << 8
        r, g, b = (c & 31) / 31, ((c >> 5) & 31) / 31, ((c >> 10) & 31) / 31
        h, sat, v = colorsys.rgb_to_hsv(r, g, b)
        if i // 2 in (0, 1, 2, 3, 10):      # shared with the UI frame in every spirit palette: keep
            outb += raw[i:i + 2]
            continue
        if sat > 0.05:
            h = hue / 360 if hue is not None else h
        sat = min(1, sat * sm); v = min(1, v * vm)
        r, g, b = colorsys.hsv_to_rgb(h, sat, v)
        c = round(r * 31) | round(g * 31) << 5 | round(b * 31) << 10
        if i == 0:
            c = raw[0] | raw[1] << 8
        outb += bytes([c & 0xFF, c >> 8])
    return bytes(outb)

out = ["; AUTO-GENERATED by tools/gen_layerc.py - do not edit", ""]
org = CLONE_ORG
reloc_map = {}
pal_fix = []
for nid, (typ, base) in NEW.items():
    data, warn = clone(nid, typ, base, org)
    start, end = RANGES[base]
    reloc_map[nid] = (start, end, org)
    out.append(f"; ID ${nid:02X}: object type ${typ:02X}, cloned from ID {base} "
               f"(${start:06X}-${end - 1:06X})")
    if warn:
        out.append("; review (unrelocated in-range-looking words): " + " ".join(warn))
        print(f"ID {nid:02X} review:", " ".join(warn))
    out.append(f"org ${org:06X}")
    out.append(f"Spirit{nid:02X}Script:")
    for i in range(0, len(data), 16):
        out.append("    db " + ",".join(f"${x:02X}" for x in data[i:i + 16]))
    org += len(data)
    org = (org + 0xF) & ~0xF

def mapped(nid, tgt):
    """Case target for a new spirit: the clone's copy if inside its base range."""
    start, end, corg = reloc_map[nid]
    t = 0x050000 | tgt
    if start <= t < end:
        return (t - start + corg) & 0xFFFF
    return tgt

# recoloured palettes (bank $A1) and the clone operands that load them
out.append("\n; spirit palettes")
for at, lab in pal_fix:
    out.append(f"org ${at:06X} : dl {lab}")
out.append("org $A1EA00")
for lab, data in pal_out:
    out.append(f"{lab}:")
    out.append("    db " + ",".join(f"${x:02X}" for x in data))

# palette swap table for the field panel (base spirit palette -> new spirit's)
out.append("PalSwapTable:                  ; ID, source low word, source bank, replacement (long)")
for lab, data in pal_out:
    nid = int(lab[4:6], 16); src = int(lab[7:], 16)
    out.append(f"    dw ${nid:04X}, ${src & 0xFFFF:04X}, ${(src >> 16) & 0x7F:04X} : dl {lab} : db 0")
out.append("    dw $FFFF")

# Extended switches: (switch addr, opcode, ID-load dl operand addr)
SW = [(0x05844F, 0x11, 0x05844A), (0x0597EA, 0x11, 0x0597E5), (0x059882, 0x12, 0x05987D)]
for sw, op, dlop in SW:
    assert d[fo(sw)] == op and d[fo(sw) + 1] == 9
    tbl = [w16(sw + 2 + 2 * i) for i in range(9)]
    after = (sw + 2 + 18) & 0xFFFF
    for nid, (typ, base) in NEW.items():
        tbl.append(mapped(nid, tbl[base]))
    out.append(f"\n; switch at ${sw:06X}: 13 entries (ID 9 remapped to 13 falls through)")
    out.append(f"org ${0x800000 | dlop:06X} : dl LoadIdRemap")
    out.append(f"org ${0x800000 | sw:06X} : db $1A : dw ExtSw_{sw:06X}")
    out.append(f"org ${org:06X}")
    out.append(f"ExtSw_{sw:06X}:")
    out.append(f"    db ${op:02X}, 13")
    out.append("    dw " + ", ".join(f"${t:04X}" for t in tbl))
    out.append(f"    db $1A : dw ${after:04X}")
    org += 2 + 26 + 3

assert org <= FREE_END, hex(org)

# Object type tables: $6C entries x 3 bytes each, relocated to bank $A1 with 4 new types.
NOBJ = 0x6C
objt = bytearray(d[fo(0x00A1D6):fo(0x00A1D6) + NOBJ * 3])
tilet = bytearray(d[fo(0x00A31A):fo(0x00A31A) + NOBJ * 3])
spirit_tile = tilet[5 * 3:5 * 3 + 3]
out.append("\n; object type tables (types $00-$6B copied, $6C-$6F = new spirits)")
out.append("org $808DA6 : dl NewObjTable+2")
out.append("org $808DAE : dl NewObjTable")
out.append("org $808DFB : dl NewTileTable")
out.append("org $808E02 : dl NewTileTable+2")
out.append("org $A1B400")
out.append("NewObjTable:")
for i in range(0, len(objt), 3):
    out.append(f"    dl ${objt[i] | objt[i+1] << 8 | objt[i+2] << 16:06X}")
for nid, (typ, base) in NEW.items():
    out.append(f"    dl Spirit{nid:02X}Script          ; type ${typ:02X}")
out.append("NewTileTable:")
for i in range(0, len(tilet), 3):
    out.append(f"    dl ${tilet[i] | tilet[i+1] << 8 | tilet[i+2] << 16:06X}")
for nid in NEW:
    out.append(f"    dl ${spirit_tile[0] | spirit_tile[1] << 8 | spirit_tile[2] << 16:06X}")
out.append(f"\n; bank $85 clone/switch area ends at ${org:06X}")
# Other per-ID tables (IDs 0-9 copied, $0A-$0D added), relocated to bank $A1.
GLYPH = {c: v for c, v in zip("ROKSYLPHD AMITEFX", range(0x07, 0x18))}
LABELS = {0x0A: "RAIKO", 0x0B: "FERRO", 0x0C: "ASTRA", 0x0D: "SHADE"}
def words(a, n):
    return [w16(a + 2 * i) for i in range(n)]
out.append("\n; portrait name labels, battle message pointers, equipment flags")
out.append("org $878F9B : dl NewNameTilePtrs")
out.append("org $878FA1 : dl NewNameTileBanks")
for site, lab in ((0x87B70C, "NewCritPtrs"), (0x87B712, "NewCritBanks"), (0x87B768, "NewGotCritPtrs"),
                  (0x87B76E, "NewGotCritBanks"), (0x87B7B4, "NewDodgePtrs"), (0x87B7BA, "NewDodgeBanks")):
    out.append(f"org ${site:06X} : dl {lab}")
out.append("org $879CC3 : dl NewEquipBits")
out.append("org $87A24D : dl NewEquipBits")
out.append("org $A1B800")
out.append("NewNameTilePtrs:")
out.append("    dw " + ", ".join(f"${v:04X}" for v in words(0x078FC1, 10)) + ", " +
           ", ".join(f"NameTiles_{n:02X}&$FFFF" for n in LABELS))
out.append("NewNameTileBanks:")
out.append("    dw " + ", ".join(f"${v:04X}" for v in words(0x078FD5, 10)) + ", " +
           ", ".join(f"NameTiles_{n:02X}>>16" for n in LABELS))
for n, txt in LABELS.items():
    assert len(txt) <= 5 and all(c in GLYPH for c in txt), txt
    t = txt.center(5)
    out.append(f"NameTiles_{n:02X}:                   ; {txt}")
    out.append("    db $00, $05, $01")
    out.append("    dw " + ", ".join(f"${0x1C00 | GLYPH[c]:04X}" for c in t))
for lab, tp, tb in (("Crit", 0x07B731, 0x07B743), ("GotCrit", 0x07B782, 0x07B794), ("Dodge", 0x07B7CE, 0x07B7E0)):
    p, b = words(tp, 10), words(tb, 10)
    out.append(f"New{lab}Ptrs:")
    out.append("    dw " + ", ".join(f"${v:04X}" for v in p + [p[NEW[n][1]] for n in NEW]))
    out.append(f"New{lab}Banks:")
    out.append("    dw " + ", ".join(f"${v:04X}" for v in b + [b[NEW[n][1]] for n in NEW]))
eq = list(d[fo(0x07A332):fo(0x07A332) + 10])
out.append("NewEquipBits:")
out.append("    db " + ", ".join(f"${v:02X}" for v in eq + [eq[NEW[n][1]] for n in NEW]))

open(OUT, 'w').write("\n".join(out) + "\n")
print("wrote", OUT, "end", hex(org))

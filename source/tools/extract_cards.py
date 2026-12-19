"""Dump Arcana's spirit cards (portrait/battle/attack) from the ROM to 40x64 PNGs.
Usage: python3 extract_cards.py "Arcana (USA).sfc" outdir      (headerless; SoR v3.0 works too)"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from PIL import Image
from hal_decomp import decompress

def fo(a): return ((a >> 16) & 0x7F) * 0x8000 + (a & 0x7FFF)       # LoROM -> file offset

CARDS = {  # name: (portrait, battle, attack, portrait palette, battle/attack palette)
    "sylph": (0x0E95A3, 0x0E99D9, 0x0E9D79, 0x0D9338, 0x0D9338),
    "dao":   (0x0EA12C, 0x0EA4DF, 0x0EA8CD, 0x0D934E, 0x0D934E),
    "marid": (0x0EAC91, 0x0EB08D, 0x0EB3D1, 0x0D9364, 0x0D946C),
    "ifrit": (0x0EB715, 0x0EBB0E, 0x0EBEA9, 0x0D937A, 0x0D937A),
}

def palette(rom, a):
    """16-entry palette as the game builds it: 11 BGR555 colours from ROM go to indices 5-15;
    index 2 is the shared white. Cards only use 2, 9-14 (ramp, 9 = lightest) and 15 (black)."""
    pal = [(255, 0, 255)] * 16
    pal[2] = (255, 255, 255)
    for i in range(11):
        c = rom[fo(a) + 2 * i] | rom[fo(a) + 2 * i + 1] << 8
        pal[5 + i] = tuple(((c >> s) & 31) * 255 // 31 for s in (0, 5, 10))
    return pal

def card_indices(rom, a):
    data, _ = decompress(rom, fo(a))            # 40 tiles x 32 bytes, SNES 4bpp, row-major 5x8
    img = [[0] * 40 for _ in range(64)]
    for t in range(40):
        for y in range(8):
            p0, p1 = data[t * 32 + 2 * y], data[t * 32 + 2 * y + 1]
            p2, p3 = data[t * 32 + 16 + 2 * y], data[t * 32 + 17 + 2 * y]
            for x in range(8):
                b = 7 - x
                img[(t // 5) * 8 + y][(t % 5) * 8 + x] = ((p0 >> b) & 1) | ((p1 >> b) & 1) << 1 | ((p2 >> b) & 1) << 2 | ((p3 >> b) & 1) << 3
    return img

if __name__ == "__main__":
    rom = open(sys.argv[1], "rb").read()
    if len(rom) % 0x8000 == 512: rom = rom[512:]           # strip copier header
    out = sys.argv[2]; os.makedirs(out, exist_ok=True)
    for name, (pa, ba, aa, ppal, bpal) in CARDS.items():
        for kind, addr, pal in (("portrait", pa, ppal), ("battle", ba, bpal), ("attack", aa, bpal)):
            idx = card_indices(rom, addr); p = palette(rom, pal)
            im = Image.new("RGB", (40, 64))
            for y in range(64):
                for x in range(40): im.putpixel((x, y), p[idx[y][x]])
            im.save(os.path.join(out, f"{name}_{kind}_40x64.png"))
            print(name, kind, f"${addr:06X}", "ok")

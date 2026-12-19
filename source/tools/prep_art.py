"""Prepare final card art: take the delivered 40x64 indexed PNGs, stamp the original Arcana card frame
(pixels shared by all 12 original cards), encode SNES 4bpp, HAL-compress, verify round trips.
Usage: python3 tools/prep_art.py <rom> art/src_chatgpt_refine02 art/final"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image
from hal_decomp import decompress
import extract_cards as ex

def to_4bpp(idx):
    out = bytearray(1280)
    for t in range(40):
        for y in range(8):
            row = idx[(t // 5) * 8 + y, (t % 5) * 8:(t % 5) * 8 + 8]
            for x in range(8):
                v = int(row[x]); bit = 7 - x
                out[t*32+2*y] |= (v & 1) << bit; out[t*32+2*y+1] |= ((v >> 1) & 1) << bit
                out[t*32+16+2*y] |= ((v >> 2) & 1) << bit; out[t*32+17+2*y] |= ((v >> 3) & 1) << bit
    return bytes(out)

def hal_compress(data):
    """Simple valid HAL stream: byte-fill runs (cmd 1) and literals (cmd 0), long headers when needed."""
    out = bytearray(); i = 0; lit = bytearray()
    def hdr(cmd, n):
        if n <= 32: out.append(cmd << 5 | (n - 1))
        else: out.extend([0xE0 | cmd << 2 | ((n - 1) >> 8), (n - 1) & 0xFF])
    def flush():
        nonlocal lit
        while lit:
            chunk = lit[:1024]; hdr(0, len(chunk)); out.extend(chunk); lit = lit[1024:]
    while i < len(data):
        r = 1
        while i + r < len(data) and data[i + r] == data[i] and r < 1024: r += 1
        if r >= 3: flush(); hdr(1, r); out.append(data[i]); i += r
        else: lit.append(data[i]); i += 1
    flush(); out.append(0xFF)
    return bytes(out)

if __name__ == "__main__":
    rom = open(sys.argv[1], "rb").read(); src, dst = sys.argv[2], sys.argv[3]; os.makedirs(dst, exist_ok=True)
    mask = np.load(os.path.join(os.path.dirname(src.rstrip("/")), "frame_mask.npy"))
    frame = np.array(ex.card_indices(rom, 0x0E95A3))          # any original: frame pixels are identical in all 12
    for s in ("raiko", "ferro", "astra", "shade"):
        for k in ("portrait", "battle", "attack"):
            idx = np.array(Image.open(f"{src}/{s}_{k}.png")).astype(int)
            assert idx.shape == (64, 40) and set(np.unique(idx)) <= {2, 9, 10, 11, 12, 13, 14, 15}
            changed = int((idx[mask] != frame[mask]).sum()); idx[mask] = frame[mask]
            raw = to_4bpp(idx); hal = hal_compress(raw)
            dec, used = decompress(hal, 0); assert dec == raw and used == len(hal)
            open(f"{dst}/{s}_{k}.hal", "wb").write(hal); open(f"{dst}/{s}_{k}.4bpp", "wb").write(raw)
            Image.fromarray(idx.astype(np.uint8)).save(f"{dst}/{s}_{k}_idx.png")
            print(f"{s}_{k}: frame pixels restored {changed}, hal {len(hal)} B, round trip OK")
        pal = open(f"{src}/palette_{s}.bin", "rb").read(); assert len(pal) == 22
        open(f"{dst}/palette_{s}.bin", "wb").write(pal)

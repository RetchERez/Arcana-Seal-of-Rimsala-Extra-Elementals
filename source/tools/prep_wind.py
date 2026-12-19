#!/usr/bin/env python3
"""Wind spell art: put ChatGPT's 64x16 wind strips into the lightning (bottom-right) quadrant of
SoR's three original spell sheets (sets 1-3, $0D:B8F8/BBA7/BFE0). Water, fire and rock stay
byte-identical. Writes art/wind_final/wind_sheet{1,2,3}.hal and verifies the round trip."""
import sys, os, numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from hal_decomp import decompress
from prep_art import hal_compress
from PIL import Image
ROM = sys.argv[1]
d = open(ROM, 'rb').read(); f = lambda b, o: b * 0x8000 + (o & 0x7FFF)
def dec(raw):
    a = np.zeros((32, 128), np.uint8)
    for t in range(64):
        b = raw[t*32:(t+1)*32]
        for y in range(8):
            for x in range(8):
                s = 7 - x
                a[(t//16)*8+y, (t%16)*8+x] = ((b[2*y]>>s)&1) | ((b[2*y+1]>>s)&1)<<1 | ((b[16+2*y]>>s)&1)<<2 | ((b[17+2*y]>>s)&1)<<3
    return a
def enc(a):
    out = bytearray(2048)
    for t in range(64):
        for y in range(8):
            for x in range(8):
                v = int(a[(t//16)*8+y, (t%16)*8+x]); s = 7 - x
                out[t*32+2*y] |= (v&1)<<s; out[t*32+2*y+1] |= ((v>>1)&1)<<s
                out[t*32+16+2*y] |= ((v>>2)&1)<<s; out[t*32+17+2*y] |= ((v>>3)&1)<<s
    return bytes(out)
here = os.path.join(os.path.dirname(__file__), '..', 'art')
for n, (ptr, strip) in enumerate([(0xB8F8, 'wind_tier1_shot'), (0xBBA7, 'wind_tier2_volley'), (0xBFE0, 'wind_tier3_barrage')], 1):
    raw, _ = decompress(d, f(0xD, ptr)); a = dec(raw)
    assert enc(a) == raw[:2048]
    w = np.array(Image.open(f'{here}/wind_src/{strip}.png'))
    assert w.shape == (16, 64) and set(np.unique(w)) <= {0, 4, 5, 6, 7}
    new = a.copy(); new[16:32, 64:128] = w
    assert (new[:16] == a[:16]).all() and (new[16:, :64] == a[16:, :64]).all()   # other quadrants untouched
    data = enc(new); hal = hal_compress(data)
    back, used = decompress(hal, 0); assert back[:2048] == data and used == len(hal)
    open(f'{here}/wind_final/wind_sheet{n}.hal', 'wb').write(hal)
    print(f'wind_sheet{n}.hal {len(hal)} bytes (round trip OK, water/fire/rock unchanged)')

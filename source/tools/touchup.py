"""Targeted pixel touch-ups on delivered cards (index space: 2 white, 9 lightest .. 14 darkest, 15 black)."""
import sys, os
import numpy as np
from PIL import Image
from collections import Counter
mask = np.load("art/frame_mask.npy")
inner = ~mask

def mode_filter(idx, passes=1, keep=()):
    a = idx.copy()
    for _ in range(passes):
        b = a.copy()
        for y in range(1, 63):
            for x in range(1, 39):
                if not inner[y, x] or a[y, x] in keep: continue
                c = Counter(a[y-1:y+2, x-1:x+2].ravel()).most_common(1)[0]
                if c[1] >= 4: b[y, x] = c[0]
        a = b
    return a

def requantize(idx, mapping):
    a = idx.copy()
    for src, dst in mapping.items(): a[(idx == src) & inner] = dst
    return a

def outline(idx, fg, color=15):
    """Black pixel wherever a background pixel touches the foreground (4-neighbour)."""
    a = idx.copy()
    for y in range(1, 63):
        for x in range(1, 39):
            if inner[y, x] and not fg[y, x] and (fg[y-1, x] or fg[y+1, x] or fg[y, x-1] or fg[y, x+1]):
                a[y, x] = color
    return a

def ellipse(cx, cy, rx, ry):
    yy, xx = np.mgrid[0:64, 0:40]
    return ((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2 <= 1.0

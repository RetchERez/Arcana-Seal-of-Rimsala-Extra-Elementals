#!/usr/bin/env python3
"""BPS patch writer (SourceRead / TargetRead / SourceCopy) and verifier.

Runs that already exist anywhere in the source ROM are encoded as SourceCopy, so data
that comes from the base (Seal of Rimsala) is read from the user's own ROM instead of
being stored in the patch.

Usage: mkbps.py source target out.bps
The patch is checked by applying it back to the source before it is kept.
"""
import sys, zlib

def enc(n):
    out = bytearray()
    while True:
        x = n & 0x7F
        n >>= 7
        if n == 0:
            out.append(0x80 | x)
            return out
        out.append(x)
        n -= 1

def dec(b, i):
    data, shift = 0, 1
    while True:
        x = b[i]; i += 1
        data += (x & 0x7F) * shift
        if x & 0x80:
            return data, i
        shift <<= 7
        data += shift

K = 8          # minimum SourceCopy length

def make(src, tgt):
    p = bytearray(b"BPS1") + enc(len(src)) + enc(len(tgt)) + enc(0)
    index = {}
    for k in range(0, len(src) - K):
        key = src[k:k + K]
        lst = index.setdefault(key, [])
        if len(lst) < 16: lst.append(k)
    srel = 0
    lit = bytearray(); lit_start = None
    def flush_lit():
        nonlocal p, lit
        if lit:
            p += enc(((len(lit) - 1) << 2) | 1); p += lit; lit = bytearray()
    i, n = 0, len(tgt)
    while i < n:
        if i < len(src) and src[i] == tgt[i] and (i + 1 >= n or i + 1 >= len(src) or src[i + 1] == tgt[i + 1]):
            flush_lit()
            j = i
            while j < n and j < len(src) and src[j] == tgt[j]:
                j += 1
            p += enc(((j - i - 1) << 2) | 0)      # SourceRead
            i = j
            continue
        best, bpos = 0, None
        for cand in index.get(tgt[i:i + K], ()):
            m = 0
            while i + m < n and cand + m < len(src) and src[cand + m] == tgt[i + m] and m < 65536:
                m += 1
            if m > best: best, bpos = m, cand
        if best >= K:
            flush_lit()
            p += enc(((best - 1) << 2) | 2)       # SourceCopy
            off = bpos - srel
            p += enc((abs(off) << 1) | (1 if off < 0 else 0))
            srel = bpos + best
            i += best
        else:
            lit.append(tgt[i]); i += 1
    flush_lit()
    for v in (zlib.crc32(src), zlib.crc32(tgt)):
        p += v.to_bytes(4, 'little')
    p += zlib.crc32(p).to_bytes(4, 'little')
    return bytes(p)

def make_old(src, tgt):
    p = bytearray(b"BPS1") + enc(len(src)) + enc(len(tgt)) + enc(0)
    i, n = 0, len(tgt)
    while i < n:
        if i < len(src) and src[i] == tgt[i]:
            j = i
            while j < n and j < len(src) and src[j] == tgt[j]:
                j += 1
            p += enc(((j - i - 1) << 2) | 0)      # SourceRead
        else:
            j = i
            while j < n and not (j < len(src) and src[j] == tgt[j] and
                                 j + 4 < n and j + 4 < len(src) and src[j:j + 4] == tgt[j:j + 4]):
                j += 1
            p += enc(((j - i - 1) << 2) | 1)      # TargetRead
            p += tgt[i:j]
        i = j
    for v in (zlib.crc32(src), zlib.crc32(tgt)):
        p += v.to_bytes(4, 'little')
    p += zlib.crc32(p).to_bytes(4, 'little')
    return bytes(p)

def apply(src, p):
    assert p[:4] == b"BPS1"
    i = 4
    ss, i = dec(p, i); ts, i = dec(p, i); ms, i = dec(p, i); i += ms
    assert int.from_bytes(p[-12:-8], 'little') == zlib.crc32(src), "wrong source ROM"
    out = bytearray(); srel = trel = 0
    end = len(p) - 12
    while i < end:
        d, i = dec(p, i)
        cmd, ln = d & 3, (d >> 2) + 1
        if cmd == 0:
            out += src[len(out):len(out) + ln]
        elif cmd == 1:
            out += p[i:i + ln]; i += ln
        else:
            o, i = dec(p, i); o = -(o >> 1) if o & 1 else (o >> 1)
            if cmd == 2:
                srel += o; out += src[srel:srel + ln]; srel += ln
            else:
                trel += o
                for _ in range(ln): out.append(out[trel]); trel += 1
    assert len(out) == ts
    assert zlib.crc32(out) == int.from_bytes(p[-8:-4], 'little')
    return bytes(out)

if __name__ == "__main__":
    src = open(sys.argv[1], 'rb').read()
    tgt = open(sys.argv[2], 'rb').read()
    p = make(src, tgt)
    assert apply(src, p) == tgt, "BPS round-trip failed"
    open(sys.argv[3], 'wb').write(p)
    print(f"{sys.argv[3]}  {len(p)} bytes (verified round-trip)")

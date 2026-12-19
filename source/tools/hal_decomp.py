"""HAL Laboratory decompressor as implemented in Arcana's $00:8766 (same scheme as exhal)."""
def decompress(rom, off):
    out = bytearray(); i = off
    while True:
        b = rom[i]
        if b == 0xFF: return bytes(out), i + 1 - off
        if b & 0xE0 == 0xE0:                      # long header: 3-bit cmd, 10-bit length
            cmd = (b << 3) & 0xE0; ln = ((b & 3) << 8 | rom[i + 1]) + 1; i += 2
        else:
            cmd = b & 0xE0; ln = (b & 0x1F) + 1; i += 1
        if cmd == 0x00: out += rom[i:i + ln]; i += ln                       # literal
        elif cmd == 0x20: out += bytes([rom[i]]) * ln; i += 1                 # byte fill
        elif cmd == 0x40: out += bytes(rom[i:i + 2]) * ln; i += 2             # word fill
        elif cmd == 0x60: out += bytes((rom[i] + k) & 0xFF for k in range(ln)); i += 1  # increasing
        else:
            src = rom[i] << 8 | rom[i + 1]; i += 2                            # big-endian offset into output
            if cmd == 0x80:   out += bytes(out[src + k] for k in range(ln))   # (byte-by-byte, overlap ok)
            elif cmd == 0xA0: out += bytes(int(f"{out[src + k]:08b}"[::-1], 2) for k in range(ln))  # bit-reversed
            elif cmd == 0xC0: out += bytes(out[src - k] for k in range(ln))   # backwards
            else: raise ValueError(f"bad cmd {cmd:#x} at {i:#x}")

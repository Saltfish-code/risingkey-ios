"""Reconstruct libnkcore.so nGet(i) decryption from ARM64 disassembly."""
import struct, sys
sys.path.insert(0, r'C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re')
from elf_info import elf_info

p = r'C:\Users\Admin\AppData\Local\Temp\opencode\risingkey-re\apk\lib\arm64-v8a\libnkcore.so'
e = elf_info(p); b = e['b']; secs = {s['sname']: s for s in e['secs']}
ro = secs['.rodata']; dr = secs['.data.rel.ro']

def rd(addr, n):
    s = [x for x in secs.values() if x['addr'] <= addr < x['addr'] + x['size']][0]
    return b[s['off'] + addr - s['addr'] : s['off'] + addr - s['addr'] + n]

def splitmix64(z):
    M = (1 << 64) - 1
    z = ((z ^ (z >> 30)) * 0xBF58476D1CE4E5B9) & M
    z = ((z ^ (z >> 27)) * 0x94D049BB133111EB) & M
    return z ^ (z >> 31)

M = (1 << 64) - 1
for w20 in [0, 0x69]:
    print('=== w20=%02x ===' % w20)
    for i in range(9):
        entry = rd(0xadb8 + i*24, 24)
        ptr, ln, c = struct.unpack('<QQQ', entry)
        # ptr from relocation addend
        ptr = [0x9a3,0x9c2,0x9e2,0xa02,0xa1e,0xa2e,0xa46,0xa50,0xa69][i]
        x14_0 = 0xbf58476d1ce4e5b9
        x15 = 0x94d049bb133111eb
        inc = 0x9e3779b97f4a7c15
        x13 = (((0x517cc1b727220a95 * w20) & M) ^ (0x9dfddeb267995b8f ^ c)) & M
        x10 = 0
        ct = rd(ptr, ln)
        out = bytearray()
        for pos in range(ln):
            if pos % 8 == 0:
                x13 = (x13 + inc) & M
                z = x13
                z = ((z ^ (z >> 30)) * x14_0) & M
                z = ((z ^ (z >> 27)) * x15) & M
                x10 = z ^ (z >> 31)
            ks = (x10 >> ((pos & 7)*8)) & 0xff
            w1 = (ct[pos] ^ w20) & 0xff
            out.append(ks ^ w1)
        print(i, 'len=%d' % ln, repr(bytes(out)))

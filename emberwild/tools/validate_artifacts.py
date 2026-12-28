from pathlib import Path
import struct

ROOT = Path(__file__).resolve().parents[1]
browser = (ROOT / "dist/browser/emberwild.html").read_text(encoding="utf-8")
assert "__DATA__" not in browser and "__GAME__" not in browser
assert "data:image/png;base64," in browser

disk = ROOT / "dist/c64/emberwild.d64"
assert disk.stat().st_size == 174848
boot = (ROOT / "build/c64/boot.prg").read_bytes()
assert boot[-6:] == bytes([0xA2, 0xFF, 0x9A, 0x4C, 0x00, 0x20])

nex = (ROOT / "dist/next/emberwild.nex").read_bytes()
assert len(nex) == 33280
assert nex[:8] == b"NextV1.2"
assert nex[9] == 2
assert struct.unpack_from("<H", nex, 12)[0] == 0xFF00
assert struct.unpack_from("<H", nex, 14)[0] == 0xC000
bank1 = nex[512 + 16384:]
rle = (ROOT / "assets/generated/next_game.rle").read_bytes()
assert len(rle) <= 16384
assert bank1[:len(rle)] == rle
assert not any(bank1[len(rle):])
output = bytearray()
for offset in range(0, len(rle), 2):
    count, value = rle[offset:offset + 2]
    output.extend([value] * count)
assert len(output) == 256 * 192
print("HTML, D64 and NEX artifacts OK")

from pathlib import Path
import struct

root = Path(__file__).resolve().parents[1]
code = (root / "build" / "next" / "emberwild.bin").read_bytes()
rle = (root / "assets" / "generated" / "next_game.rle").read_bytes()
assert len(code) <= 16384
assert len(rle) <= 16384
bank0 = code.ljust(16384, b"\x00")
bank1 = rle.ljust(16384, b"\x00")
(root / "build" / "next" / "data_bank1.bin").write_bytes(bank1)
header = bytearray(512)
header[0:4] = b"Next"
header[4:8] = b"V1.2"
header[8] = 0
header[9] = 2
header[10] = 128
header[11] = 0
header[12:14] = struct.pack("<H", 0xFF00)
header[14:16] = struct.pack("<H", 0xC000)
header[16:18] = struct.pack("<H", 0)
banks = bytearray(112)
banks[0] = 1
banks[1] = 1
header[18:130] = banks
header[130] = 0
header[131] = 0
header[132] = 0
header[133] = 0
header[134] = 0
header[135:138] = bytes([3, 0, 0])
header[138] = 0
header[139] = 0
header[140:142] = struct.pack("<H", 0)
output = root / "dist" / "next" / "emberwild.nex"
output.parent.mkdir(parents=True, exist_ok=True)
output.write_bytes(header + bank0 + bank1)
print(output, output.stat().st_size)
assert output.stat().st_size == 33280

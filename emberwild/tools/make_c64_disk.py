from pathlib import Path
import struct
import subprocess

root = Path(__file__).resolve().parents[1]
build = root / "build" / "c64"
dist = root / "dist" / "c64"
dist.mkdir(parents=True, exist_ok=True)
raw = (build / "emberwild.bin").read_bytes()
prg = struct.pack("<H", 0x2000) + raw
(build / "emberwild.prg").write_bytes(prg)
content = bytes([0x93]) + b'"EMBERWILD",8,1:' + bytes([0x9E]) + b" 3072"
next_line = 0x0801 + 5 + len(content)
boot_line = struct.pack("<HH", next_line, 10) + content + b"\x00"
boot = struct.pack("<H", 0x0801) + boot_line + b"\x00\x00"
boot += b"\x00" * (0x0C00 - 0x0801 - (len(boot) - 2))
boot += bytes([0xA2, 0xFF, 0x9A, 0x4C, 0x00, 0x20])
(build / "boot.prg").write_bytes(boot)
disk = dist / "emberwild.d64"
subprocess.run(["c1541", "-format", "emberwild,01", "d64", str(disk)], check=True)
subprocess.run(["c1541", "-attach", str(disk), "-write", str(build / "boot.prg"), "boot"], check=True)
subprocess.run(["c1541", "-attach", str(disk), "-write", str(build / "emberwild.prg"), "emberwild"], check=True)
result = subprocess.run(["c1541", "-attach", str(disk), "-dir"], check=True, capture_output=True, text=True)
print(result.stdout)
print(disk, disk.stat().st_size)
assert disk.stat().st_size == 174848

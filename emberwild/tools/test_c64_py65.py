from pathlib import Path
import re
import struct
import sys

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools" / "python"))
from py65.devices.mpu6502 import MPU
from py65.memory import ObservableMemory

raw = (ROOT / "build/c64/emberwild.bin").read_bytes()
mem = ObservableMemory()
mem.write(0x2000, raw)
labels = {}
for line in (ROOT / "build/c64/emberwild.labels").read_text().splitlines():
    parts = line.split()
    if len(parts) >= 3 and parts[0] == "al":
        labels[parts[2].lstrip(".")] = int(parts[1], 16)

mpu = MPU(mem)
mpu.pc = 0x2000
mpu.sp = 0xFF
raster = [1]
pressed = set()

def raster_read(_):
    raster[0] ^= 1
    return raster[0]

def key_read(_):
    row = mem._subject[0xDC00]
    value = 0xFF
    for pressed_row, mask in pressed:
        if pressed_row == row:
            value &= ~mask
    return value

mem.subscribe_to_read([0xD012], raster_read)
mem.subscribe_to_read([0xDC01], key_read)

def word(name):
    address = labels[name]
    return mem[address] | (mem[address + 1] << 8)

def state():
    return mem[labels["_state"]]

def run(count):
    for _ in range(count):
        mpu.step()

def until(predicate, limit):
    for _ in range(limit):
        if predicate():
            return True
        mpu.step()
    return False

wait_pattern = re.compile(b"\xAD\x12\xD0\xD0.\xAD\x12\xD0\xF0.\x60", re.DOTALL)
match = wait_pattern.search(raw)
assert match, "wait_vbl signature not found"
wait_vbl = 0x2000 + match.start()
main = labels["_main"]
jsr_wait = b"\x20" + struct.pack("<H", wait_vbl)
loop_offset = raw.find(jsr_wait, main - 0x2000)
assert loop_offset >= 0, "main loop not found"
main_loop = 0x2000 + loop_offset

def sync_main():
    assert until(lambda: mpu.pc == main_loop, 300000), "main loop synchronization failed"

def set_player(x, y):
    mem[labels["_player_x"]] = (x << 4) & 0xFF
    mem[labels["_player_x"] + 1] = (x << 4) >> 8
    mem[labels["_player_y"]] = (y << 4) & 0xFF
    mem[labels["_player_y"] + 1] = (y << 4) >> 8

run(300000)
assert state() == 0
assert mem[0xE000:0xE000 + 8000] == list((ROOT / "assets/generated/c64_title_bitmap.bin").read_bytes())
pressed.add((0xFE, 0x02))
assert until(lambda: state() == 1, 1000000), "Enter did not start the game"
pressed.clear()
run(150000)
assert word("_player_x") == 128 and word("_player_y") == 128
assert mem[labels["_hearts"]] == 3
start_x = word("_player_x")
pressed.add((0xFB, 0x04))
assert until(lambda: word("_player_x") > start_x, 300000), "right movement failed"
pressed.clear()
assert until(lambda: mpu.pc == main_loop, 300000), "main loop synchronization failed"
mem[labels["_player_x"]] = (108 << 4) & 0xFF
mem[labels["_player_x"] + 1] = (108 << 4) >> 8
mem[labels["_player_y"]] = (12 << 4) & 0xFF
mem[labels["_player_y"] + 1] = (12 << 4) >> 8
assert until(lambda: mem[labels["_beacon_lit"]] == 1, 300000), "beacon collision failed"
assert until(lambda: mpu.pc == main_loop, 300000), "main loop synchronization failed"
for index in range(3):
    mem[labels["_beacon_lit"] + index] = 1
mem[labels["_player_x"]] = (8 << 4) & 0xFF
mem[labels["_player_x"] + 1] = (8 << 4) >> 8
mem[labels["_player_y"]] = (8 << 4) & 0xFF
mem[labels["_player_y"] + 1] = (8 << 4) >> 8
mem[labels["_time_frames"]] = 6000
mem[labels["_time_frames"] + 1] = 0
assert until(lambda: state() == 2, 300000), "victory transition failed"

sync_main()
pressed.add((0xFB, 0x02))
assert until(lambda: state() == 1, 1000000), "restart from victory failed"
pressed.clear()
run(150000)
assert mem[labels["_hearts"]] == 3 and 0 < word("_time_frames") <= 6000

pressed.add((0xFE, 0x02))
run(100000)
pressed.clear()
run(100000)
paused_time = word("_time_frames")
run(200000)
assert word("_time_frames") == paused_time, "pause did not stop the timer"
pressed.add((0xFE, 0x02))
run(100000)
pressed.clear()
assert until(lambda: word("_time_frames") < paused_time, 300000), "unpause did not resume the timer"

sync_main()
ember = labels["_objects"] + 3 * 16
set_player(mem[ember], mem[ember + 1])
assert until(lambda: mem[labels["_ember_collected"]] == 1, 300000), "ember collection failed"

sync_main()
mem[labels["_time_frames"]] = 1
mem[labels["_time_frames"] + 1] = 0
assert until(lambda: state() == 3, 300000), "timeout did not cause defeat"

sync_main()
pressed.add((0xFB, 0x02))
assert until(lambda: state() == 1, 1000000), "restart from timeout failed"
pressed.clear()
run(150000)
sync_main()
mem[labels["_hearts"]] = 1
wisp = labels["_objects"] + 6 * 16
set_player(mem[wisp], mem[wisp + 1])
assert until(lambda: state() == 3, 300000), "wisp collision did not cause game over"
print("C64 py65 title, input, movement, objects, pause and end states OK")

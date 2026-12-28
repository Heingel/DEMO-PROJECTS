from pathlib import Path
import os
import re
import shutil
import subprocess

ROOT = Path(__file__).resolve().parents[1]
labels = {}
for line in (ROOT / "build/next/labels.txt").read_text().splitlines():
    match = re.match(r"([A-Za-z_][A-Za-z0-9_]*):\s+equ\s+\$([0-9A-Fa-f]+)", line)
    if match:
        labels[match.group(1)] = int(match.group(2), 16)
required = {"state", "beacon_lit", "player_x", "player_y", "player_px", "player_py", "time_seconds", "second_counter", "invulnerable"}
assert required <= labels.keys(), "Next labels are missing; run make next first"

def address(name, offset=0):
    return f"0x{labels[name] + offset:04X}"

script = ROOT / "build/next/test_win.jds"
script.write_text(f"""on frame 500 do
  set mem[{address('beacon_lit')}] = 1
  set mem[{address('beacon_lit', 1)}] = 1
  set mem[{address('beacon_lit', 2)}] = 1
  set mem16[{address('player_x')}] = 0x0080
  set mem16[{address('player_y')}] = 0x0080
end
on frame 750 do
  log \"state=${{mem[{address('state')}]:x2}}\"
  exit 0
end
""")
jn = os.environ.get("JNEXT_BIN") or shutil.which("jnext") or ROOT / "tools/src/jnext/build/gui-release-non-pgo/jnext"
command = [
    str(jn), "--headless", "--no-sdcard", "--load", str(ROOT / "dist/next/emberwild.nex"),
    "--delayed-keypress-frames", "250", "ENTER", "--script", str(script), "--silent",
]
result = subprocess.run(command, cwd=ROOT, capture_output=True, text=True, timeout=120)
output = result.stdout + result.stderr
if result.returncode or "state=02" not in output:
    print(output)
    raise SystemExit("Next victory test failed")
timer_script = ROOT / "build/next/test_timer.jds"
timer_script.write_text(f"""on frame 300 do
  set mem[{address('invulnerable')}] = 255
end
on frame 400 do
  set mem[{address('time_seconds')}] = 1
  set mem[{address('second_counter')}] = 49
end
on frame 405 do
  log \"state=${{mem[{address('state')}]:x2}}\"
  exit 0
end
""")
timer_command = command.copy()
timer_command[timer_command.index("--script") + 1] = str(timer_script)
result = subprocess.run(timer_command, cwd=ROOT, capture_output=True, text=True, timeout=120)
output = result.stdout + result.stderr
if result.returncode or "state=03" not in output:
    print(output)
    raise SystemExit("Next timer test failed")
move_script = ROOT / "build/next/test_move.jds"
move_script.write_text(f"""on frame 260 do
  set mem[{address('invulnerable')}] = 255
end
on frame 300 do press "right" for 100 end
on frame 500 do
  log \"MOVE px=${{mem[{address('player_px')}]:d}},${{mem[{address('player_py')}]:d}}\"
  exit 0
end
""")
move_command = command.copy()
move_command[move_command.index("--script") + 1] = str(move_script)
result = subprocess.run(move_command, cwd=ROOT, capture_output=True, text=True, timeout=120)
output = result.stdout + result.stderr
match = re.search(r"MOVE px=(\d+),(\d+)", output)
if result.returncode or not match or int(match.group(1)) <= 8:
    print(output)
    raise SystemExit("Next movement test failed")
print("Next JNEXT victory, timer and movement OK")

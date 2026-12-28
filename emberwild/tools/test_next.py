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
required = {"state", "beacon_lit", "player_x", "player_y"}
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
print("Next JNEXT victory OK")

#!/usr/bin/env python3
"""Headless verification of NEON STRIKE with JNEXT.

Checks, using only the emitted .nex and emulator output:
  1. the title screen renders (Layer 2 + tilemap + Copper composite),
  2. the Copper animates the eight scanline colours between frames,
  3. ENTER starts a game and hardware sprites are drawn,
  4. the three AY chips produce non-silent audio.

Requires JNEXT on PATH (or the JNEXT environment variable) plus Pillow/numpy.
"""
import array
import os
import subprocess
import sys
import tempfile
import wave

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
NEX = os.path.join(ROOT, "build", "neon_strike.nex")
JNEXT = os.environ.get("JNEXT", "jnext")
BAND_ROWS = [4 + i * 5 for i in range(8)]

failures = []


def run(extra, timeout=180):
    cmd = [JNEXT, "--headless", "--no-sdcard", "--load", NEX] + extra
    proc = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)
    if proc.returncode != 0:
        raise RuntimeError("jnext failed: " + proc.stdout[-2000:] + proc.stderr[-2000:])


def screenshot(path, frames, extra=()):
    run(["--delayed-screenshot", path,
         "--delayed-screenshot-frames", str(frames),
         "--delayed-automatic-exit-frames", str(frames + 10)] + list(extra))
    return np.array(Image.open(path).convert("RGB"))


def nonblack(a):
    return float((a.sum(axis=2) > 0).mean())


def check(name, ok, detail=""):
    print(("PASS" if ok else "FAIL"), name, detail)
    if not ok:
        failures.append(name)


def main():
    if not os.path.exists(NEX):
        print("build/neon_strike.nex is missing; run make first")
        return 1
    tmp = tempfile.mkdtemp(prefix="neon-strike-verify-")

    title_a = screenshot(os.path.join(tmp, "title_a.png"), 60)
    check("title screen renders", nonblack(title_a) > 0.5,
          "nonblack=%.3f" % nonblack(title_a))

    title_b = screenshot(os.path.join(tmp, "title_b.png"), 64)
    changed = 0
    for y in BAND_ROWS:
        if not np.array_equal(title_a[y * 2, 320], title_b[y * 2, 320]):
            changed += 1
    check("copper animates scanlines", changed >= 3, "%d/8 bands changed" % changed)

    keys = ["--delayed-keypress-frames", "30", "ENTER"]
    for f in (60, 70, 80):
        keys += ["--delayed-keypress-frames", str(f), "SPACE"]
    play = screenshot(os.path.join(tmp, "play.png"), 120, keys)
    check("gameplay composite renders", nonblack(play) > 0.5,
          "nonblack=%.3f" % nonblack(play))
    sprites = screenshot(os.path.join(tmp, "sprites.png"), 120,
                         keys + ["--delayed-screenshot-layers", "sprites"])
    check("hardware sprites drawn", int((sprites.sum(axis=2) > 0).sum()) > 1000,
          "%d sprite pixels" % int((sprites.sum(axis=2) > 0).sum()))

    wav_path = os.path.join(tmp, "audio.wav")
    run(keys + ["--wav-record", wav_path, "--delayed-automatic-exit-frames", "150"])
    with wave.open(wav_path, "rb") as w:
        samples = array.array("h", w.readframes(w.getnframes()))
    peak = max(abs(x) for x in samples) if samples else 0
    check("three-chip audio is non-silent", peak > 100, "peak=%d" % peak)

    if failures:
        print("FAILED:", ", ".join(failures))
        return 1
    print("All checks passed.")
    return 0


if __name__ == "__main__":
    sys.exit(main())

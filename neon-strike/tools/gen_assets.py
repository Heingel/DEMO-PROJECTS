#!/usr/bin/env python3
"""Generate all binary assets for NEON STRIKE (ZX Spectrum Next .nex game).

Outputs (into ../assets and ../src):
  palette_l2.bin / palette_spr.bin / palette_tm.bin  9-bit palette data
  patterns.bin                                      4-bit 16x16 sprite patterns
  tilemap.bin / tiles.bin                           scrolling starfield
  huecycle.bin / sine.bin                           runtime tables
  music_*.bin / sfx_*.bin                           AY player data (see gen_music.py)
  l2_s*_*.bin                                       Layer 2 pixels, 8 KiB chunks
  preview_*.png                                     reference images (not shipped)
  ../src/l2_banks.asm                               sjasmplus banking include
"""
import os
import math
import random
import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
ASSETS = os.path.join(ROOT, "assets")
SRC = os.path.join(ROOT, "src")
os.makedirs(ASSETS, exist_ok=True)
os.makedirs(SRC, exist_ok=True)

W, H = 320, 256
HORIZON = 150
GROUND = 176
TRANSPARENT_8BIT = 0xE3  # NR $14 default: Layer 2 pixels with this colour go transparent

# ---------------------------------------------------------------------------
# palette
# ---------------------------------------------------------------------------


def q9(rgb):
    """RGB888 -> (byte1 RRRGGGBB, byte2 blue lsb) 9-bit Next colour."""
    r, g, b = [max(0, min(255, c)) for c in rgb]
    r3, g3, b3 = r >> 5, g >> 5, b >> 5
    b1 = (r3 << 5) | (g3 << 2) | (b3 >> 1)
    b2 = b3 & 1
    if b1 == TRANSPARENT_8BIT:
        b1 ^= 1  # never let a palette entry become the transparent colour
    return bytes([b1, b2])


def q8(rgb):
    return q9(rgb)[0]


def lerp(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(3))


def gradient(stops, t):
    for i in range(len(stops) - 1):
        t0, c0 = stops[i]
        t1, c1 = stops[i + 1]
        if t0 <= t <= t1:
            u = 0 if t1 == t0 else (t - t0) / (t1 - t0)
            return lerp(c0, c1, u)
    return stops[-1][1]


SKY_STOPS = [
    (0.00, (12, 0, 48)),
    (0.40, (48, 0, 104)),
    (0.70, (130, 16, 140)),
    (0.88, (224, 52, 150)),
    (1.00, (255, 140, 130)),
]
SUN_STOPS = [
    (0.00, (255, 244, 160)),
    (0.45, (255, 200, 80)),
    (0.75, (255, 110, 120)),
    (1.00, (236, 40, 160)),
]

# palette index map
IDX_SKY = 0        # 0..63   sky gradient
IDX_SUN = 64       # 64..95  sun gradient
IDX_MOUNT_FAR = 96  # 96..103
IDX_MOUNT_NEAR = 104  # 104..111
IDX_GROUND = 112   # 112..127 ground + grid
IDX_TEXT = 128     # 128..159 text / logo colours
IDX_BAND = 200     # 200..207 copper animated scanlines

# named text colours
C_LOGO = 128
C_LOGO_GLOW1 = 129
C_LOGO_GLOW2 = 130
C_SUB = 131
C_PRESS = 132
C_OVER = 133
C_OVER_GLOW = 134
C_SMALL = 135


def build_l2_palette():
    pal = [(0, 0, 0)] * 256
    for i in range(64):
        pal[IDX_SKY + i] = gradient(SKY_STOPS, i / 63)
    for i in range(32):
        pal[IDX_SUN + i] = gradient(SUN_STOPS, i / 31)
    for i in range(8):
        pal[IDX_MOUNT_FAR + i] = lerp((70, 20, 100), (110, 40, 130), i / 7)
        pal[IDX_MOUNT_NEAR + i] = lerp((24, 6, 48), (48, 12, 70), i / 7)
    pal[IDX_GROUND + 0] = (10, 0, 24)          # ground base
    pal[IDX_GROUND + 1] = (40, 240, 255)       # cyan grid
    pal[IDX_GROUND + 2] = (255, 60, 200)       # magenta grid
    pal[IDX_GROUND + 3] = (255, 220, 240)      # horizon line
    pal[IDX_GROUND + 4] = (90, 20, 120)        # ground haze
    for i in range(5, 16):
        pal[IDX_GROUND + i] = (10, 0, 24)
    pal[C_LOGO] = (255, 244, 140)
    pal[C_LOGO_GLOW1] = (255, 50, 200)
    pal[C_LOGO_GLOW2] = (60, 240, 255)
    pal[C_SUB] = (220, 230, 255)
    pal[C_PRESS] = (140, 255, 170)
    pal[C_OVER] = (255, 70, 90)
    pal[C_OVER_GLOW] = (255, 160, 60)
    pal[C_SMALL] = (180, 190, 220)
    for i in range(8):
        pal[IDX_BAND + i] = (255, 255, 255)
    for i in range(256):
        if pal[i] == (0, 0, 0) and not (IDX_SKY <= i < IDX_SKY + 64):
            pal[i] = (0, 0, 0)
    return pal


L2_PAL = build_l2_palette()

# sprite palette: 16 offsets of 16 colours
SPR_PAL = [(0, 0, 0)] * 256


def spr(off, idx, rgb):
    SPR_PAL[off * 16 + idx] = rgb


# offset 0: player ship
spr(0, 1, (12, 12, 48))
spr(0, 2, (255, 60, 200))
spr(0, 4, (90, 240, 255))
# offset 1: enemy A (red fighter)
spr(1, 1, (70, 0, 0))
spr(1, 4, (255, 90, 50))
# offset 2: enemy B (green crab)
spr(2, 1, (0, 60, 24))
spr(2, 4, (90, 255, 130))
# offset 3: enemy C (yellow drone)
spr(3, 1, (0, 0, 70))
spr(3, 2, (255, 140, 40))
spr(3, 4, (255, 220, 70))
# offset 4: player bullet
spr(4, 1, (255, 250, 190))
spr(4, 4, (255, 255, 255))
# offset 5: enemy bullet
spr(5, 1, (255, 140, 230))
spr(5, 4, (255, 40, 160))
# offset 6: explosions
spr(6, 1, (90, 0, 0))
spr(6, 6, (255, 240, 130))
spr(6, 7, (255, 140, 40))
spr(6, 8, (255, 255, 255))
# offset 7: score digits
spr(7, 1, (40, 120, 200))
spr(7, 3, (235, 250, 255))

# tilemap palette (4-bit pixel index, palette offset 0)
TM_PAL = [
    (0, 0, 0), (255, 255, 255), (170, 205, 255), (80, 240, 255),
    (255, 80, 220), (255, 240, 140), (255, 160, 80), (120, 255, 160),
    (255, 150, 200), (180, 120, 255), (200, 220, 255), (255, 200, 120),
    (140, 255, 230), (255, 120, 120), (220, 220, 220), (0, 0, 0),
]


def write_palettes():
    with open(os.path.join(ASSETS, "palette_l2.bin"), "wb") as f:
        for rgb in L2_PAL:
            f.write(q9(rgb))
    with open(os.path.join(ASSETS, "palette_spr.bin"), "wb") as f:
        for rgb in SPR_PAL:
            f.write(q9(rgb))
    with open(os.path.join(ASSETS, "palette_tm.bin"), "wb") as f:
        for rgb in TM_PAL:
            f.write(q9(rgb))
    # ULA palette: every entry is the global transparent colour, so the ULA
    # layer composites as fully transparent instead of opaque fallback black
    with open(os.path.join(ASSETS, "palette_ula.bin"), "wb") as f:
        for _ in range(32):
            f.write(bytes([TRANSPARENT_8BIT, 0]))


# ---------------------------------------------------------------------------
# scenes
# ---------------------------------------------------------------------------

BAND_ROWS = [4 + i * 5 for i in range(8)]  # copper-animated scanlines, above the sun


def font(size):
    return ImageFont.load_default(size)


def text_index(draw_pos, img, txt, size, idx, anchor="mm", glow=None, glow_idx=None):
    """Draw text into a palette-index image; returns nothing."""
    f = font(size)
    if glow and glow_idx is not None:
        for dx, dy in glow:
            layer = Image.new("L", (W, H), 0)
            d = ImageDraw.Draw(layer)
            d.text((draw_pos[0] + dx, draw_pos[1] + dy), txt, font=f, fill=255, anchor=anchor)
            arr = np.array(layer) > 96
            a = np.array(img)
            a[arr] = glow_idx
            img.paste(Image.fromarray(a))
    layer = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(layer)
    d.text(draw_pos, txt, font=f, fill=255, anchor=anchor)
    arr = np.array(layer) > 96
    a = np.array(img)
    a[arr] = idx
    img.paste(Image.fromarray(a))


def base_scene(with_sun=True):
    """Return HxW uint8 palette-index image of the synthwave scene."""
    img = Image.new("L", (W, H), 0)
    a = np.zeros((H, W), dtype=np.uint8)
    # sky gradient
    for y in range(HORIZON):
        a[y, :] = int((y / (HORIZON - 1)) * 63)
    # ground base + haze
    for y in range(GROUND, H):
        t = (y - GROUND) / (H - GROUND)
        a[y, :] = IDX_GROUND + (4 if t < 0.25 else 0)
    # sun
    if with_sun:
        cx, cy, r = 160, 92, 46
        for y in range(cy - r, cy + r + 1):
            for x in range(cx - r, cx + r + 1):
                if (x - cx) ** 2 + (y - cy) ** 2 > r * r:
                    continue
                if y > cy + 4:
                    d = y - (cy + 4)
                    period = 4 + d // 7
                    if d % period < max(1, period // 2):
                        continue  # stripe cut-out, sky shows through
                t = (y - (cy - r)) / (2 * r)
                a[y, x] = IDX_SUN + min(31, int(t * 32))
    # far mountains
    for x in range(W):
        top = HORIZON - int(16 + 11 * math.sin(x * 0.047) + 7 * math.sin(x * 0.121 + 1.3))
        top = max(96, min(HORIZON - 2, top))
        for y in range(top, GROUND):
            shade = min(7, (HORIZON - y) // 6)
            a[y, x] = IDX_MOUNT_FAR + shade
    # near mountains
    for x in range(W):
        top = GROUND - int(9 + 7 * math.sin(x * 0.031 + 2.1) + 4 * math.sin(x * 0.107 + 0.4))
        top = max(GROUND - 20, min(GROUND - 2, top))
        for y in range(top, GROUND):
            a[y, x] = IDX_MOUNT_NEAR + min(7, (GROUND - y) // 3)
    # horizon glow line
    a[GROUND - 1, :] = IDX_GROUND + 3
    # perspective grid: horizontal lines
    for k in range(1, 9):
        y = GROUND + int(78 * (k / 8) ** 1.75)
        if y >= H:
            continue
        idx = IDX_GROUND + (1 if k % 2 else 2)
        a[y, :] = idx
        if y + 1 < H:
            a[y + 1, :] = idx
    # perspective grid: vertical lines converging at (160, GROUND)
    for k in range(-8, 9):
        if k == 0:
            continue
        xb = 160 + k * 40
        for y in range(GROUND + 1, H):
            x = int(round(160 + (xb - 160) * (y - GROUND) / (H - 1 - GROUND)))
            if 0 <= x < W:
                a[y, x] = IDX_GROUND + 1 if k % 2 else IDX_GROUND + 2
    # copper scanline rows
    for i, y in enumerate(BAND_ROWS):
        a[y, :] = IDX_BAND + i
    img.paste(Image.fromarray(a))
    return img


def make_scenes():
    scenes = []
    # title
    img = base_scene(with_sun=False)
    text_index((160, 52), img, "NEON STRIKE", 46, C_LOGO,
               glow=[(-3, 0), (3, 0), (0, -3), (0, 3), (-2, -2), (2, 2)], glow_idx=C_LOGO_GLOW1)
    text_index((160, 52), img, "NEON STRIKE", 46, C_LOGO)
    text_index((160, 96), img, "ZX SPECTRUM NEXT", 20, C_LOGO_GLOW2)
    text_index((160, 118), img, "3 AY CHIPS  -  LAYER 2  -  COPPER", 12, C_SUB)
    text_index((160, 206), img, "PRESS ENTER TO START", 20, C_PRESS)
    text_index((160, 232), img, "A/D MOVE   SPACE FIRE", 14, C_SMALL)
    scenes.append(img)
    # game
    scenes.append(base_scene(with_sun=True))
    # game over
    img = base_scene(with_sun=True)
    text_index((160, 74), img, "GAME OVER", 44, C_OVER,
               glow=[(-3, 0), (3, 0), (0, -3), (0, 3)], glow_idx=C_OVER_GLOW)
    text_index((160, 74), img, "GAME OVER", 44, C_OVER)
    text_index((160, 196), img, "PRESS ENTER TO RETRY", 18, C_PRESS)
    scenes.append(img)
    return scenes


def write_layer2(scenes):
    """Layer 2 320x256 is column major: pixel(x,y) at offset x*256+y."""
    bank_lines = []
    bank_list = []
    for s, img in enumerate(scenes):
        a = np.array(img)
        base_bank = 9 + 5 * s
        for j in range(5):
            bank = base_bank + j
            bank_list.append(bank)
            cols = []
            for x in range(j * 64, j * 64 + 64):
                cols.append(a[:, x].tobytes())  # 256 bytes, y=0..255
            data = b"".join(cols)
            assert len(data) == 16384
            lo, hi = data[:8192], data[8192:]
            for half, blob in (("lo", lo), ("hi", hi)):
                fn = f"l2_s{s}_b{j}_{half}.bin"
                with open(os.path.join(ASSETS, fn), "wb") as f:
                    f.write(blob)
                page = bank * 2 + (0 if half == "lo" else 1)
                slot, org = (6, "$C000") if half == "lo" else (7, "$E000")
                bank_lines += [
                    "        SLOT %d" % slot,
                    "        PAGE %d" % page,
                    "        ORG %s" % org,
                    '        INCBIN "../assets/%s"' % fn,
                    "",
                ]
    with open(os.path.join(SRC, "l2_banks.asm"), "w") as f:
        f.write("; generated by tools/gen_assets.py - Layer 2 pixel banks\n")
        f.write("\n".join(bank_lines))
    return bank_list


# ---------------------------------------------------------------------------
# sprite patterns (4-bit, 16x16, index 0 = transparent)
# ---------------------------------------------------------------------------


def mirror_pattern(rows):
    """rows: 16 strings of 8 chars (left half) -> 16x16 index array."""
    assert len(rows) == 16
    out = np.zeros((16, 16), dtype=np.uint8)
    for y, row in enumerate(rows):
        assert len(row) == 8, (y, row, len(row))
        left = [int(c, 16) if c != "." else 0 for c in row]
        right = left[::-1]
        out[y, :8] = left
        out[y, 8:] = right
    return out


PLAYER = mirror_pattern([
    ".......1", ".......1", "......14", "......14",
    ".....144", ".....144", "....1444", "....1444",
    "...14444", "..144444", ".1444444", "14444444",
    "11224444", ".22.4444", "....22..", "........",
])
ENEMY_A = mirror_pattern([
    "..1.....", "...1..11", "....1.44", ".....144",
    "....1444", "...14444", "..144444", ".1444444",
    "14444444", ".1.14444", "...1.144", "..1..144",
    ".1...144", ".....1..", "....1...", "........",
])
ENEMY_B = mirror_pattern([
    "........", "...1111.", "..144441", ".1444444",
    "14441444", "14444444", "14444444", "14444444",
    "14444444", ".1444441", "..144441", "...1111.",
    "..1.1.1.", ".1..1..1", "1...1...", "........",
])
ENEMY_C = mirror_pattern([
    "...1111.", "..144441", ".1444444", "14444444",
    "14422444", "14444444", "11111111", ".1.11.1.",
    "11111111", ".1.11.1.", "11111111", "..1..1..",
    "..1..1..", ".11..11.", "........", "........",
])
BULLET = mirror_pattern([
    "........", "........", "........", "........",
    "....11..", "...1441.", "...1441.", "...1441.",
    "...1441.", "....11..", "........", "........",
    "........", "........", "........", "........",
])
EBULLET = mirror_pattern([
    "........", "........", "........", "........",
    "....11..", "...1551.", "...1551.", "...1551.",
    "...1551.", "....11..", "........", "........",
    "........", "........", "........", "........",
])
EXP1 = mirror_pattern([
    "........", "........", "........", "........",
    "........", "........", "........", ".....6..",
    "....66..", "....66..", ".....6..", "........",
    "........", "........", "........", "........",
])
EXP2 = mirror_pattern([
    "........", "........", "........", "........",
    "........", "....6...", "...666..", "..6..66.",
    "..7..66.", "...777..", "....7...", "........",
    "........", "........", "........", "........",
])
EXP3 = mirror_pattern([
    "........", "........", "....7...", "........",
    "...7.7..", "..777777", ".77.88.7", "7.788887",
    ".77.88.7", "..777777", "...7.7..", "........",
    "....7...", "........", "........", "........",
])


def digit_pattern(d):
    img = Image.new("L", (16, 16), 0)
    f = font(15)
    dr = ImageDraw.Draw(img)
    dr.text((8, 8), str(d), font=f, fill=255, anchor="mm")
    a = (np.array(img) > 96).astype(np.uint8)
    out = np.zeros((16, 16), dtype=np.uint8)
    out[a > 0] = 3
    # simple dark drop shadow bottom-right
    sh = np.zeros_like(a)
    sh[1:, 1:] = a[:-1, :-1]
    out[(sh > 0) & (out == 0)] = 1
    return out


def pack4(a):
    """16x16 indices -> 128 bytes, left pixel in high nibble."""
    out = bytearray()
    for y in range(16):
        for x in range(0, 16, 2):
            out.append((int(a[y, x]) << 4) | int(a[y, x + 1]))
    assert len(out) == 128
    return bytes(out)


def write_patterns():
    slots = {
        0: PLAYER, 1: ENEMY_A, 2: ENEMY_B, 3: ENEMY_C,
        4: BULLET, 5: EBULLET, 6: EXP1, 7: EXP2, 8: EXP3,
    }
    for d in range(10):
        slots[16 + d] = digit_pattern(d)
    data = bytearray(26 * 128)
    for slot, arr in slots.items():
        data[slot * 128:(slot + 1) * 128] = pack4(arr)
    with open(os.path.join(ASSETS, "patterns.bin"), "wb") as f:
        f.write(data)
    # preview sheet
    sheet = Image.new("L", (16 * 13, 16 * 2), 0)
    for i, (slot, arr) in enumerate(sorted(slots.items())):
        sheet.paste(Image.fromarray((arr * 17).astype(np.uint8)), ((i % 13) * 16, (i // 13) * 16))
    sheet.resize((16 * 13 * 4, 16 * 2 * 4), Image.NEAREST).save(os.path.join(ROOT, "build", "patterns_preview.png"))


# ---------------------------------------------------------------------------
# starfield tilemap
# ---------------------------------------------------------------------------


def write_tilemap():
    rng = random.Random(1234)
    # 16 tiles of 8x8 4-bit pixels; index 15 = transparent
    tiles = [np.full((8, 8), 15, dtype=np.uint8) for _ in range(16)]
    star_specs = [
        (1, 1), (2, 3), (3, 5), (4, 7), (5, 9), (6, 11), (7, 13), (8, 2),
        (9, 4), (10, 6), (11, 8), (12, 10), (13, 12), (14, 14),
    ]
    for t, (x, c) in zip(range(1, 15), star_specs):
        y = (t * 3) % 8
        tiles[t][y, x % 8] = c
    # tile 15: bright cross star
    tiles[15][3, 3] = 1
    tiles[15][3, 4] = 2
    tiles[15][4, 3] = 2
    tiles[15][4, 4] = 1
    tiles[15][2, 3] = 3
    tiles[15][5, 4] = 3
    blob = bytearray()
    for t in tiles:
        for y in range(8):
            for x in range(0, 8, 2):
                blob.append((int(t[y, x]) << 4) | int(t[y, x + 1]))
    assert len(blob) == 16 * 32
    with open(os.path.join(ASSETS, "tiles.bin"), "wb") as f:
        f.write(blob)

    rows = 32
    cols = 40
    grid = np.zeros((rows, cols), dtype=np.uint8)
    for y in range(rows):
        for x in range(cols):
            r = rng.random()
            if r < 0.80:
                grid[y, x] = 0
            elif r < 0.97:
                grid[y, x] = rng.randint(1, 14)
            else:
                grid[y, x] = 15
    full = np.zeros((64, cols), dtype=np.uint8)
    full[:32] = grid
    full[32:] = grid  # vertical wrap every 256 pixels
    m = bytearray()
    for y in range(64):
        for x in range(cols):
            m.append(int(full[y, x]))
            m.append(0)  # attribute: palette offset 0
    assert len(m) == 5120
    with open(os.path.join(ASSETS, "tilemap.bin"), "wb") as f:
        f.write(m)


# ---------------------------------------------------------------------------
# small tables
# ---------------------------------------------------------------------------


def write_tables():
    # rainbow cycle for the copper scanlines (8-bit RRRGGGBB, never 0xE3)
    cols = []
    for i in range(64):
        h = i / 64.0
        # HSV -> RGB, full saturation/value
        import colorsys
        rgb = colorsys.hsv_to_rgb(h, 0.85, 1.0)
        c = q8(tuple(int(round(v * 255)) for v in rgb))
        if c == TRANSPARENT_8BIT:
            c ^= 1
        cols.append(c)
    with open(os.path.join(ASSETS, "huecycle.bin"), "wb") as f:
        f.write(bytes(cols))
    sine = bytearray()
    for i in range(64):
        # pre-shifted to -15..15 so the Z80 code can add it directly
        sine.append(int(round(15 * math.sin(2 * math.pi * i / 64))) & 0xFF)
    with open(os.path.join(ASSETS, "sine.bin"), "wb") as f:
        f.write(sine)


def write_copper():
    """Copper program: per scanline recolour of the 8 animated sky rows.

    Layout per band i (6 bytes): WAIT line, MOVE NR$40=200+i, MOVE NR$41=colour.
    The colour byte (offset 5 within each band) is patched every frame at runtime.
    Ends with HALT; copper control mode %11 restarts it every video frame.
    """
    blob = bytearray()
    for i, y in enumerate(BAND_ROWS):
        blob += bytes([0x80, y, 0x40, IDX_BAND + i, 0x41, 0xFF])
    blob += bytes([0xFF, 0xFF])  # HALT
    with open(os.path.join(ASSETS, "copper.bin"), "wb") as f:
        f.write(blob)
    print("copper.bin", len(blob), "bytes; colour offsets:", [i * 6 + 5 for i in range(8)])


def write_previews(scenes):
    pal = np.array([q8(rgb) for rgb in L2_PAL], dtype=np.uint8)
    for name, img in zip(("title", "game", "gameover"), scenes):
        a = np.array(img)
        rgb8 = pal[a]
        # expand RRRGGGBB to RGB888 for preview
        r = ((rgb8 >> 5) & 7) * 255 // 7
        g = ((rgb8 >> 2) & 7) * 255 // 7
        b = (rgb8 & 3) * 255 // 3
        out = np.stack([r, g, b], axis=-1).astype(np.uint8)
        Image.fromarray(out).resize((W * 2, H * 2), Image.NEAREST).save(
            os.path.join(ROOT, "build", f"preview_{name}.png"))


def main():
    write_palettes()
    scenes = make_scenes()
    banks = write_layer2(scenes)
    write_patterns()
    write_tilemap()
    write_tables()
    write_copper()
    write_previews(scenes)
    print("Layer 2 banks:", banks)
    print("assets written to", ASSETS)


if __name__ == "__main__":
    main()

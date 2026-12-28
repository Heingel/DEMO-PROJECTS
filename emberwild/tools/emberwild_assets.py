from pathlib import Path
import base64
import json
import random
import struct
import zlib
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
PNG_DIR = ROOT / "assets" / "png"
GEN_DIR = ROOT / "assets" / "generated"
C64_DIR = ROOT / "src" / "c64"
NEXT_DIR = ROOT / "src" / "next"
BROWSER_DIR = ROOT / "browser"
for directory in (PNG_DIR, GEN_DIR, C64_DIR, NEXT_DIR, BROWSER_DIR):
    directory.mkdir(parents=True, exist_ok=True)

RGB333 = [
    (0, 0, 0), (7, 7, 7), (4, 0, 0), (2, 7, 6),
    (6, 1, 6), (0, 5, 2), (0, 0, 4), (6, 6, 2),
    (7, 3, 1), (2, 1, 0), (7, 2, 2), (1, 1, 1),
    (3, 3, 3), (4, 7, 2), (0, 3, 7), (5, 5, 5),
]
PALETTE = [tuple(round(component * 255 / 7) for component in color) for color in RGB333]
BLACK, WHITE, RED, CYAN, PURPLE, GREEN, BLUE, YELLOW, ORANGE, BROWN, LIGHT_RED, DARK_GREY, GREY, LIGHT_GREEN, LIGHT_BLUE, LIGHT_GREY = range(16)
GROUND_PAL = (GREEN, BROWN, LIGHT_GREEN)
MOSS_PAL = (GREEN, ORANGE, YELLOW)
ROCK_PAL = (DARK_GREY, GREY, LIGHT_GREY)
WATER_PAL = (BLUE, LIGHT_BLUE, CYAN)
EMBER_PAL = (ORANGE, RED, YELLOW)
TITLE_PAL = (BROWN, ORANGE, WHITE)
HUD_PAL = (BROWN, ORANGE, WHITE)
SHRINE_PAL = (RED, ORANGE, YELLOW)

FONT = {
    "A": ["01110", "10001", "10001", "11111", "10001", "10001", "10001"],
    "B": ["11110", "10001", "10001", "11110", "10001", "10001", "11110"],
    "C": ["01111", "10000", "10000", "10000", "10000", "10000", "01111"],
    "D": ["11110", "10001", "10001", "10001", "10001", "10001", "11110"],
    "E": ["11111", "10000", "10000", "11110", "10000", "10000", "11111"],
    "F": ["11111", "10000", "10000", "11110", "10000", "10000", "10000"],
    "G": ["01111", "10000", "10000", "10111", "10001", "10001", "01111"],
    "H": ["10001", "10001", "10001", "11111", "10001", "10001", "10001"],
    "I": ["11111", "00100", "00100", "00100", "00100", "00100", "11111"],
    "J": ["00111", "00010", "00010", "00010", "10010", "10010", "01100"],
    "K": ["10001", "10010", "10100", "11000", "10100", "10010", "10001"],
    "L": ["10000", "10000", "10000", "10000", "10000", "10000", "11111"],
    "M": ["10001", "11011", "10101", "10101", "10001", "10001", "10001"],
    "N": ["10001", "11001", "10101", "10011", "10001", "10001", "10001"],
    "O": ["01110", "10001", "10001", "10001", "10001", "10001", "01110"],
    "P": ["11110", "10001", "10001", "11110", "10000", "10000", "10000"],
    "Q": ["01110", "10001", "10001", "10001", "10101", "10010", "01101"],
    "R": ["11110", "10001", "10001", "11110", "10100", "10010", "10001"],
    "S": ["01111", "10000", "10000", "01110", "00001", "00001", "11110"],
    "T": ["11111", "00100", "00100", "00100", "00100", "00100", "00100"],
    "U": ["10001", "10001", "10001", "10001", "10001", "10001", "01110"],
    "V": ["10001", "10001", "10001", "10001", "10001", "01010", "00100"],
    "W": ["10001", "10001", "10001", "10101", "10101", "10101", "01010"],
    "X": ["10001", "10001", "01010", "00100", "01010", "10001", "10001"],
    "Y": ["10001", "10001", "01010", "00100", "00100", "00100", "00100"],
    "Z": ["11111", "00001", "00010", "00100", "01000", "10000", "11111"],
    "0": ["01110", "10001", "10011", "10101", "11001", "10001", "01110"],
    "1": ["00100", "01100", "00100", "00100", "00100", "00100", "01110"],
    "2": ["01110", "10001", "00001", "00010", "00100", "01000", "11111"],
    "3": ["11110", "00001", "00001", "01110", "00001", "00001", "11110"],
    "4": ["00010", "00110", "01010", "10010", "11111", "00010", "00010"],
    "5": ["11111", "10000", "10000", "11110", "00001", "00001", "11110"],
    "6": ["01110", "10000", "10000", "11110", "10001", "10001", "01110"],
    "7": ["11111", "00001", "00010", "00100", "01000", "01000", "01000"],
    "8": ["01110", "10001", "10001", "01110", "10001", "10001", "01110"],
    "9": ["01110", "10001", "10001", "01111", "00001", "00001", "01110"],
    " ": ["00000"] * 7,
    ".": ["00000", "00000", "00000", "00000", "00000", "00100", "00100"],
    ":": ["00000", "00100", "00100", "00000", "00100", "00100", "00000"],
    "-": ["00000", "00000", "00000", "11111", "00000", "00000", "00000"],
    "!": ["00100", "00100", "00100", "00100", "00100", "00000", "00100"],
    "?": ["01110", "10001", "00001", "00010", "00100", "00000", "00100"],
    "'": ["00100", "00100", "00000", "00000", "00000", "00000", "00000"],
    "/": ["00001", "00010", "00010", "00100", "01000", "01000", "10000"],
}

MAP_ROWS = [
    "####################",
    "#S.........#.......#",
    "#..###.....#..B....#",
    "#....#.............#",
    "#.B..#..~~~....###.#",
    "#....#..~~~........#",
    "#......#...........#",
    "#..E...#....###....#",
    "#......#.......B...#",
    "#..~~~.........E...#",
    "#..~~~..E......#...#",
    "####################",
]

PLAYER_FRAMES = [
    [
        "..1..1..",
        ".121121.",
        ".1222221",
        ".1232321",
        ".1222221",
        "..1221..",
        "..1..1..",
        ".11..11.",
    ],
    [
        "..1..1..",
        ".121121.",
        ".1222221",
        ".1232321",
        ".1222221",
        "..1221..",
        ".11..11.",
        "1......1",
    ],
]
WISP = [
    "..1111..",
    ".122221.",
    "12333321",
    "12311321",
    "12333321",
    ".122221.",
    "..1221..",
    "...11...",
]
BEACON_UNLIT = [
    "...11...",
    "..1221..",
    "..1221..",
    "..1221..",
    ".122221.",
    ".122221.",
    "11222211",
    "11111111",
]
BEACON_LIT = [
    "...33...",
    "..3223..",
    "..1221..",
    "..1221..",
    ".122221.",
    ".123321.",
    "11222211",
    "11111111",
]
EMBER = [
    "0220",
    "2332",
    "2332",
    "0220",
]


def parse_sprite(rows):
    return [0 if char == "." else int(char) for row in rows for char in row]


def write_png(path, width, height, pixels):
    image = Image.new("RGB", (width, height))
    image.putdata([PALETTE[value] for value in pixels])
    image.save(path)


def write_rgba_png(path, width, height, pixels, semantic_palette):
    image = Image.new("RGBA", (width, height))
    data = []
    for value in pixels:
        if value == 0:
            data.append((0, 0, 0, 0))
        else:
            data.append((*PALETTE[semantic_palette[value - 1]], 255))
    image.putdata(data)
    image.save(path)


class Scene:
    def __init__(self, width=160, height=200):
        self.width = width
        self.height = height
        self.sem = bytearray(width * height)
        self.pal = [(GROUND_PAL[0], GROUND_PAL[1], GROUND_PAL[2]) for _ in range((width // 4) * (height // 8))]

    def cell(self, x, y):
        return (y // 8) * (self.width // 4) + (x // 4)

    def set_palette(self, x, y, palette):
        self.pal[self.cell(x, y)] = palette

    def set_pixel(self, x, y, value, palette=None):
        if not (0 <= x < self.width and 0 <= y < self.height):
            return
        if palette is not None:
            self.set_palette(x, y, palette)
        self.sem[y * self.width + x] = value

    def fill_rect(self, x, y, width, height, value, palette):
        for cy in range(y // 8, (y + height + 7) // 8):
            for cx in range(x // 4, (x + width + 3) // 4):
                self.set_palette(cx * 4, cy * 8, palette)
        for py in range(y, y + height):
            for px in range(x, x + width):
                self.set_pixel(px, py, value)

    def draw_text(self, text, x, y, scale, palette, value=3):
        cursor = x
        for char in text.upper():
            glyph = FONT.get(char, FONT["?"])
            for gy, row in enumerate(glyph):
                for gx, bit in enumerate(row):
                    if bit == "1":
                        for sy in range(scale):
                            for sx in range(scale):
                                self.set_pixel(cursor + gx * scale + sx, y + gy * scale + sy, value, palette)
            cursor += 6 * scale
        return cursor

    def draw_sprite(self, sprite, width, height, x, y, palette=None):
        for sy in range(height):
            for sx in range(width):
                value = sprite[sy * width + sx]
                if value:
                    self.set_pixel(x + sx, y + sy, value, palette)

    def image_pixels(self):
        result = bytearray(self.width * self.height)
        for y in range(self.height):
            for x in range(self.width):
                value = self.sem[y * self.width + x]
                if value:
                    result[y * self.width + x] = self.pal[self.cell(x, y)][value - 1]
        return result


def tile_palette(char):
    if char == "#":
        return ROCK_PAL
    if char == "~":
        return WATER_PAL
    if char == "S":
        return SHRINE_PAL
    return GROUND_PAL


def build_map_scene():
    scene = Scene()
    for cy in range(25):
        for cx in range(40):
            scene.set_palette(cx * 4, cy * 8, TITLE_PAL if cy < 5 else HUD_PAL if cy >= 17 else GROUND_PAL)
    scene.draw_text("EMBERWILD", 53, 4, 1, TITLE_PAL, 3)
    scene.draw_text("LA DERNIERE BRAISE", 26, 18, 1, TITLE_PAL, 2)
    scene.draw_text("RALLUMEZ LES 3 BALISES", 16, 144, 1, HUD_PAL, 3)
    scene.draw_text("PUIS RETOUR AU FOYER", 20, 154, 1, HUD_PAL, 2)
    scene.draw_text("FLECHES OU WASD", 32, 180, 1, HUD_PAL, 3)
    scene.draw_text("ENTREE POUR PAUSE", 20, 190, 1, HUD_PAL, 2)
    rng = random.Random(7319)
    for ty, row in enumerate(MAP_ROWS):
        for tx, char in enumerate(row):
            palette = tile_palette(char)
            base_x, base_y = tx * 8, ty * 8 + 40
            for cy in range(2):
                scene.set_palette(base_x + cy * 4, base_y, palette)
            for py in range(8):
                for px in range(8):
                    value = 0
                    if char == "#":
                        value = 1 if py > 1 else 2
                        if (px + py * 3) % 7 == 0:
                            value = 3
                    elif char == "~":
                        value = 1 if (py + px // 2) % 3 else 2
                        if py in (2, 6) and px % 3:
                            value = 3
                    elif char == "S":
                        value = 1 if px in (1, 6) or py in (1, 6) else 0
                        if 2 <= px <= 5 and 2 <= py <= 5:
                            value = 2 if (px + py) % 2 else 3
                    else:
                        if rng.random() < 0.09:
                            value = 1
                        if rng.random() < 0.035:
                            value = 2
                        if rng.random() < 0.012:
                            value = 3
                    scene.set_pixel(base_x + px, base_y + py, value)
    return scene


def build_title_scene():
    scene = Scene()
    for cy in range(25):
        for cx in range(40):
            scene.set_palette(cx * 4, cy * 8, TITLE_PAL)
    rng = random.Random(991)
    for _ in range(170):
        x, y = rng.randrange(160), rng.randrange(200)
        scene.set_pixel(x, y, rng.choice((1, 1, 2, 3)))
    scene.draw_text("EMBERWILD", 26, 24, 2, TITLE_PAL, 3)
    scene.draw_text("LA DERNIERE BRAISE", 26, 52, 1, TITLE_PAL, 2)
    scene.draw_text("LE MONDE S ETEINT", 32, 82, 1, TITLE_PAL, 2)
    scene.draw_text("GUIDEZ LA PETITE BRAISE", 16, 96, 1, TITLE_PAL, 3)
    scene.draw_text("RALLUMEZ LES 3 BALISES", 16, 108, 1, TITLE_PAL, 3)
    scene.draw_text("PUIS RETOURNEZ AU FOYER", 16, 120, 1, TITLE_PAL, 3)
    scene.draw_text("AVANT L AUBE", 52, 138, 1, TITLE_PAL, 2)
    scene.draw_text("ENTREE POUR COMMENCER", 16, 164, 1, TITLE_PAL, 3)
    scene.draw_text("FLECHES OU WASD", 32, 178, 1, TITLE_PAL, 2)
    return scene


def next_canvas():
    return bytearray(256 * 192)


def next_set(pixels, x, y, value):
    if 0 <= x < 256 and 0 <= y < 192:
        pixels[y * 256 + x] = value


def next_text(pixels, text, x, y, scale, color):
    cursor = x
    for char in text.upper():
        glyph = FONT.get(char, FONT["?"])
        for gy, row in enumerate(glyph):
            for gx, bit in enumerate(row):
                if bit == "1":
                    for sy in range(scale):
                        for sx in range(scale):
                            next_set(pixels, cursor + gx * scale + sx, y + gy * scale + sy, color)
        cursor += 6 * scale


def build_next_scene(c64_scene, title=False):
    pixels = next_canvas()
    if title:
        next_text(pixels, "EMBERWILD", 20, 20, 4, YELLOW)
        next_text(pixels, "LA DERNIERE BRAISE", 68, 58, 2, ORANGE)
        next_text(pixels, "LE MONDE S ETEINT", 44, 88, 2, WHITE)
        next_text(pixels, "GUIDEZ LA PETITE BRAISE", 32, 112, 2, YELLOW)
        next_text(pixels, "RALLUMEZ LES 3 BALISES", 32, 132, 2, YELLOW)
        next_text(pixels, "PUIS RETOURNEZ AU FOYER", 24, 152, 2, YELLOW)
        next_text(pixels, "ENTREE POUR COMMENCER", 32, 172, 2, ORANGE)
        return pixels
    next_text(pixels, "EMBERWILD", 74, 0, 2, YELLOW)
    next_text(pixels, "LA DERNIERE BRAISE", 68, 14, 1, ORANGE)
    for map_y in range(96):
        for map_x in range(160):
            source_x = map_x
            source_y = map_y + 40
            value = c64_scene.sem[source_y * 160 + source_x]
            if value:
                value = c64_scene.pal[c64_scene.cell(source_x, source_y)][value - 1]
            next_set(pixels, 48 + map_x, 48 + map_y, value)
    next_text(pixels, "RALLUMEZ LES 3 BALISES", 32, 164, 1, YELLOW)
    next_text(pixels, "PUIS RETOUR AU FOYER", 48, 176, 1, ORANGE)
    return pixels


def c64_arrays(scene):
    bitmap = bytearray(8000)
    screen = bytearray(1000)
    color = bytearray(1000)
    for cell_y in range(25):
        for cell_x in range(40):
            cell = cell_y * 40 + cell_x
            palette = scene.pal[cell]
            screen[cell] = (palette[0] << 4) | palette[1]
            color[cell] = palette[2]
            for row in range(8):
                value = 0
                for column in range(4):
                    pixel = scene.sem[(cell_y * 8 + row) * 160 + cell_x * 4 + column]
                    value |= pixel << (6 - column * 2)
                bitmap[cell * 8 + row] = value
    return bytes(bitmap), bytes(screen), bytes(color)


def verify_c64(scene, arrays):
    bitmap, screen, color = arrays
    for cell_y in range(25):
        for cell_x in range(40):
            cell = cell_y * 40 + cell_x
            palette = scene.pal[cell]
            assert screen[cell] == ((palette[0] << 4) | palette[1])
            assert color[cell] == palette[2]
            for row in range(8):
                expected = 0
                for column in range(4):
                    expected |= scene.sem[(cell_y * 8 + row) * 160 + cell_x * 4 + column] << (6 - column * 2)
                assert bitmap[cell * 8 + row] == expected


def c64_game_multicolor(scene, arrays):
    bitmap, screen, color = arrays
    converted_bitmap = bytearray(bitmap)
    converted_color = bytearray(color)
    for cell in range(1000):
        palette = scene.pal[cell]
        converted_color[cell] = max(palette, key=lambda color: sum(RGB333[color]))
        for row in range(8):
            source = bitmap[cell * 8 + row]
            converted = 0
            for column in range(4):
                shift = 6 - column * 2
                if (source >> shift) & 3:
                    converted |= 3 << shift
            converted_bitmap[cell * 8 + row] = converted
    return bytes(converted_bitmap), screen, bytes(converted_color)


def rle(data):
    result = bytearray()
    index = 0
    while index < len(data):
        value = data[index]
        count = 1
        while index + count < len(data) and data[index + count] == value and count < 255:
            count += 1
        result.extend((count, value))
        index += count
    return bytes(result)


def c_array(name, data, per_line=20):
    lines = [f"const unsigned char {name}[] = {{"]
    for index in range(0, len(data), per_line):
        lines.append("    " + ",".join(f"0x{value:02X}" for value in data[index:index + per_line]) + ",")
    lines.append("};")
    return "\n".join(lines)


def b64(data):
    return base64.b64encode(data).decode("ascii")


def main():
    game = build_map_scene()
    title = build_title_scene()
    write_png(PNG_DIR / "game.png", 160, 200, game.image_pixels())
    write_png(PNG_DIR / "title.png", 160, 200, title.image_pixels())
    sprites = {
        "player0": (8, 8, parse_sprite(PLAYER_FRAMES[0])),
        "player1": (8, 8, parse_sprite(PLAYER_FRAMES[1])),
        "wisp": (8, 8, parse_sprite(WISP)),
        "beacon_unlit": (8, 8, parse_sprite(BEACON_UNLIT)),
        "beacon_lit": (8, 8, parse_sprite(BEACON_LIT)),
        "ember": (4, 4, parse_sprite(EMBER)),
    }
    for name, (width, height, pixels) in sprites.items():
        write_rgba_png(PNG_DIR / f"{name}.png", width, height, pixels, EMBER_PAL)
    next_game = build_next_scene(game)
    next_title = build_next_scene(title, True)
    write_png(PNG_DIR / "next_game.png", 256, 192, next_game)
    write_png(PNG_DIR / "next_title.png", 256, 192, next_title)
    write_png(PNG_DIR / "palette.png", 16, 1, list(range(16)))
    game_arrays = c64_arrays(game)
    title_arrays = c64_arrays(title)
    verify_c64(game, game_arrays)
    verify_c64(title, title_arrays)
    game_c64_arrays = c64_game_multicolor(game, game_arrays)
    for prefix, arrays in (("game", game_c64_arrays), ("title", title_arrays)):
        for kind, data in zip(("bitmap", "screen", "color"), arrays):
            (GEN_DIR / f"c64_{prefix}_{kind}.bin").write_bytes(data)
    (GEN_DIR / "next_game.bin").write_bytes(next_game)
    (GEN_DIR / "next_title.bin").write_bytes(next_title)
    (GEN_DIR / "next_game.rle").write_bytes(rle(next_game))
    (GEN_DIR / "next_title.rle").write_bytes(rle(next_title))
    font_data = bytearray()
    for char in sorted(FONT):
        glyph = FONT[char]
        for row in glyph:
            value = int(row, 2)
            font_data.append(value)
    (GEN_DIR / "font.bin").write_bytes(font_data)
    font_index = bytearray([255]) * 256
    for index, char in enumerate(sorted(FONT)):
        font_index[ord(char)] = index
    (GEN_DIR / "font_index.bin").write_bytes(font_index)
    (GEN_DIR / "map.bin").write_bytes("".join(MAP_ROWS).encode("ascii"))
    palette9 = bytearray()
    for red, green, blue in RGB333:
        palette9.append((red << 5) | (green << 2) | (blue >> 1))
        palette9.append(blue & 1)
    (GEN_DIR / "palette9.bin").write_bytes(palette9)
    (GEN_DIR / "sprites.bin").write_bytes(b"".join(bytes(pixels) for _, _, pixels in sprites.values()))
    (GEN_DIR / "cell_palettes.bin").write_bytes(bytes(component for palette in game.pal for component in palette))
    manifest = {
        "map_rows": MAP_ROWS,
        "sprites": {name: {"width": width, "height": height, "data": list(pixels)} for name, (width, height, pixels) in sprites.items()},
        "font_chars": sorted(FONT),
        "palette": PALETTE,
        "rgb333": RGB333,
        "next_game_rle_size": (GEN_DIR / "next_game.rle").stat().st_size,
        "next_title_rle_size": (GEN_DIR / "next_title.rle").stat().st_size,
    }
    (GEN_DIR / "manifest.json").write_text(json.dumps(manifest, indent=2), encoding="utf-8")
    c64_header = """#ifndef EMBERWILD_C64_ASSETS_H
#define EMBERWILD_C64_ASSETS_H
extern const unsigned char c64_game_bitmap[];
extern const unsigned char c64_game_screen[];
extern const unsigned char c64_game_color[];
extern const unsigned char c64_title_bitmap[];
extern const unsigned char c64_title_screen[];
extern const unsigned char c64_title_color[];
extern const unsigned char sprite_player0[];
extern const unsigned char sprite_player1[];
extern const unsigned char sprite_wisp[];
extern const unsigned char sprite_beacon_unlit[];
extern const unsigned char sprite_beacon_lit[];
extern const unsigned char sprite_ember[];
extern const unsigned char font_data[];
extern const unsigned char font_index[];
#endif
"""
    (C64_DIR / "assets.h").write_text(c64_header, encoding="utf-8")
    c64_source = "\n\n".join([
        c_array("c64_game_bitmap", game_c64_arrays[0]),
        c_array("c64_game_screen", game_c64_arrays[1]),
        c_array("c64_game_color", game_c64_arrays[2]),
        c_array("c64_title_bitmap", title_arrays[0]),
        c_array("c64_title_screen", title_arrays[1]),
        c_array("c64_title_color", title_arrays[2]),
        c_array("sprite_player0", sprites["player0"][2]),
        c_array("sprite_player1", sprites["player1"][2]),
        c_array("sprite_wisp", sprites["wisp"][2]),
        c_array("sprite_beacon_unlit", sprites["beacon_unlit"][2]),
        c_array("sprite_beacon_lit", sprites["beacon_lit"][2]),
        c_array("sprite_ember", sprites["ember"][2]),
        c_array("font_data", font_data),
        c_array("font_index", font_index),
    ]) + "\n"
    (C64_DIR / "assets.c").write_text(c64_source, encoding="utf-8")
    browser_data = {
        "gamePng": b64((PNG_DIR / "game.png").read_bytes()),
        "titlePng": b64((PNG_DIR / "title.png").read_bytes()),
        "cellPalettes": b64((GEN_DIR / "cell_palettes.bin").read_bytes()),
        "sprites": {name: b64(bytes(pixels)) for name, (_, _, pixels) in sprites.items()},
        "spriteSizes": {name: [width, height] for name, (width, height, _) in sprites.items()},
        "mapRows": MAP_ROWS,
        "palette": PALETTE,
        "fontChars": sorted(FONT),
        "fontData": b64(font_data),
    }
    (BROWSER_DIR / "data.js").write_text("const EMBERWILD_DATA = " + json.dumps(browser_data, separators=(",", ":")) + ";\n", encoding="utf-8")
    print(json.dumps({"game_rle": manifest["next_game_rle_size"], "title_rle": manifest["next_title_rle_size"], "c64_assets": len(c64_source)}, indent=2))


if __name__ == "__main__":
    main()

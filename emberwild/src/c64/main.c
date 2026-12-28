#include "assets.h"

#define REG(address) (*(volatile unsigned char *)(address))
#define SCREEN_RAM ((volatile unsigned char *)0xC000)
#define BITMAP_RAM ((volatile unsigned char *)0xE000)
#define COLOR_RAM ((volatile unsigned char *)0xD800)
#define RASTER REG(0xD012)

extern void fast_copy_screen(void);
extern void fast_restore_rect(void);
extern void fast_draw_sprite(void);
extern void fast_draw_char(void);

volatile unsigned int fast_source_a;
volatile unsigned int fast_source_b;
volatile unsigned int fast_source_c;
volatile unsigned int fast_sprite_pointer;
volatile int fast_x;
volatile int fast_y;
volatile int fast_rect_x;
volatile int fast_rect_y;
volatile int fast_rect_width;
volatile int fast_rect_height;
volatile unsigned char fast_width;
volatile unsigned char fast_height;
volatile unsigned char fast_scale;
volatile unsigned char fast_semantic;
volatile unsigned char fast_char;

#define STATE_TITLE 0
#define STATE_PLAY 1
#define STATE_WIN 2
#define STATE_LOSE 3

static const char map_rows[12][21] = {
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
    "####################"
};

typedef struct {
    unsigned char x;
    unsigned char y;
    unsigned char w;
    unsigned char h;
    unsigned char prev_x;
    unsigned char prev_y;
    unsigned char active;
    unsigned char was_active;
    const unsigned char *pixels;
    const unsigned char *previous_pixels;
    unsigned char padding[4];
} RenderObject;

RenderObject objects[9];
const unsigned char *bg_bitmap;
unsigned char state;
static unsigned char paused;
static unsigned char lose_reason;
int player_x;
int player_y;
static int wisp_x[2];
static int wisp_y[2];
static int beacon_x[3];
static int beacon_y[3];
static int ember_x[3];
static int ember_y[3];
unsigned char beacon_lit[3];
unsigned char ember_collected[3];
unsigned char hearts;
static unsigned char invulnerable;
unsigned int time_frames;
static unsigned int frame_counter;
static unsigned char start_center_x;
static unsigned char start_center_y;
static unsigned char input_left;
static unsigned char input_right;
static unsigned char input_up;
static unsigned char input_down;
static unsigned char input_enter;
static unsigned char input_r;
static unsigned char previous_enter;
static unsigned char previous_r;
static unsigned char hud_lit;
static unsigned char hud_collected;
static unsigned char hud_hearts;
static unsigned int hud_time_frames;
static unsigned char overlay_mode;
static unsigned char redraw[9];

static void poke(unsigned int address, unsigned char value) {
    REG(address) = value;
}

static unsigned char peek(unsigned int address) {
    return REG(address);
}

static void copy_screen(const unsigned char *bitmap, const unsigned char *screen, const unsigned char *color) {
    fast_source_a = (unsigned int)bitmap;
    fast_source_b = (unsigned int)screen;
    fast_source_c = (unsigned int)color;
    fast_copy_screen();
    bg_bitmap = bitmap;
}

static void init_hardware(void) {
    asm("sei");
    poke(0xDD02, peek(0xDD02) | 3);
    poke(0xDD00, peek(0xDD00) & 0xFC);
    poke(0xD018, 0x08);
    poke(0xD011, (peek(0xD011) & 0xBF) | 0x20);
    poke(0xD016, peek(0xD016) | 0x10);
    poke(0xD015, 0);
    poke(0xD021, 0);
    poke(0xDC02, 0xFF);
    poke(0xDC03, 0x00);
}

static void wait_vbl(void) {
    while (RASTER != 0) {
    }
    while (RASTER == 0) {
    }
}

static unsigned char key_pressed(unsigned char row, unsigned char column) {
    poke(0xDC00, row);
    return (peek(0xDC01) & column) == 0;
}

static void read_input(void) {
    unsigned char shift;
    shift = key_pressed(0xFD, 0x80);
    input_left = (shift && key_pressed(0xFE, 0x04)) || key_pressed(0xFD, 0x04);
    input_right = (!shift && key_pressed(0xFE, 0x04)) || key_pressed(0xFB, 0x04);
    input_up = (shift && key_pressed(0xFE, 0x80)) || key_pressed(0xFD, 0x02);
    input_down = (!shift && key_pressed(0xFE, 0x80)) || key_pressed(0xFD, 0x20);
    input_enter = key_pressed(0xFE, 0x02);
    input_r = key_pressed(0xFB, 0x02);
}

static char tile_at(int x, int y) {
    int tx;
    int ty;
    tx = x / 8;
    ty = y / 8;
    if (tx < 0 || tx >= 20 || ty < 0 || ty >= 12) {
        return '#';
    }
    return map_rows[ty][tx];
}

static unsigned char blocked(int x, int y) {
    char tile;
    tile = tile_at(x, y);
    return tile == '#' || tile == '~';
}

static unsigned char box_blocked(int x, int y) {
    return blocked(x, y) || blocked(x + 5, y) || blocked(x, y + 5) || blocked(x + 5, y + 5);
}

static int tile_coordinate(char wanted, unsigned char index, unsigned char coordinate) {
    unsigned char x;
    unsigned char y;
    unsigned char current;
    current = 0;
    for (y = 0; y < 12; y++) {
        for (x = 0; x < 20; x++) {
            if (map_rows[y][x] == wanted) {
                if (current == index) {
                    return coordinate ? y : x;
                }
                current++;
            }
        }
    }
    return 0;
}

static unsigned char intersects(int ax, int ay, int aw, int ah, int bx, int by, int bw, int bh) {
    return ax < bx + bw && ax + aw > bx && ay < by + bh && ay + ah > by;
}

static void player_box(int *x, int *y) {
    *x = (player_x >> 4) + 1;
    *y = (player_y >> 4) + 1;
}

static void hurt(void) {
    if (invulnerable) {
        return;
    }
    hearts--;
    invulnerable = 120;
    player_x = (start_center_x - 4) << 4;
    player_y = (start_center_y - 4) << 4;
    if (!hearts) {
        state = STATE_LOSE;
        lose_reason = 0;
    }
}

static void move_wisp(unsigned char index) {
    int old_x;
    int old_y;
    int dx;
    int dy;
    old_x = wisp_x[index];
    old_y = wisp_y[index];
    dx = player_x - wisp_x[index];
    dy = player_y - wisp_y[index];
    if (dx > 0) {
        wisp_x[index] += 4;
    } else if (dx < 0) {
        wisp_x[index] -= 4;
    }
    if (box_blocked(wisp_x[index] >> 4, wisp_y[index] >> 4)) {
        wisp_x[index] = old_x;
    }
    if (dy > 0) {
        wisp_y[index] += 2;
    } else if (dy < 0) {
        wisp_y[index] -= 2;
    }
    if (box_blocked(wisp_x[index] >> 4, wisp_y[index] >> 4)) {
        wisp_y[index] = old_y;
    }
    if (intersects((player_x >> 4) + 1, (player_y >> 4) + 1, 6, 6,
                   (wisp_x[index] >> 4) + 1, (wisp_y[index] >> 4) + 1, 6, 6)) {
        hurt();
    }
}

static void update_game(void) {
    int px;
    int py;
    int nx;
    int ny;
    unsigned char index;
    int dx;
    int dy;
    if (time_frames) {
        time_frames--;
    }
    if (!time_frames) {
        state = STATE_LOSE;
        lose_reason = 1;
        return;
    }
    if (invulnerable) {
        invulnerable--;
    }
    frame_counter++;
    dx = 0;
    dy = 0;
    if (input_left) {
        dx++;
    }
    if (input_right) {
        dx--;
    }
    if (input_up) {
        dy++;
    }
    if (input_down) {
        dy--;
    }
    nx = player_x - (int)dx * 10;
    ny = player_y - (int)dy * 10;
    px = player_x >> 4;
    py = player_y >> 4;
    if (!box_blocked(nx >> 4, py)) {
        player_x = nx;
    }
    if (!box_blocked(px, ny >> 4)) {
        player_y = ny;
    }
    if (player_x < 0) {
        player_x = 0;
    }
    if (player_x > 152 << 4) {
        player_x = 152 << 4;
    }
    if (player_y < 0) {
        player_y = 0;
    }
    if (player_y > 88 << 4) {
        player_y = 88 << 4;
    }
    player_box(&px, &py);
    for (index = 0; index < 3; index++) {
        if (!beacon_lit[index] && intersects(px, py, 6, 6, beacon_x[index], beacon_y[index], 8, 8)) {
            beacon_lit[index] = 1;
        }
        if (!ember_collected[index] && intersects(px, py, 6, 6, ember_x[index], ember_y[index], 4, 4)) {
            ember_collected[index] = 1;
        }
    }
    move_wisp(0);
    move_wisp(1);
    if (state != STATE_PLAY) {
        return;
    }
    if (beacon_lit[0] && beacon_lit[1] && beacon_lit[2]) {
        px = (player_x >> 4) + 4;
        py = (player_y >> 4) + 4;
        if (px >= start_center_x - 7 && px <= start_center_x + 7 && py >= start_center_y - 7 && py <= start_center_y + 7) {
            state = STATE_WIN;
        }
    }
}

static void restore_rect(int x, int y, int width, int height) {
    if (x < 0) {
        x = 0;
    }
    if (y < 0) {
        y = 0;
    }
    if (x + width > 160) {
        width = 160 - x;
    }
    if (y + height > 200) {
        height = 200 - y;
    }
    if (width <= 0 || height <= 0) {
        return;
    }
    fast_rect_x = x;
    fast_rect_y = y;
    fast_rect_width = width;
    fast_rect_height = height;
    fast_restore_rect();
}

static void draw_sprite(const unsigned char *pixels, unsigned char width, unsigned char height, int x, int y) {
    fast_sprite_pointer = (unsigned int)pixels;
    fast_width = width;
    fast_height = height;
    fast_x = x;
    fast_y = y;
    fast_draw_sprite();
}

static void draw_char(char character, int x, int y, unsigned char scale, unsigned char semantic) {
    fast_char = (unsigned char)character;
    fast_x = x;
    fast_y = y;
    fast_scale = scale;
    fast_semantic = semantic;
    fast_draw_char();
}

static void draw_text(const char *text, int x, int y, unsigned char scale, unsigned char semantic) {
    while (*text) {
        draw_char(*text, x, y, scale, semantic);
        x += 6 * scale;
        text++;
    }
}

static void draw_uint(unsigned int value, int x, int y, unsigned char semantic) {
    char digits[5];
    unsigned char count;
    count = 0;
    if (!value) {
        draw_char('0', x, y, 1, semantic);
        return;
    }
    while (value) {
        digits[count++] = '0' + value % 10;
        value /= 10;
    }
    while (count) {
        count--;
        draw_char(digits[count], x, y, 1, semantic);
        x += 6;
    }
}

static unsigned char text_width(const char *text) {
    unsigned char length;
    length = 0;
    while (text[length]) {
        length++;
    }
    return length * 6 - 1;
}

static void draw_centered(const char *text, int y, unsigned char scale, unsigned char semantic) {
    unsigned char width;
    width = text_width(text) * scale;
    draw_text(text, (160 - width) / 2, y, scale, semantic);
}

static void prepare_objects(void) {
    unsigned char index;
    for (index = 0; index < 3; index++) {
        objects[index].x = beacon_x[index];
        objects[index].y = beacon_y[index];
        objects[index].pixels = beacon_lit[index] ? sprite_beacon_lit : sprite_beacon_unlit;
        objects[index].active = 1;
        objects[index + 3].x = ember_x[index];
        objects[index + 3].y = ember_y[index];
        objects[index + 3].pixels = sprite_ember;
        objects[index + 3].active = !ember_collected[index];
    }
    for (index = 0; index < 2; index++) {
        objects[index + 6].x = wisp_x[index] >> 4;
        objects[index + 6].y = wisp_y[index] >> 4;
        objects[index + 6].pixels = sprite_wisp;
        objects[index + 6].active = 1;
    }
    objects[8].x = player_x >> 4;
    objects[8].y = player_y >> 4;
    objects[8].pixels = (frame_counter & 8) ? sprite_player1 : sprite_player0;
    objects[8].active = !invulnerable || ((invulnerable & 4) == 0);
}

static void render_objects(void) {
    unsigned char index;
    unsigned char other;
    unsigned char dirty;
    int x0;
    int y0;
    int x1;
    int y1;
    for (index = 0; index < 9; index++) {
        dirty = !objects[index].was_active ||
                objects[index].prev_x != objects[index].x ||
                objects[index].prev_y != objects[index].y ||
                objects[index].previous_pixels != objects[index].pixels ||
                !objects[index].active;
        redraw[index] = dirty;
    }
    for (index = 0; index < 9; index++) {
        if (objects[index].was_active && redraw[index]) {
            restore_rect(objects[index].prev_x, objects[index].prev_y + 40, objects[index].w, objects[index].h);
            x0 = objects[index].prev_x < objects[index].x ? objects[index].prev_x : objects[index].x;
            y0 = objects[index].prev_y < objects[index].y ? objects[index].prev_y : objects[index].y;
            x1 = objects[index].prev_x + objects[index].w > objects[index].x + objects[index].w ?
                 objects[index].prev_x + objects[index].w : objects[index].x + objects[index].w;
            y1 = objects[index].prev_y + objects[index].h > objects[index].y + objects[index].h ?
                 objects[index].prev_y + objects[index].h : objects[index].y + objects[index].h;
            for (other = 0; other < 9; other++) {
                if (other != index && objects[other].was_active && objects[other].active &&
                    objects[other].x < x1 && x0 < objects[other].x + objects[other].w &&
                    objects[other].y < y1 && y0 < objects[other].y + objects[other].h) {
                    redraw[other] = 1;
                }
            }
        }
    }
    for (index = 0; index < 9; index++) {
        if (!objects[index].active) {
            objects[index].was_active = 0;
        } else if (redraw[index]) {
            draw_sprite(objects[index].pixels, objects[index].w, objects[index].h, objects[index].x, objects[index].y);
            objects[index].prev_x = objects[index].x;
            objects[index].prev_y = objects[index].y;
            objects[index].previous_pixels = objects[index].pixels;
            objects[index].was_active = 1;
        }
    }
}

static void draw_hud(void) {
    unsigned char lit;
    unsigned char collected;
    unsigned char index;
    unsigned int seconds;
    lit = 0;
    collected = 0;
    for (index = 0; index < 3; index++) {
        lit += beacon_lit[index];
        collected += ember_collected[index];
    }
    if (lit == hud_lit && collected == hud_collected && hearts == hud_hearts &&
        time_frames <= hud_time_frames && (hud_time_frames - time_frames) < 50) {
        return;
    }
    hud_lit = lit;
    hud_collected = collected;
    hud_hearts = hearts;
    hud_time_frames = time_frames;
    seconds = (time_frames + 49) / 50;
    restore_rect(0, 28, 160, 12);
    draw_char('B', 4, 30, 1, 3);
    draw_uint(lit, 10, 30, 3);
    draw_char('/', 16, 30, 1, 2);
    draw_char('3', 22, 30, 1, 2);
    draw_char('E', 30, 30, 1, 3);
    draw_uint(collected, 36, 30, 3);
    draw_char('V', 46, 30, 1, 3);
    draw_uint(hearts, 52, 30, 3);
    draw_char('T', 62, 30, 1, 3);
    draw_uint(seconds, 68, 30, 3);
}

static void render_game(void) {
    unsigned char mode;
    mode = 0;
    if (state == STATE_PLAY && paused) {
        mode = 1;
    } else if (state == STATE_WIN) {
        mode = 2;
    } else if (state == STATE_LOSE) {
        mode = lose_reason ? 3 : 4;
    }
    prepare_objects();
    if (mode != overlay_mode) {
        if (mode == 1 || overlay_mode == 1) {
            restore_rect(0, 64, 160, 24);
        }
        if (mode >= 2 || overlay_mode >= 2) {
            restore_rect(0, 160, 160, 16);
        }
        overlay_mode = mode;
    }
    render_objects();
    draw_hud();
    if (mode == 1) {
        draw_centered("PAUSE", 74, 2, 3);
    } else if (mode == 2) {
        draw_centered("VOUS AVEZ GAGNE", 164, 1, 3);
    } else if (mode == 3) {
        draw_centered("L AUBE EST PASSEE", 164, 1, 3);
    } else if (mode == 4) {
        draw_centered("GAME OVER", 164, 1, 3);
    }
}

static void clear_objects(void) {
    unsigned char index;
    for (index = 0; index < 9; index++) {
        objects[index].was_active = 0;
        objects[index].active = 0;
    }
}

static void show_title(void) {
    poke(0xD025, 8);
    poke(0xD026, 9);
    copy_screen(c64_title_bitmap, c64_title_screen, c64_title_color);
    state = STATE_TITLE;
    paused = 0;
    overlay_mode = 0;
    clear_objects();
}

static void start_game(void) {
    unsigned char index;
    poke(0xD025, 7);
    poke(0xD026, 8);
    copy_screen(c64_game_bitmap, c64_game_screen, c64_game_color);
    start_center_x = tile_coordinate('S', 0, 0) * 8 + 4;
    start_center_y = tile_coordinate('S', 0, 1) * 8 + 4;
    player_x = (start_center_x - 4) << 4;
    player_y = (start_center_y - 4) << 4;
    for (index = 0; index < 3; index++) {
        beacon_x[index] = tile_coordinate('B', index, 0) * 8;
        beacon_y[index] = tile_coordinate('B', index, 1) * 8;
        ember_x[index] = tile_coordinate('E', index, 0) * 8 + 2;
        ember_y[index] = tile_coordinate('E', index, 1) * 8 + 2;
        beacon_lit[index] = 0;
        ember_collected[index] = 0;
        objects[index].w = 8;
        objects[index].h = 8;
        objects[index + 3].w = 4;
        objects[index + 3].h = 4;
    }
    wisp_x[0] = (17 * 8 + 4 - 4) << 4;
    wisp_y[0] = (1 * 8 + 4 - 4) << 4;
    wisp_x[1] = (3 * 8 + 4 - 4) << 4;
    wisp_y[1] = (8 * 8 + 4 - 4) << 4;
    for (index = 6; index < 8; index++) {
        objects[index].w = 8;
        objects[index].h = 8;
    }
    objects[8].w = 8;
    objects[8].h = 8;
    hearts = 3;
    invulnerable = 0;
    time_frames = 6000;
    frame_counter = 0;
    paused = 0;
    lose_reason = 0;
    state = STATE_PLAY;
    hud_lit = 255;
    overlay_mode = 0;
    clear_objects();
    render_game();
}

void main(void) {
    unsigned char enter_edge;
    unsigned char r_edge;
    init_hardware();
    show_title();
    for (;;) {
        wait_vbl();
        read_input();
        enter_edge = input_enter && !previous_enter;
        r_edge = input_r && !previous_r;
        if (state == STATE_TITLE) {
            if (enter_edge) {
                start_game();
            }
        } else if (state == STATE_PLAY) {
            if (enter_edge) {
                paused = !paused;
            }
            if (r_edge) {
                start_game();
            } else {
                if (!paused) {
                    update_game();
                }
                render_game();
            }
        } else {
            if (enter_edge) {
                show_title();
            }
            if (r_edge) {
                start_game();
            } else {
                render_game();
            }
        }
        previous_enter = input_enter;
        previous_r = input_r;
    }
}

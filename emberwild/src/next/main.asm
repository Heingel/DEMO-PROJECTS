org $C000
start:
    call init_next
    call show_title
main_loop:
    call wait_vbl
    call read_input
    call compute_edges
    ld a,(state)
    or a
    jr z,main_title
    cp 1
    jr z,main_play
    jr main_end
main_title:
    ld a,(enter_edge)
    or a
    jr z,main_previous
    call start_game
    jr main_previous
main_play:
    ld a,(enter_edge)
    or a
    jr z,play_no_enter
    ld a,(paused)
    xor 1
    ld (paused),a
play_no_enter:
    ld a,(r_edge)
    or a
    jr z,play_no_r
    call start_game
    jr main_previous
play_no_r:
    ld a,(paused)
    or a
    jr nz,play_render
    call update_game
play_render:
    call render_frame
    jr main_previous
main_end:
    ld a,(enter_edge)
    or a
    jr z,end_no_enter
    call show_title
    jr main_previous
end_no_enter:
    ld a,(r_edge)
    or a
    jr z,end_render
    call start_game
    jr main_previous
end_render:
    call render_frame
main_previous:
    ld a,(input_enter)
    ld (previous_enter),a
    ld a,(input_r)
    ld (previous_r),a
    jr main_loop

include "src/next/gfx.asm"
include "src/next/game.asm"
include "src/next/data.asm"

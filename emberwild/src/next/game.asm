shift_right4:
    srl h
    rr l
    srl h
    rr l
    srl h
    rr l
    srl h
    rr l
    ret

update_player_pixels:
    ld hl,(player_x)
    call shift_right4
    ld a,l
    ld (player_px),a
    ld hl,(player_y)
    call shift_right4
    ld a,l
    ld (player_py),a
    ret

object_ptr:
    ld b,a
    ld hl,0
    ld a,b
    or a
    jr z,object_ptr_done
object_ptr_loop:
    ld de,10
    add hl,de
    djnz object_ptr_loop
object_ptr_done:
    ld de,objects
    add hl,de
    ret

object_field:
    ld (nextreg_reg),a
    ld a,b
    ld (nextreg_value),a
    ld a,(nextreg_reg)
    call object_ptr
    ld a,(nextreg_value)
    ld e,a
    ld d,0
    add hl,de
    ld a,(hl)
    ret

set_object_field:
    ld (nextreg_reg),a
    ld a,b
    ld (nextreg_value),a
    ld a,c
    ld (text_char),a
    ld a,(nextreg_reg)
    call object_ptr
    ld a,(nextreg_value)
    ld e,a
    ld d,0
    add hl,de
    ld a,(text_char)
    ld (hl),a
    ret

tile_at:
    cp 160
    jr nc,tile_outside
    ld c,a
    ld a,b
    cp 96
    jr nc,tile_outside
    srl a
    srl a
    srl a
    and $1F
    ld b,a
    ld a,c
    srl a
    srl a
    srl a
    and $1F
    ld c,a
    ld hl,0
    ld a,b
    or a
    jr z,tile_index_done
tile_index_loop:
    ld de,20
    add hl,de
    djnz tile_index_loop
tile_index_done:
    ld a,c
    ld e,a
    ld d,0
    add hl,de
    ld de,map_data
    add hl,de
    ld a,(hl)
    ret
tile_outside:
    ld a,'#'
    ret

blocked:
    call tile_at
    ld b,a
    ld a,'#'
    cp b
    jr z,blocked_yes
    ld a,'~'
    cp b
    jr z,blocked_yes
    xor a
    ret
blocked_yes:
    ld a,1
    ret

box_blocked:
    ld (test_x),a
    ld a,b
    ld (test_y),a
    call blocked
    or a
    jr nz,box_yes
    ld a,(test_y)
    ld b,a
    ld a,(test_x)
    add a,5
    call blocked
    or a
    jr nz,box_yes
    ld a,(test_x)
    ld (test_x),a
    ld a,(test_y)
    add a,5
    ld b,a
    ld a,(test_x)
    call blocked
    or a
    jr nz,box_yes
    ld a,(test_y)
    add a,5
    ld b,a
    ld a,(test_x)
    add a,5
    call blocked
    or a
    jr nz,box_yes
    xor a
    ret
box_yes:
    ld a,1
    ret

set_player_int_box:
    ld a,(player_px)
    inc a
    ld (int_ax),a
    ld a,(player_py)
    inc a
    ld (int_ay),a
    ld a,6
    ld (int_aw),a
    ld (int_ah),a
    ret

set_object_int_box:
    call object_ptr
    ld a,(hl)
    inc hl
    ld (int_bx),a
    ld a,(hl)
    inc hl
    ld (int_by),a
    ld a,(hl)
    inc hl
    ld (int_bw),a
    ld a,(hl)
    ld (int_bh),a
    ret

intersects:
    ld a,(int_bx)
    ld b,a
    ld a,(int_bw)
    add a,b
    ld b,a
    ld a,(int_ax)
    cp b
    jr nc,inter_no
    ld a,(int_ax)
    ld b,a
    ld a,(int_aw)
    add a,b
    ld b,a
    ld a,(int_bx)
    cp b
    jr nc,inter_no
    ld a,(int_by)
    ld b,a
    ld a,(int_bh)
    add a,b
    ld b,a
    ld a,(int_ay)
    cp b
    jr nc,inter_no
    ld a,(int_ay)
    ld b,a
    ld a,(int_ah)
    add a,b
    ld b,a
    ld a,(int_by)
    cp b
    jr nc,inter_no
    ld a,1
    ret
inter_no:
    xor a
    ret

hurt:
    ld a,(invulnerable)
    or a
    ret nz
    ld a,(hearts)
    dec a
    ld (hearts),a
    or a
    jr nz,hurt_reset
    ld a,3
    ld (state),a
    ld a,0
    ld (lose_reason),a
    ret
hurt_reset:
    ld a,120
    ld (invulnerable),a
    ld hl,128
    ld (player_x),hl
    ld (player_y),hl
    ret

move_wisp:
    ld (row_index),a
    or a
    jr z,wisp0_load
    ld a,(wisp_x1)
    ld (current_x),a
    ld a,(wisp_y1)
    ld (current_y),a
    jr wisp_loaded
wisp0_load:
    ld a,(wisp_x0)
    ld (current_x),a
    ld a,(wisp_y0)
    ld (current_y),a
wisp_loaded:
    ld hl,(frame_counter)
    ld a,h
    or l
    and 1
    jr nz,wisp_store
    ld a,(player_px)
    ld b,a
    ld a,(current_x)
    cp b
    jr z,wisp_y_move
    jr c,wisp_x_increment
    ld a,(current_x)
    dec a
    ld (number_value),a
    jr wisp_x_test
wisp_x_increment:
    ld a,(current_x)
    inc a
    ld (number_value),a
wisp_x_test:
    ld a,(current_y)
    ld b,a
    ld a,(number_value)
    call box_blocked
    or a
    jr nz,wisp_y_move
    ld a,(number_value)
    ld (current_x),a
wisp_y_move:
    ld a,(player_py)
    ld b,a
    ld a,(current_y)
    cp b
    jr z,wisp_store
    jr c,wisp_y_increment
    ld a,(current_y)
    dec a
    ld (number_value),a
    jr wisp_y_test
wisp_y_increment:
    ld a,(current_y)
    inc a
    ld (number_value),a
wisp_y_test:
    ld a,(number_value)
    ld b,a
    ld a,(current_x)
    call box_blocked
    or a
    jr nz,wisp_store
    ld a,(number_value)
    ld (current_y),a
wisp_store:
    ld a,(row_index)
    or a
    jr z,wisp0_store
    ld a,(current_x)
    ld (wisp_x1),a
    ld a,(current_y)
    ld (wisp_y1),a
    jr wisp_collision
wisp0_store:
    ld a,(current_x)
    ld (wisp_x0),a
    ld a,(current_y)
    ld (wisp_y0),a
wisp_collision:
    call set_player_int_box
    ld a,(current_x)
    inc a
    ld (int_bx),a
    ld a,(current_y)
    inc a
    ld (int_by),a
    ld a,6
    ld (int_bw),a
    ld (int_bh),a
    call intersects
    or a
    jr z,wisp_done
    call hurt
wisp_done:
    ret

read_row:
    ld (nextreg_reg),a
    ld a,(nextreg_reg)
    ld b,a
    ld c,$FE
    in a,(c)
    ret

key_down:
    ld a,b
    ld (nextreg_value),a
    call read_row
    ld b,a
    ld a,(nextreg_value)
    and b
    jr z,key_yes
    xor a
    ret
key_yes:
    ld a,1
    ret

read_input:
    ld a,0
    ld (input_left),a
    ld (input_right),a
    ld (input_up),a
    ld (input_down),a
    ld (input_enter),a
    ld (input_r),a
    in a,($1F)
    ld b,a
    ld a,b
    and 2
    jr z,input_no_kleft
    ld a,1
    ld (input_left),a
input_no_kleft:
    ld a,b
    and 1
    jr z,input_no_kright
    ld a,1
    ld (input_right),a
input_no_kright:
    ld a,b
    and 4
    jr z,input_no_kdown
    ld a,1
    ld (input_down),a
input_no_kdown:
    ld a,b
    and 8
    jr z,input_no_kup
    ld a,1
    ld (input_up),a
input_no_kup:
    ld a,$FD
    ld b,$01
    call key_down
    or a
    jr z,input_no_q
    ld a,1
    ld (input_left),a
input_no_q:
    ld a,$FE
    ld b,$10
    call key_down
    or a
    jr z,input_no_5
    ld a,1
    ld (input_left),a
input_no_5:
    ld a,$EF
    ld b,$04
    call key_down
    or a
    jr z,input_no_8
    ld a,1
    ld (input_right),a
input_no_8:
    ld a,$EF
    ld b,$08
    call key_down
    or a
    jr z,input_no_7
    ld a,1
    ld (input_up),a
input_no_7:
    ld a,$EF
    ld b,$10
    call key_down
    or a
    jr z,input_no_6
    ld a,1
    ld (input_down),a
input_no_6:
    ld a,$BF
    ld b,$01
    call key_down
    or a
    jr z,input_no_enter
    ld a,1
    ld (input_enter),a
input_no_enter:
    ld a,$FD
    ld b,$08
    call key_down
    or a
    jr z,input_no_r
    ld a,1
    ld (input_r),a
input_no_r:
    ret

update_game:
    ld hl,(frame_counter)
    inc hl
    ld (frame_counter),hl
    ld a,(second_counter)
    inc a
    ld (second_counter),a
    cp 50
    jr nz,update_no_second
    ld a,0
    ld (second_counter),a
    ld a,(time_seconds)
    or a
    jr z,update_time_up
    dec a
    ld (time_seconds),a
    or a
    jr nz,update_no_second
update_time_up:
    ld a,3
    ld (state),a
    ld a,1
    ld (lose_reason),a
    ret
update_no_second:
    ld a,(invulnerable)
    or a
    jr z,update_no_inv
    dec a
    ld (invulnerable),a
update_no_inv:
    ld a,(input_left)
    or a
    jr z,update_no_left
    ld hl,(player_x)
    ld de,10
    or a
    sbc hl,de
    ld (addr_ptr),hl
    call shift_right4
    ld a,l
    ld (number_value),a
    ld a,(player_py)
    ld b,a
    ld a,(number_value)
    call box_blocked
    or a
    jr nz,update_no_left
    ld hl,(addr_ptr)
    ld (player_x),hl
update_no_left:
    ld a,(input_right)
    or a
    jr z,update_no_right
    ld hl,(player_x)
    ld de,10
    add hl,de
    ld (addr_ptr),hl
    call shift_right4
    ld a,l
    ld (number_value),a
    ld a,(player_py)
    ld b,a
    ld a,(number_value)
    call box_blocked
    or a
    jr nz,update_no_right
    ld hl,(addr_ptr)
    ld (player_x),hl
update_no_right:
    ld a,(input_up)
    or a
    jr z,update_no_up
    ld hl,(player_y)
    ld de,10
    or a
    sbc hl,de
    ld (addr_ptr),hl
    call shift_right4
    ld a,l
    ld b,a
    ld a,(player_px)
    call box_blocked
    or a
    jr nz,update_no_up
    ld hl,(addr_ptr)
    ld (player_y),hl
update_no_up:
    ld a,(input_down)
    or a
    jr z,update_no_down
    ld hl,(player_y)
    ld de,10
    add hl,de
    ld (addr_ptr),hl
    call shift_right4
    ld a,l
    ld b,a
    ld a,(player_px)
    call box_blocked
    or a
    jr nz,update_no_down
    ld hl,(addr_ptr)
    ld (player_y),hl
update_no_down:
    call update_player_pixels
    ld a,0
    ld (row_index),a
update_beacon_loop:
    call set_player_int_box
    ld a,(row_index)
    call set_object_int_box
    call intersects
    or a
    jr z,update_beacon_next
    ld a,(row_index)
    ld hl,beacon_lit
    ld e,a
    ld d,0
    add hl,de
    ld a,1
    ld (hl),a
update_beacon_next:
    ld a,(row_index)
    inc a
    ld (row_index),a
    ld b,a
    ld a,3
    cp b
    jr nz,update_beacon_loop
    ld a,0
    ld (row_index),a
update_ember_loop:
    call set_player_int_box
    ld a,(row_index)
    add a,3
    call set_object_int_box
    call intersects
    or a
    jr z,update_ember_next
    ld a,(row_index)
    ld hl,ember_collected
    ld e,a
    ld d,0
    add hl,de
    ld a,1
    ld (hl),a
update_ember_next:
    ld a,(row_index)
    inc a
    ld (row_index),a
    ld b,a
    ld a,3
    cp b
    jr nz,update_ember_loop
    ld a,0
    call move_wisp
    ld a,1
    call move_wisp
    ld a,(state)
    cp 1
    ret nz
    ld a,(beacon_lit)
    or a
    jr z,update_no_win
    ld a,(beacon_lit+1)
    or a
    jr z,update_no_win
    ld a,(beacon_lit+2)
    or a
    jr z,update_no_win
    ld a,(player_px)
    add a,4
    ld b,a
    ld a,b
    cp 5
    jr c,update_no_win
    ld a,b
    cp 20
    jr nc,update_no_win
    ld a,(player_py)
    add a,4
    ld b,a
    ld a,b
    cp 5
    jr c,update_no_win
    ld a,b
    cp 20
    jr nc,update_no_win
    ld a,2
    ld (state),a
update_no_win:
    ret

update_objects:
    ld a,0
    ld (row_index),a
update_object_loop:
    ld a,(row_index)
    cp 3
    jr c,update_object_beacon
    cp 6
    jr c,update_object_ember
    cp 8
    jp c,update_object_wisp
    ld a,(player_px)
    ld c,a
    ld a,(row_index)
    ld b,0
    call set_object_field
    ld a,(row_index)
    ld b,1
    ld a,(player_py)
    ld c,a
    call set_object_field
    ld a,(row_index)
    ld b,8
    ld a,(player_frame)
    ld c,a
    call set_object_field
    ld a,(invulnerable)
    or a
    jr z,update_player_active
    and 4
    jr z,update_player_active
    ld a,0
    jr update_player_active_set
update_player_active:
    ld a,1
update_player_active_set:
    ld c,a
    ld a,(row_index)
    ld b,6
    call set_object_field
    jp update_object_next
update_object_beacon:
    ld a,(row_index)
    ld hl,beacon_lit
    ld e,a
    ld d,0
    add hl,de
    ld a,(hl)
    or a
    jr z,update_beacon_unlit
    ld a,4
    jr update_beacon_sprite
update_beacon_unlit:
    ld a,3
update_beacon_sprite:
    ld c,a
    ld a,(row_index)
    ld b,8
    call set_object_field
    ld a,(row_index)
    ld b,6
    ld a,1
    ld c,a
    call set_object_field
    jp update_object_next
update_object_ember:
    ld a,(row_index)
    sub 3
    ld hl,ember_collected
    ld e,a
    ld d,0
    add hl,de
    ld a,(hl)
    or a
    jr z,update_ember_active
    ld a,0
    jr update_ember_active_set
update_ember_active:
    ld a,1
update_ember_active_set:
    ld c,a
    ld a,(row_index)
    ld b,6
    call set_object_field
    jp update_object_next
update_object_wisp:
    ld a,(row_index)
    sub 6
    or a
    jr z,update_wisp0
    ld a,(wisp_x1)
    ld c,a
    ld a,(row_index)
    ld b,0
    call set_object_field
    ld a,(wisp_y1)
    ld c,a
    ld a,(row_index)
    ld b,1
    call set_object_field
    jr update_wisp_active
update_wisp0:
    ld a,(wisp_x0)
    ld c,a
    ld a,(row_index)
    ld b,0
    call set_object_field
    ld a,(wisp_y0)
    ld c,a
    ld a,(row_index)
    ld b,1
    call set_object_field
update_wisp_active:
    ld a,(row_index)
    ld b,6
    ld a,1
    ld c,a
    call set_object_field
update_object_next:
    ld a,(row_index)
    inc a
    ld (row_index),a
    ld b,a
    ld a,9
    cp b
    jp nz,update_object_loop
    ret

render_restore_object:
    ld (row_index),a
    ld a,(row_index)
    ld b,7
    call object_field
    or a
    ret z
    ld a,(row_index)
    ld b,0
    call object_field
    ld (test_x),a
    ld a,(row_index)
    ld b,4
    call object_field
    ld c,a
    ld a,(test_x)
    cp c
    jr nz,render_restore_needed
    ld a,(row_index)
    ld b,1
    call object_field
    ld (test_y),a
    ld a,(row_index)
    ld b,5
    call object_field
    ld c,a
    ld a,(test_y)
    cp c
    jr nz,render_restore_needed
    ld a,(row_index)
    ld b,8
    call object_field
    ld (number_value),a
    ld a,(row_index)
    ld b,9
    call object_field
    ld c,a
    ld a,(number_value)
    cp c
    jr z,render_restore_done
render_restore_needed:
    ld a,(row_index)
    ld b,4
    call object_field
    add a,48
    ld (rect_x),a
    ld a,(row_index)
    ld b,5
    call object_field
    add a,48
    ld (rect_y),a
    ld a,(row_index)
    ld b,2
    call object_field
    ld (rect_w),a
    ld a,(row_index)
    ld b,3
    call object_field
    ld (rect_h),a
    call restore_rect
render_restore_done:
    ret

render_draw_object:
    ld (row_index),a
    ld a,(row_index)
    ld b,6
    call object_field
    or a
    jr z,render_draw_inactive
    ld a,(row_index)
    ld b,0
    call object_field
    add a,48
    ld (sprite_x),a
    ld a,(row_index)
    ld b,1
    call object_field
    add a,48
    ld (sprite_y),a
    ld a,(row_index)
    ld b,2
    call object_field
    ld (sprite_w),a
    ld a,(row_index)
    ld b,3
    call object_field
    ld (sprite_h),a
    ld a,(row_index)
    ld b,8
    call object_field
    ld (sprite_id),a
    call draw_sprite
    ld a,(row_index)
    ld b,0
    call object_field
    ld c,a
    ld a,(row_index)
    ld b,4
    call set_object_field
    ld a,(row_index)
    ld b,1
    call object_field
    ld c,a
    ld a,(row_index)
    ld b,5
    call set_object_field
    ld a,(row_index)
    ld b,7
    ld a,1
    ld c,a
    call set_object_field
    ld a,(row_index)
    ld b,8
    call object_field
    ld c,a
    ld a,(row_index)
    ld b,9
    call set_object_field
    ret
render_draw_inactive:
    ld a,(row_index)
    ld b,7
    ld a,0
    ld c,a
    call set_object_field
    ret

render_objects:
    ld a,0
    ld (row_index),a
render_restore_loop:
    ld a,(row_index)
    call render_restore_object
    ld a,(row_index)
    inc a
    ld (row_index),a
    ld b,a
    ld a,9
    cp b
    jr nz,render_restore_loop
    ld a,0
    ld (row_index),a
render_draw_loop:
    ld a,(row_index)
    call render_draw_object
    ld a,(row_index)
    inc a
    ld (row_index),a
    ld b,a
    ld a,9
    cp b
    jr nz,render_draw_loop
    ret

set_text:
    ld (text_ptr),hl
    ld (text_x),a
    ld a,b
    ld (text_y),a
    ld a,c
    ld (text_scale),a
    ld a,d
    ld (text_color),a
    ret

compute_hud_signature:
    ld a,0
    ld (test_result),a
    ld (test_x),a
    ld a,0
    ld (row_index),a
    ld b,3
hud_sig_lit_loop:
    ld a,(row_index)
    ld hl,beacon_lit
    ld e,a
    ld d,0
    add hl,de
    ld a,(hl)
    ld c,a
    ld a,(test_result)
    add a,c
    ld (test_result),a
    ld a,(row_index)
    inc a
    ld (row_index),a
    djnz hud_sig_lit_loop
    ld a,0
    ld (row_index),a
    ld b,3
hud_sig_ember_loop:
    ld a,(row_index)
    ld hl,ember_collected
    ld e,a
    ld d,0
    add hl,de
    ld a,(hl)
    ld c,a
    ld a,(test_x)
    add a,c
    ld (test_x),a
    ld a,(row_index)
    inc a
    ld (row_index),a
    djnz hud_sig_ember_loop
    ld a,(test_x)
    add a,a
    add a,a
    ld b,a
    ld a,(test_result)
    or b
    ld b,a
    ld a,(hearts)
    add a,a
    add a,a
    add a,a
    add a,a
    or b
    ld l,a
    ld a,(time_seconds)
    ld h,a
    ld (addr_ptr),hl
    ld hl,(hud_signature)
    ld de,(addr_ptr)
    or a
    sbc hl,de
    jr z,hud_sig_same
    ld hl,(addr_ptr)
    ld (hud_signature),hl
    ld a,1
    ret
hud_sig_same:
    xor a
    ret

draw_hud:
    call compute_hud_signature
    or a
    ret z
    ld a,0
    ld (rect_x),a
    ld a,30
    ld (rect_y),a
    ld a,140
    ld (rect_w),a
    ld a,8
    ld (rect_h),a
    call restore_rect
    ld hl,text_hud_b
    ld a,4
    ld b,30
    ld c,1
    ld d,7
    call set_text
    call draw_text
    ld a,(test_result)
    ld (number_value),a
    ld a,10
    ld (text_x),a
    call draw_uint
    ld hl,text_slash
    ld a,16
    ld b,30
    ld c,1
    ld d,2
    call set_text
    call draw_text
    ld hl,text_three
    ld a,22
    ld b,30
    ld c,1
    ld d,2
    call set_text
    call draw_text
    ld hl,text_hud_e
    ld a,30
    ld b,30
    ld c,1
    ld d,7
    call set_text
    call draw_text
    ld a,(test_x)
    ld (number_value),a
    ld a,36
    ld (text_x),a
    call draw_uint
    ld hl,text_hud_v
    ld a,46
    ld b,30
    ld c,1
    ld d,7
    call set_text
    call draw_text
    ld a,(hearts)
    ld (number_value),a
    ld a,52
    ld (text_x),a
    call draw_uint
    ld hl,text_hud_t
    ld a,62
    ld b,30
    ld c,1
    ld d,7
    call set_text
    call draw_text
    ld a,(time_seconds)
    ld (number_value),a
    ld a,68
    ld (text_x),a
    call draw_uint
    ret

draw_message:
    ld a,(paused)
    or a
    jr z,message_check_end
    ld a,(state)
    cp 1
    ret nz
    ld hl,text_pause
    ld a,99
    ld b,70
    ld c,2
    ld d,7
    call set_text
    call draw_text
    ret
message_check_end:
    ld a,(state)
    cp 2
    jr z,message_win
    cp 3
    ret nz
    ld a,(lose_reason)
    or a
    jr z,message_lose
    ld hl,text_time
    ld a,77
    ld b,184
    ld c,1
    ld d,7
    call set_text
    call draw_text
    ret
message_win:
    ld hl,text_win
    ld a,83
    ld b,184
    ld c,1
    ld d,7
    call set_text
    call draw_text
    ret
message_lose:
    ld hl,text_lose
    ld a,101
    ld b,184
    ld c,1
    ld d,7
    call set_text
    call draw_text
    ret

update_message:
    ld a,0
    ld (test_result),a
    ld a,(state)
    cp 2
    jr z,message_desired_end
    cp 3
    jr z,message_desired_end
    ld a,(paused)
    or a
    jr z,message_desired_done
    ld a,1
    ld (test_result),a
    jr message_desired_done
message_desired_end:
    ld a,2
    ld (test_result),a
message_desired_done:
    ld a,(test_result)
    ld b,a
    ld a,(message_shown)
    cp b
    ret z
    ld a,0
    ld (rect_x),a
    ld a,70
    ld (rect_y),a
    ld a,255
    ld (rect_w),a
    ld a,24
    ld (rect_h),a
    call restore_rect
    ld a,160
    ld (rect_y),a
    ld a,32
    ld (rect_h),a
    call restore_rect
    ld a,(test_result)
    ld (message_shown),a
    or a
    ret z
    call draw_message
    ret

render_frame:
    call update_objects
    call render_objects
    call draw_hud
    call update_message
    ret

show_title:
    ld a,0
    ld (state),a
    ld (message_shown),a
    call clear_layer2
    ld hl,text_title
    ld a,20
    ld b,20
    ld c,4
    ld d,7
    call set_text
    call draw_text
    ld hl,text_subtitle
    ld a,21
    ld b,58
    ld c,2
    ld d,8
    call set_text
    call draw_text
    ld hl,text_story1
    ld a,27
    ld b,88
    ld c,2
    ld d,1
    call set_text
    call draw_text
    ld hl,text_story2
    ld a,32
    ld b,112
    ld c,1
    ld d,7
    call set_text
    call draw_text
    ld hl,text_story3
    ld a,32
    ld b,124
    ld c,1
    ld d,7
    call set_text
    call draw_text
    ld hl,text_story4
    ld a,24
    ld b,136
    ld c,1
    ld d,7
    call set_text
    call draw_text
    ld hl,text_prompt
    ld a,32
    ld b,164
    ld c,1
    ld d,8
    call set_text
    call draw_text
    ld hl,text_controls
    ld a,48
    ld b,180
    ld c,1
    ld d,2
    call set_text
    call draw_text
    ret

start_game:
    ld hl,objects_template
    ld de,objects
    ld bc,90
    ldir
    ld hl,128
    ld (player_x),hl
    ld (player_y),hl
    ld a,136
    ld (wisp_x0),a
    ld a,8
    ld (wisp_y0),a
    ld a,24
    ld (wisp_x1),a
    ld a,64
    ld (wisp_y1),a
    ld hl,beacon_lit
    ld a,0
    ld (hl),a
    inc hl
    ld (hl),a
    inc hl
    ld (hl),a
    inc hl
    ld (hl),a
    inc hl
    ld (hl),a
    inc hl
    ld (hl),a
    inc hl
    ld (hl),a
    ld a,3
    ld (hearts),a
    ld a,0
    ld (invulnerable),a
    ld (second_counter),a
    ld (player_frame),a
    ld (frame_counter),a
    ld (frame_counter+1),a
    ld a,120
    ld (time_seconds),a
    ld a,0
    ld (paused),a
    ld (message_shown),a
    ld a,1
    ld (state),a
    ld hl,$FFFF
    ld (hud_signature),hl
    ld a,$54
    ld b,2
    call write_nextreg
    ld a,$55
    ld b,3
    call write_nextreg
    ld bc,$123B
    ld a,$C3
    out (c),a
    call decompress_game
    ld bc,$123B
    ld a,$CB
    out (c),a
    call decompress_game
    ld a,$50
    ld b,38
    call write_nextreg
    ld a,$51
    ld b,39
    call write_nextreg
    ld a,$52
    ld b,40
    call write_nextreg
    ld a,$53
    ld b,41
    call write_nextreg
    ld a,$54
    ld b,42
    call write_nextreg
    ld a,$55
    ld b,43
    call write_nextreg
    ld a,$56
    ld b,0
    call write_nextreg
    ld a,$57
    ld b,1
    call write_nextreg
    ld bc,$123B
    ld a,$C3
    out (c),a
    call update_player_pixels
    call render_frame
    ret

compute_edges:
    ld a,(input_enter)
    or a
    jr z,edges_no_enter
    ld a,(previous_enter)
    or a
    jr nz,edges_no_enter
    ld a,1
    ld (enter_edge),a
    jr edges_enter_done
edges_no_enter:
    ld a,0
    ld (enter_edge),a
edges_enter_done:
    ld a,(input_r)
    or a
    jr z,edges_no_r
    ld a,(previous_r)
    or a
    jr nz,edges_no_r
    ld a,1
    ld (r_edge),a
    jr edges_r_done
edges_no_r:
    ld a,0
    ld (r_edge),a
edges_r_done:
    ret

write_nextreg:
    ld (nextreg_reg),a
    ld a,b
    ld (nextreg_value),a
    ld a,(nextreg_reg)
    ld bc,$243B
    out (c),a
    ld a,(nextreg_value)
    ld bc,$253B
    out (c),a
    ret

read_nextreg:
    ld (nextreg_reg),a
    ld a,(nextreg_reg)
    ld bc,$243B
    out (c),a
    ld bc,$253B
    in a,(c)
    ret

init_next:
    di
    ld a,$07
    ld b,$33
    call write_nextreg
    ld a,$70
    ld b,0
    call write_nextreg
    ld a,$12
    ld b,16
    call write_nextreg
    ld a,$13
    ld b,19
    call write_nextreg
    ld a,$18
    ld b,0
    call write_nextreg
    ld a,$18
    ld b,255
    call write_nextreg
    ld a,$18
    ld b,0
    call write_nextreg
    ld a,$18
    ld b,191
    call write_nextreg
    ld a,$43
    ld b,$10
    call write_nextreg
    ld a,$40
    ld b,0
    call write_nextreg
    ld hl,palette9
    ld a,16
    ld (palette_count),a
palette_loop:
    ld a,(hl)
    inc hl
    ld b,a
    ld a,$44
    call write_nextreg
    ld a,(hl)
    inc hl
    ld b,a
    ld a,$44
    call write_nextreg
    ld a,(palette_count)
    dec a
    ld (palette_count),a
    jr nz,palette_loop
    ld a,$54
    ld b,2
    call write_nextreg
    ld a,$55
    ld b,3
    call write_nextreg
    ld bc,$123B
    ld a,$C3
    out (c),a
    ret

decompress_game:
    ld hl,$8000
    ld de,0
    ld bc,49152
decompress_loop:
    ld a,b
    or c
    jr z,decompress_done
    ld a,(hl)
    inc hl
    ld (rle_run),a
    ld a,(hl)
    inc hl
    ld (rle_value),a
decompress_run:
    ld a,(rle_value)
    ld (de),a
    inc de
    dec bc
    ld a,(rle_run)
    dec a
    ld (rle_run),a
    jr nz,decompress_run
    jr decompress_loop
decompress_done:
    ret

clear_layer2:
    ld bc,$123B
    ld a,$C3
    out (c),a
    ld hl,0
    ld bc,49152
clear_loop:
    ld (hl),0
    inc hl
    dec bc
    ld a,b
    or c
    jr nz,clear_loop
    ret

restore_rect:
    ld a,(rect_x)
    ld (current_x),a
    ld a,(rect_y)
    ld (current_y),a
restore_row:
    ld a,(current_x)
    ld l,a
    ld a,(current_y)
    ld h,a
    ld (addr_ptr),hl
    ld a,(rect_w)
    ld b,a
restore_bytes:
    ld hl,(addr_ptr)
    ld a,(hl)
    ld (hl),a
    inc hl
    ld (addr_ptr),hl
    djnz restore_bytes
    ld a,(current_y)
    inc a
    ld (current_y),a
    ld a,(rect_h)
    dec a
    ld (rect_h),a
    jr nz,restore_row
    ret

mul_scale:
    ld l,0
    ld h,0
    ld b,a
    ld a,(text_scale)
    ld c,a
mul_loop:
    ld a,l
    add a,c
    ld l,a
    jr nc,mul_no_carry
    inc h
mul_no_carry:
    djnz mul_loop
    ret

draw_scaled_pixel:
    ld a,0
    ld (scale_y),a
scaled_y_loop:
    ld a,0
    ld (scale_x),a
scaled_x_loop:
    ld a,(current_y)
    ld b,a
    ld a,(scale_y)
    add a,b
    ld h,a
    ld a,(current_x)
    ld b,a
    ld a,(scale_x)
    add a,b
    ld l,a
    ld a,(text_color)
    ld (hl),a
    ld a,(scale_x)
    inc a
    ld (scale_x),a
    ld b,a
    ld a,(text_scale)
    cp b
    jr nz,scaled_x_loop
    ld a,(scale_y)
    inc a
    ld (scale_y),a
    ld b,a
    ld a,(text_scale)
    cp b
    jr nz,scaled_y_loop
    ret

draw_char:
    ld a,(text_char)
    ld hl,font_index
    ld e,a
    ld d,0
    add hl,de
    ld a,(hl)
    cp 255
    jr nz,char_index_ok
    ld a,'?'
    ld hl,font_index
    ld e,a
    ld d,0
    add hl,de
    ld a,(hl)
char_index_ok:
    ld (glyph_index),a
    ld l,a
    ld h,0
    push hl
    pop de
    add hl,hl
    add hl,hl
    add hl,hl
    or a
    sbc hl,de
    ld de,font_data
    add hl,de
    ld (sprite_ptr),hl
    ld a,0
    ld (row_index),a
char_row:
    ld hl,(sprite_ptr)
    ld a,(hl)
    inc hl
    ld (sprite_ptr),hl
    ld (glyph_bits),a
    ld a,0
    ld (column_index),a
char_column:
    ld a,(glyph_bits)
    and $10
    jr z,char_next_column
    ld a,(column_index)
    call mul_scale
    ld a,(text_x)
    add a,l
    ld (current_x),a
    ld a,(row_index)
    call mul_scale
    ld a,(text_y)
    add a,l
    ld (current_y),a
    call draw_scaled_pixel
char_next_column:
    ld a,(glyph_bits)
    add a,a
    ld (glyph_bits),a
    ld a,(column_index)
    inc a
    ld (column_index),a
    ld b,a
    ld a,5
    cp b
    jr nz,char_column
    ld a,(row_index)
    inc a
    ld (row_index),a
    ld b,a
    ld a,7
    cp b
    jr nz,char_row
    ret

draw_text:
    ld hl,(text_ptr)
    ld a,(hl)
    inc hl
    ld (text_ptr),hl
    or a
    ret z
    ld (text_char),a
    call draw_char
    ld a,6
    call mul_scale
    ld a,(text_x)
    add a,l
    ld (text_x),a
    jr draw_text

draw_sprite:
    ld a,(sprite_id)
    ld l,a
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    ld de,sprite_data
    add hl,de
    ld (sprite_ptr),hl
    ld a,0
    ld (row_index),a
    ld a,(sprite_y)
    ld (current_y),a
sprite_row:
    ld a,(sprite_x)
    ld (current_x),a
    ld a,(sprite_w)
    ld (column_index),a
sprite_column:
    ld hl,(sprite_ptr)
    ld a,(hl)
    inc hl
    ld (sprite_ptr),hl
    or a
    jr z,sprite_next_column
    dec a
    ld hl,semantic_colors
    ld e,a
    ld d,0
    add hl,de
    ld a,(hl)
    ld (glyph_bits),a
    ld a,(current_y)
    ld h,a
    ld a,(current_x)
    ld l,a
    ld a,(glyph_bits)
    ld (hl),a
sprite_next_column:
    ld a,(current_x)
    inc a
    ld (current_x),a
    ld a,(column_index)
    dec a
    ld (column_index),a
    jr nz,sprite_column
    ld a,(sprite_x)
    ld (current_x),a
    ld a,(current_y)
    inc a
    ld (current_y),a
    ld a,(row_index)
    inc a
    ld (row_index),a
    ld b,a
    ld a,(sprite_h)
    cp b
    jr nz,sprite_row
    ret

draw_uint:
    ld a,0
    ld (digit_count),a
    ld a,(number_value)
    or a
    jr nz,uint_divide_start
    ld a,'0'
    ld (text_char),a
    call draw_char
    ret
uint_divide_start:
    ld a,(number_value)
    ld b,a
    ld c,0
uint_divide:
    ld a,b
    sub 10
    jr c,uint_divide_done
    ld b,a
    inc c
    jr uint_divide
uint_divide_done:
    ld hl,digits
    ld a,(digit_count)
    ld e,a
    ld d,0
    add hl,de
    ld a,b
    add a,'0'
    ld (hl),a
    ld a,(digit_count)
    inc a
    ld (digit_count),a
    ld a,c
    ld (number_value),a
    or a
    jr nz,uint_divide_start
uint_output:
    ld a,(digit_count)
    or a
    ret z
    dec a
    ld (digit_count),a
    ld hl,digits
    ld e,a
    ld d,0
    add hl,de
    ld a,(hl)
    ld (text_char),a
    call draw_char
    ld a,6
    call mul_scale
    ld a,(text_x)
    add a,l
    ld (text_x),a
    jr uint_output

wait_vbl:
    ld bc,14300
wait_delay:
    dec bc
    ld a,b
    or c
    jr nz,wait_delay
    ret

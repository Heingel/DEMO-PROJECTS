zp_source = $A0
zp_dest = $A2
zp_count = $A4
zp_ptr = $A6
zp_tmp = $A8
zp_plot_x = $AA
zp_plot_y = $AB
zp_plot_value = $AC
zp_mask = $AD
zp_inv_mask = $AE
zp_shifted = $AF
zp_pos = $B0
zp_sprite_source = $B2
zp_sprite_row = $B4
zp_sprite_col = $B5
zp_restore_src_row = $B6
zp_restore_dst_row = $B8
zp_restore_src = $BA
zp_restore_dst = $BC
zp_restore_cell_x = $BE
zp_restore_cell_y = $BF
zp_restore_x0 = $C0
zp_restore_x1 = $C1
zp_restore_x_stop = $C2
zp_restore_y0 = $C3
zp_restore_y1 = $C4
zp_restore_y_stop = $C5
zp_glyph_index = $C6
zp_font_pointer = $C8
zp_char_row = $CA
zp_char_row_y = $CB
zp_char_col = $CC
zp_char_col_x = $CD
zp_char_sx = $CE
zp_char_sy = $CF
zp_glyph_bits = $D0
zp_glyph_mask = $D1

.macro ENTER
    pha
    txa
    pha
    tya
    pha
.endmacro

.macro LEAVE
    pla
    tay
    pla
    tax
    pla
    rts
.endmacro

.import _fast_source_a, _fast_source_b, _fast_source_c
.import _fast_sprite_pointer, _fast_x, _fast_y
.import _fast_rect_x, _fast_rect_y, _fast_rect_width, _fast_rect_height
.import _fast_width, _fast_height, _fast_scale, _fast_semantic
.import _fast_char
.import _bg_bitmap, _font_index, _font_data
.export _fast_copy_screen, _fast_restore_rect, _fast_draw_sprite
.export _fast_draw_char

.segment "RODATA"
bitmap_rows:
    .word $E000+0*320
    .word $E000+1*320
    .word $E000+2*320
    .word $E000+3*320
    .word $E000+4*320
    .word $E000+5*320
    .word $E000+6*320
    .word $E000+7*320
    .word $E000+8*320
    .word $E000+9*320
    .word $E000+10*320
    .word $E000+11*320
    .word $E000+12*320
    .word $E000+13*320
    .word $E000+14*320
    .word $E000+15*320
    .word $E000+16*320
    .word $E000+17*320
    .word $E000+18*320
    .word $E000+19*320
    .word $E000+20*320
    .word $E000+21*320
    .word $E000+22*320
    .word $E000+23*320
    .word $E000+24*320
row_offsets:
    .word 0*320
    .word 1*320
    .word 2*320
    .word 3*320
    .word 4*320
    .word 5*320
    .word 6*320
    .word 7*320
    .word 8*320
    .word 9*320
    .word 10*320
    .word 11*320
    .word 12*320
    .word 13*320
    .word 14*320
    .word 15*320
    .word 16*320
    .word 17*320
    .word 18*320
    .word 19*320
    .word 20*320
    .word 21*320
    .word 22*320
    .word 23*320
    .word 24*320
cell_offsets:
    .word 0*8
    .word 1*8
    .word 2*8
    .word 3*8
    .word 4*8
    .word 5*8
    .word 6*8
    .word 7*8
    .word 8*8
    .word 9*8
    .word 10*8
    .word 11*8
    .word 12*8
    .word 13*8
    .word 14*8
    .word 15*8
    .word 16*8
    .word 17*8
    .word 18*8
    .word 19*8
    .word 20*8
    .word 21*8
    .word 22*8
    .word 23*8
    .word 24*8
    .word 25*8
    .word 26*8
    .word 27*8
    .word 28*8
    .word 29*8
    .word 30*8
    .word 31*8
    .word 32*8
    .word 33*8
    .word 34*8
    .word 35*8
    .word 36*8
    .word 37*8
    .word 38*8
    .word 39*8
font_offsets:
    .word _font_data+0*7
    .word _font_data+1*7
    .word _font_data+2*7
    .word _font_data+3*7
    .word _font_data+4*7
    .word _font_data+5*7
    .word _font_data+6*7
    .word _font_data+7*7
    .word _font_data+8*7
    .word _font_data+9*7
    .word _font_data+10*7
    .word _font_data+11*7
    .word _font_data+12*7
    .word _font_data+13*7
    .word _font_data+14*7
    .word _font_data+15*7
    .word _font_data+16*7
    .word _font_data+17*7
    .word _font_data+18*7
    .word _font_data+19*7
    .word _font_data+20*7
    .word _font_data+21*7
    .word _font_data+22*7
    .word _font_data+23*7
    .word _font_data+24*7
    .word _font_data+25*7
    .word _font_data+26*7
    .word _font_data+27*7
    .word _font_data+28*7
    .word _font_data+29*7
    .word _font_data+30*7
    .word _font_data+31*7
    .word _font_data+32*7
    .word _font_data+33*7
    .word _font_data+34*7
    .word _font_data+35*7
    .word _font_data+36*7
    .word _font_data+37*7
    .word _font_data+38*7
    .word _font_data+39*7
    .word _font_data+40*7
    .word _font_data+41*7
    .word _font_data+42*7
    .word _font_data+43*7
plot_masks:
    .byte $C0, $30, $0C, $03
plot_inv_masks:
    .byte $3F, $CF, $F3, $FC
plot_values:
    .byte $00, $40, $80, $C0
    .byte $00, $10, $20, $30
    .byte $00, $04, $08, $0C
    .byte $00, $01, $02, $03

.segment "CODE"

copy_block:
    ldy #$00
copy_next:
    lda zp_count
    ora zp_count+1
    beq copy_done
    lda (zp_source),y
    sta (zp_dest),y
    iny
    bne copy_count
    inc zp_source+1
    inc zp_dest+1
copy_count:
    lda zp_count
    bne copy_decrement
    dec zp_count+1
copy_decrement:
    dec zp_count
    jmp copy_next
copy_done:
    rts

_fast_copy_screen:
    ENTER
    lda _fast_source_a
    sta zp_source
    lda _fast_source_a+1
    sta zp_source+1
    lda #$00
    sta zp_dest
    lda #$E0
    sta zp_dest+1
    lda #$40
    sta zp_count
    lda #$1F
    sta zp_count+1
    jsr copy_block
    lda _fast_source_b
    sta zp_source
    lda _fast_source_b+1
    sta zp_source+1
    lda #$00
    sta zp_dest
    lda #$C0
    sta zp_dest+1
    lda #$E8
    sta zp_count
    lda #$03
    sta zp_count+1
    jsr copy_block
    lda _fast_source_c
    sta zp_source
    lda _fast_source_c+1
    sta zp_source+1
    lda #$00
    sta zp_dest
    lda #$D8
    sta zp_dest+1
    lda #$E8
    sta zp_count
    lda #$03
    sta zp_count+1
    jsr copy_block
    LEAVE

plot:
    ENTER
    lda zp_plot_y
    lsr a
    lsr a
    lsr a
    asl a
    tay
    lda bitmap_rows,y
    sta zp_ptr
    lda bitmap_rows+1,y
    sta zp_ptr+1
    lda zp_plot_x
    lsr a
    lsr a
    asl a
    tay
    lda cell_offsets,y
    clc
    adc zp_ptr
    sta zp_ptr
    lda cell_offsets+1,y
    adc zp_ptr+1
    sta zp_ptr+1
    lda zp_plot_y
    and #$07
    clc
    adc zp_ptr
    sta zp_ptr
    bcc plot_no_carry
    inc zp_ptr+1
plot_no_carry:
    lda zp_plot_x
    and #$03
    tay
    lda plot_masks,y
    sta zp_mask
    lda plot_inv_masks,y
    sta zp_inv_mask
    lda zp_plot_x
    and #$03
    asl a
    asl a
    clc
    adc zp_plot_value
    tay
    lda plot_values,y
    sta zp_shifted
    ldy #$00
    lda (zp_ptr),y
    and zp_inv_mask
    ora zp_shifted
    sta (zp_ptr),y
    LEAVE

_fast_draw_sprite:
    ENTER
    lda _fast_sprite_pointer
    sta zp_sprite_source
    lda _fast_sprite_pointer+1
    sta zp_sprite_source+1
    lda #$00
    sta zp_sprite_row
ds_row:
    lda zp_sprite_row
    cmp _fast_height
    bcs ds_done
ds_next_col:
    lda #$00
    sta zp_sprite_col
ds_col:
    ldy zp_sprite_col
    lda (zp_sprite_source),y
    beq ds_advance_col
    sta zp_plot_value
    lda _fast_x
    clc
    adc zp_sprite_col
    sta zp_plot_x
    lda _fast_y
    clc
    adc zp_sprite_row
    clc
    adc #$28
    sta zp_plot_y
    jsr plot
ds_advance_col:
    inc zp_sprite_col
    lda zp_sprite_col
    cmp _fast_width
    bne ds_col
    lda zp_sprite_source
    clc
    adc _fast_width
    sta zp_sprite_source
    bcc ds_source_ready
    inc zp_sprite_source+1
ds_source_ready:
    inc zp_sprite_row
    jmp ds_row
ds_done:
    LEAVE

_fast_restore_rect:
    ENTER
    lda _fast_rect_x
    lsr a
    lsr a
    sta zp_restore_x0
    lda _fast_rect_x
    clc
    adc _fast_rect_width
    sec
    sbc #$01
    lsr a
    lsr a
    sta zp_restore_x1
    clc
    adc #$01
    sta zp_restore_x_stop
    lda _fast_rect_y
    lsr a
    lsr a
    lsr a
    sta zp_restore_y0
    lda _fast_rect_y
    clc
    adc _fast_rect_height
    sec
    sbc #$01
    lsr a
    lsr a
    lsr a
    sta zp_restore_y1
    clc
    adc #$01
    sta zp_restore_y_stop
    lda zp_restore_y0
    sta zp_restore_cell_y
rr_row:
    lda zp_restore_cell_y
    asl a
    tay
    lda bitmap_rows,y
    sta zp_restore_dst_row
    lda bitmap_rows+1,y
    sta zp_restore_dst_row+1
    lda row_offsets,y
    sta zp_tmp
    lda row_offsets+1,y
    sta zp_tmp+1
    lda _bg_bitmap
    clc
    adc zp_tmp
    sta zp_restore_src_row
    lda _bg_bitmap+1
    adc zp_tmp+1
    sta zp_restore_src_row+1
    lda zp_restore_x0
    sta zp_restore_cell_x
rr_cell:
    lda zp_restore_cell_x
    asl a
    tay
    lda cell_offsets,y
    sta zp_tmp
    lda cell_offsets+1,y
    sta zp_tmp+1
    lda zp_restore_src_row
    clc
    adc zp_tmp
    sta zp_restore_src
    lda zp_restore_src_row+1
    adc zp_tmp+1
    sta zp_restore_src+1
    lda zp_restore_dst_row
    clc
    adc zp_tmp
    sta zp_restore_dst
    lda zp_restore_dst_row+1
    adc zp_tmp+1
    sta zp_restore_dst+1
    ldy #$00
rr_copy:
    lda (zp_restore_src),y
    sta (zp_restore_dst),y
    iny
    cpy #$08
    bne rr_copy
    inc zp_restore_cell_x
    lda zp_restore_cell_x
    cmp zp_restore_x_stop
    bne rr_cell
    inc zp_restore_cell_y
    lda zp_restore_cell_y
    cmp zp_restore_y_stop
    bne rr_row
    LEAVE

_fast_draw_char:
    ENTER
    lda _fast_char
    tay
    lda _font_index,y
    sta zp_glyph_index
    cmp #$FF
    bne dc_index_ready
    lda #$3F
    tay
    lda _font_index,y
    sta zp_glyph_index
dc_index_ready:
    lda zp_glyph_index
    asl a
    tay
    lda font_offsets,y
    sta zp_font_pointer
    lda font_offsets+1,y
    sta zp_font_pointer+1
    lda #$00
    sta zp_char_row
    lda _fast_y
    sta zp_char_row_y
dc_row:
    lda zp_char_row
    cmp #$07
    bcs dc_done
    ldy zp_char_row
    lda (zp_font_pointer),y
    sta zp_glyph_bits
    lda #$10
    sta zp_glyph_mask
    lda _fast_x
    sta zp_char_col_x
    lda #$00
    sta zp_char_col
dc_col:
    lda zp_char_col
    cmp #$05
    bcs dc_next_row
    lda zp_glyph_bits
    and zp_glyph_mask
    beq dc_advance_col
    lda #$00
    sta zp_char_sy
dc_sy:
    lda zp_char_sy
    cmp _fast_scale
    bcs dc_advance_col
    lda #$00
    sta zp_char_sx
dc_sx:
    lda zp_char_sx
    cmp _fast_scale
    bcs dc_next_sy
    lda zp_char_col_x
    clc
    adc zp_char_sx
    sta zp_plot_x
    lda zp_char_row_y
    clc
    adc zp_char_sy
    sta zp_plot_y
    lda _fast_semantic
    sta zp_plot_value
    jsr plot
    inc zp_char_sx
    jmp dc_sx
dc_next_sy:
    inc zp_char_sy
    jmp dc_sy
dc_advance_col:
    lda zp_char_col_x
    clc
    adc _fast_scale
    sta zp_char_col_x
    inc zp_char_col
    lsr zp_glyph_mask
    jmp dc_col
dc_next_row:
    lda zp_char_row_y
    clc
    adc _fast_scale
    sta zp_char_row_y
    inc zp_char_row
    jmp dc_row
dc_done:
    LEAVE

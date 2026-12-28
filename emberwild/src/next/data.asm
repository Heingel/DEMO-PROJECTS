map_data:
    incbin "assets/generated/map.bin"
font_data:
    incbin "assets/generated/font.bin"
font_index:
    incbin "assets/generated/font_index.bin"
sprite_data:
    incbin "assets/generated/sprites.bin"
palette9:
    incbin "assets/generated/palette9.bin"
semantic_colors:
    defb 8,2,7

objects_template:
    defb 112,16,8,8,0,0,1,0,3,0
    defb 16,32,8,8,0,0,1,0,3,0
    defb 120,64,8,8,0,0,1,0,3,0
    defb 26,58,4,4,0,0,1,0,5,0
    defb 122,74,4,4,0,0,1,0,5,0
    defb 66,82,4,4,0,0,1,0,5,0
    defb 136,8,8,8,0,0,1,0,2,0
    defb 24,64,8,8,0,0,1,0,2,0
    defb 8,8,8,8,0,0,1,0,0,0
objects:
    defs 90

state:
    defb 0
message_shown:
    defb 0
hud_signature:
    defw 0
paused:
    defb 0
lose_reason:
    defb 0
player_x:
    defw 0
player_y:
    defw 0
wisp_x0:
    defb 0
wisp_y0:
    defb 0
wisp_x1:
    defb 0
wisp_y1:
    defb 0
beacon_lit:
    defb 0,0,0
ember_collected:
    defb 0,0,0
hearts:
    defb 3
invulnerable:
    defb 0
time_seconds:
    defb 120
second_counter:
    defb 0
frame_counter:
    defw 0
player_frame:
    defb 0
start_center_x:
    defb 12
start_center_y:
    defb 12
input_left:
    defb 0
input_right:
    defb 0
input_up:
    defb 0
input_down:
    defb 0
input_enter:
    defb 0
input_r:
    defb 0
previous_enter:
    defb 0
previous_r:
    defb 0
rect_x:
    defb 0
rect_y:
    defb 0
rect_w:
    defb 0
rect_h:
    defb 0
sprite_x:
    defb 0
sprite_y:
    defb 0
sprite_w:
    defb 0
sprite_h:
    defb 0
sprite_id:
    defb 0
text_ptr:
    defw 0
text_x:
    defb 0
text_y:
    defb 0
text_scale:
    defb 1
text_color:
    defb 7
number_value:
    defb 0
digits:
    defs 4
digit_count:
    defb 0
current_x:
    defb 0
current_y:
    defb 0
addr_ptr:
    defw 0
sprite_ptr:
    defw 0
rle_run:
    defb 0
rle_value:
    defb 0
nextreg_reg:
    defb 0
nextreg_value:
    defb 0
palette_count:
    defb 0
row_index:
    defb 0
column_index:
    defb 0
scale_y:
    defb 0
scale_x:
    defb 0
glyph_index:
    defb 0
glyph_bits:
    defb 0
text_char:
    defb 0
test_x:
    defb 0
test_y:
    defb 0
test_result:
    defb 0
player_px:
    defb 0
player_py:
    defb 0
wisp_px:
    defb 0
wisp_py:
    defb 0
enter_edge:
    defb 0
r_edge:
    defb 0
int_ax:
    defb 0
int_ay:
    defb 0
int_aw:
    defb 0
int_ah:
    defb 0
int_bx:
    defb 0
int_by:
    defb 0
int_bw:
    defb 0
int_bh:
    defb 0

text_title:
    defb "EMBERWILD",0
text_subtitle:
    defb "LA DERNIERE BRAISE",0
text_story1:
    defb "LE MONDE S ETEINT",0
text_story2:
    defb "GUIDEZ LA PETITE BRAISE",0
text_story3:
    defb "RALLUMEZ LES 3 BALISES",0
text_story4:
    defb "PUIS RETOURNEZ AU FOYER",0
text_prompt:
    defb "ENTREE POUR COMMENCER",0
text_controls:
    defb "FLECHES OU WASD",0
text_hud_b:
    defb "B",0
text_hud_e:
    defb "E",0
text_hud_v:
    defb "V",0
text_hud_t:
    defb "T",0
text_slash:
    defb "/",0
text_three:
    defb "3",0
text_pause:
    defb "PAUSE",0
text_win:
    defb "VOUS AVEZ GAGNE",0
text_lose:
    defb "GAME OVER",0
text_time:
    defb "L AUBE EST PASSEE",0
text_bottom1:
    defb "RALLUMEZ LES 3 BALISES",0
text_bottom2:
    defb "PUIS RETOUR AU FOYER",0

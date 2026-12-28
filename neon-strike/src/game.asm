; game.asm - input, game states, entities, collisions and sprite management

; read_input: scans the ULA keyboard matrix into INPUT
;   bit0 = A (left), bit1 = D (right), bit2 = Space (fire), bit3 = Enter
read_input:
        ld bc,$FDFE
        in a,(c)
        ld d,a
        ld bc,$7FFE
        in a,(c)
        ld e,a
        ld bc,$BFFE
        in a,(c)
        ld (SP_TMP),a
        ld h,0
        ld a,d
        and 1
        jr nz,.noleft
        set 0,h
.noleft: ld a,d
        and 4
        jr nz,.noright
        set 1,h
.noright: ld a,e
        and 1
        jr nz,.nofire
        set 2,h
.nofire: ld a,(SP_TMP)
        and 1
        jr nz,.noenter
        set 3,h
.noenter: ld a,h
        ld (INPUT),a
        ret

; enter_edge: A = 1 when Enter was pressed since the last frame
enter_edge:
        ld a,(INPUT)
        ld b,a
        ld a,(PREV_INPUT)
        cpl
        and b
        and 8
        jr z,.no
        ld a,1
        ret
.no:    xor a
        ret

; rand8: pseudo random byte in A (additive generator)
rand8:
        ld hl,(RNG)
        ld de,$9E37
        add hl,de
        ld (RNG),hl
        ld a,h
        xor l
        ret

; scroll_stars: advance the hardware tilemap starfield
scroll_stars:
        ld a,(TILE_Y)
        add a,1
        ld (TILE_Y),a
        nextreg NR_TM_Y,a
        ret

; clear_array: IX = base, B = count, C = struct size; clears the active byte
clear_array:
.loop:  ld (ix+0),0
        push bc
        ld b,0
        ld e,c
        ld d,0
        add ix,de
        pop bc
        djnz .loop
        ret

; start_play: reset the game and switch to the game screen
start_play:
        xor a
        ld (SCORE+0),a
        ld (SCORE+1),a
        ld (SCORE+2),a
        ld (PLAYER_INV),a
        ld (FIRE_CD),a
        ld hl,152
        ld (PLAYER_X),hl
        ld a,3
        ld (LIVES),a
        ld a,20
        ld (SPAWN_T),a
        ld a,40
        ld (EFIRE_T),a
        ld ix,ENEMIES
        ld b,NE_MAX
        ld c,12
        call clear_array
        ld ix,BULLETS
        ld b,NB_MAX
        ld c,8
        call clear_array
        ld ix,EBULLETS
        ld b,NEB_MAX
        ld c,8
        call clear_array
        ld ix,EXPLOSIONS
        ld b,NX_MAX
        ld c,8
        call clear_array
        ld a,ST_PLAY
        ld (STATE),a
        ld a,14
        call set_screen                 ; game screen banks 14..18
        ret

; player_hit: explosion, life loss, invulnerability, game over
player_hit:
        ld hl,(PLAYER_X)
        ld (EXP_X),hl
        ld hl,224
        ld (EXP_Y),hl
        call spawn_explosion
        ld a,(LIVES)
        or a
        jr z,.done
        dec a
        ld (LIVES),a
        ld a,40
        ld (PLAYER_INV),a
        ld a,(LIVES)
        or a
        jr nz,.done
        ld a,3
        call sfx_trigger                ; game over jingle
        ld a,ST_OVER
        ld (STATE),a
        ld a,19
        call set_screen                 ; game over screen banks 19..23
.done:  ret

; player_move: horizontal movement and timers
player_move:
        ld a,(PLAYER_INV)
        or a
        jr z,.noinv
        dec a
        ld (PLAYER_INV),a
.noinv: ld a,(FIRE_CD)
        or a
        jr z,.nocd
        dec a
        ld (FIRE_CD),a
.nocd:  ld a,(INPUT)
        and 1
        jr z,.notleft
        ld hl,(PLAYER_X)
        ld de,3
        or a
        sbc hl,de
        jr c,.notleft
        ld (PLAYER_X),hl
.notleft: ld a,(INPUT)
        and 2
        jr z,.notright
        ld hl,(PLAYER_X)
        ld de,304
        or a
        sbc hl,de
        jr nc,.notright
        ld de,307
        add hl,de
        ld (PLAYER_X),hl
.notright: ret

; player_fire: spawn a bullet when Space is held and the cooldown elapsed
player_fire:
        ld a,(INPUT)
        and 4
        ret z
        ld a,(FIRE_CD)
        or a
        ret nz
        ld ix,BULLETS
        ld b,NB_MAX
.find:  ld a,(ix+EN_ACTIVE)
        or a
        jr z,.found
        ld de,8
        add ix,de
        djnz .find
        ret
.found: ld (ix+EN_ACTIVE),1
        ld hl,(PLAYER_X)
        ld (ix+EN_X),l
        ld (ix+EN_X+1),h
        ld hl,208
        ld (ix+EN_Y),l
        ld (ix+EN_Y+1),h
        ld a,6
        ld (FIRE_CD),a
        xor a
        call sfx_trigger                ; laser
        ret

; update_bullets: player bullets fly up, disappear above the screen
update_bullets:
        ld ix,BULLETS
        ld b,NB_MAX
.loop:  ld a,(ix+EN_ACTIVE)
        or a
        jr z,.next
        ld l,(ix+EN_Y)
        ld h,(ix+EN_Y+1)
        ld de,$FFFA                     ; -6
        add hl,de
        ld (ix+EN_Y),l
        ld (ix+EN_Y+1),h
        ld a,h
        and $80
        jr z,.next
        ld (ix+EN_ACTIVE),0
.next:  ld de,8
        add ix,de
        djnz .loop
        ret

; enemy_x: IX = enemy, computes the sine swayed X into the struct
enemy_x:
        ld a,(ix+EN_PHASE)
        and $3F
        ld l,a
        ld h,0
        ld de,SINE_DATA
        add hl,de
        ld c,(hl)                       ; C = signed sway (-15..15)
        ld l,(ix+EN_BASE_X)
        ld h,(ix+EN_BASE_X+1)
        ld d,0
        bit 7,c
        jr z,.pos
        ld d,$FF
.pos:   add hl,de
        ld a,h
        and $80
        jr z,.nonneg
        ld hl,0
        jr .store
.nonneg: ld de,304
        or a
        sbc hl,de
        jr nc,.clamp
        ld de,304
        add hl,de
        jr .store
.clamp: ld hl,303
.store: ld (ix+EN_X),l
        ld (ix+EN_X+1),h
        ret

; update_enemies: movement, sway and escape
update_enemies:
        ld ix,ENEMIES
        ld b,NE_MAX
.loop:  ld a,(ix+EN_ACTIVE)
        or a
        jr z,.next
        ld a,(ix+EN_PHASE)
        add a,2
        ld (ix+EN_PHASE),a
        ld l,(ix+EN_Y)
        ld h,(ix+EN_Y+1)
        ld e,(ix+EN_VY)
        ld d,0
        add hl,de
        ld (ix+EN_Y),l
        ld (ix+EN_Y+1),h
        call enemy_x
        ld a,(ix+EN_Y+1)
        and $80
        jr nz,.next                     ; still above the screen
        ld l,(ix+EN_Y)
        ld h,(ix+EN_Y+1)
        ld de,272
        or a
        sbc hl,de
        jr c,.next
        ld (ix+EN_ACTIVE),0             ; escaped below
.next:  ld de,12
        add ix,de
        djnz .loop
        ret

; update_ebullets: enemy bullets fly down
update_ebullets:
        ld ix,EBULLETS
        ld b,NEB_MAX
.loop:  ld a,(ix+EN_ACTIVE)
        or a
        jr z,.next
        ld l,(ix+EN_Y)
        ld h,(ix+EN_Y+1)
        ld de,3
        add hl,de
        ld (ix+EN_Y),l
        ld (ix+EN_Y+1),h
        ld a,h
        and $80
        jr nz,.next
        ld de,272
        or a
        sbc hl,de
        jr c,.next
        ld (ix+EN_ACTIVE),0
.next:  ld de,8
        add ix,de
        djnz .loop
        ret

; update_explosions: animation timers
update_explosions:
        ld ix,EXPLOSIONS
        ld b,NX_MAX
.loop:  ld a,(ix+EN_ACTIVE)
        or a
        jr z,.next
        ld a,(ix+EN_TIMER)
        inc a
        ld (ix+EN_TIMER),a
        cp 12
        jr nz,.next
        ld (ix+EN_ACTIVE),0
.next:  ld de,8
        add ix,de
        djnz .loop
        ret

; find_free_enemy: IX = first inactive enemy, A = 1 found / 0 none
find_free_enemy:
        push bc
        ld ix,ENEMIES
        ld b,NE_MAX
.loop:  ld a,(ix+EN_ACTIVE)
        or a
        jr z,.found
        ld de,12
        add ix,de
        djnz .loop
        pop bc
        xor a
        ret
.found: pop bc
        ld a,1
        ret

; spawn_one: spawn an enemy from the SPAWN_* parameters
spawn_one:
        call find_free_enemy
        or a
        ret z
        ld (ix+EN_ACTIVE),1
        ld hl,(SPAWN_X)
        ld (ix+EN_X),l
        ld (ix+EN_X+1),h
        ld (ix+EN_BASE_X),l
        ld (ix+EN_BASE_X+1),h
        ld hl,(SPAWN_Y)
        ld (ix+EN_Y),l
        ld (ix+EN_Y+1),h
        ld a,(SPAWN_TYPE)
        ld (ix+EN_TYPE),a
        ld a,(SPAWN_VY)
        ld (ix+EN_VY),a
        ld a,(SPAWN_PHASE)
        ld (ix+EN_PHASE),a
        ret

; spawn_logic: periodic waves of four enemies
spawn_logic:
        ld a,(SPAWN_T)
        or a
        jr z,.do
        dec a
        ld (SPAWN_T),a
        ret
.do:    ld a,18
        ld (SPAWN_T),a
        ld b,4
        ld c,0
.next:  push bc
        ld a,c
        ld hl,SPAWN_XS
        add a,l
        ld l,a
        jr nc,.nx
        inc h
.nx:    ld a,(hl)
        ld (SP_TMP),a
        call rand8
        and $0F
        ld d,a
        ld a,(SP_TMP)
        add a,d
        ld (SPAWN_X),a
        ld a,0
        adc a,0
        ld (SPAWN_X+1),a
        ld hl,$FFF0                     ; y = -16 (above the screen)
        ld (SPAWN_Y),hl
        ld a,(WAVE)
        add a,c
        and 3
        ld (SPAWN_TYPE),a
        ld b,a
        and 1
        inc a
        ld (SPAWN_VY),a
        ld a,b
        call rand8
        ld (SPAWN_PHASE),a
        call spawn_one
        pop bc
        inc c
        djnz .next
        ld a,(WAVE)
        inc a
        ld (WAVE),a
        ret

; enemy_fire: occasionally let a random visible enemy shoot
enemy_fire:
        ld a,(EFIRE_T)
        or a
        jr z,.do
        dec a
        ld (EFIRE_T),a
        ret
.do:    ld a,36
        ld (EFIRE_T),a
        call rand8
        and $0F
        ld (AUD_TMP),a                  ; enemy index
        ld l,a
        ld h,0
        add hl,hl                       ; 2n
        ld d,h
        ld e,l
        ld a,(AUD_TMP)
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl                       ; 4n
        add hl,hl                       ; 8n
        add hl,de                       ; 12n
        ld de,ENEMIES
        add hl,de
        push hl
        pop ix
        ld a,(ix+EN_ACTIVE)
        or a
        ret z
        ld l,(ix+EN_Y)
        ld h,(ix+EN_Y+1)
        ld a,h
        and $80
        ret nz                          ; not on screen yet
        ld de,32
        or a
        sbc hl,de
        jr c,.ret                       ; too high
        ld de,169
        or a
        sbc hl,de
        jr nc,.ret                      ; too low
        ; find a free enemy bullet with IY
        ld iy,EBULLETS
        ld b,NEB_MAX
.find:  ld a,(iy+EN_ACTIVE)
        or a
        jr z,.found
        ld de,8
        add iy,de
        djnz .find
.ret:   ret
.found: ld (iy+EN_ACTIVE),1
        ld l,(ix+EN_X)
        ld h,(ix+EN_X+1)
        ld (iy+EN_X),l
        ld (iy+EN_X+1),h
        ld l,(ix+EN_Y)
        ld h,(ix+EN_Y+1)
        ld de,16
        add hl,de
        ld (iy+EN_Y),l
        ld (iy+EN_Y+1),h
        ret

; spawn_explosion: EXPLOSION at EXP_X/EXP_Y, plays the boom effect
spawn_explosion:
        ld iy,EXPLOSIONS
        ld b,NX_MAX
.find:  ld a,(iy+EN_ACTIVE)
        or a
        jr z,.found
        ld de,8
        add iy,de
        djnz .find
        ret
.found: ld (iy+EN_ACTIVE),1
        ld hl,(EXP_X)
        ld (iy+EN_X),l
        ld (iy+EN_X+1),h
        ld hl,(EXP_Y)
        ld (iy+EN_Y),l
        ld (iy+EN_Y+1),h
        xor a
        ld (iy+EN_TIMER),a
        ld a,1
        call sfx_trigger                ; explosion
        ret

; hit_test: IX = struct A, IY = struct B -> A = 1 when centers are close
hit_test:
        ld l,(ix+EN_X)
        ld h,(ix+EN_X+1)
        ld e,(iy+EN_X)
        ld d,(iy+EN_X+1)
        or a
        sbc hl,de
        ld de,11
        add hl,de
        ld a,h
        or a
        jr nz,.miss
        ld a,l
        cp 23
        jr nc,.miss
        ld l,(ix+EN_Y)
        ld h,(ix+EN_Y+1)
        ld e,(iy+EN_Y)
        ld d,(iy+EN_Y+1)
        or a
        sbc hl,de
        ld de,11
        add hl,de
        ld a,h
        or a
        jr nz,.miss
        ld a,l
        cp 23
        jr nc,.miss
        ld a,1
        ret
.miss:  xor a
        ret

; score_add_100: add 100 to the BCD score
score_add_100:
        ld a,(SCORE+1)
        add a,1
        daa
        ld (SCORE+1),a
        ret

; coll_bullets_enemies: bullet vs enemy
coll_bullets_enemies:
        ld ix,BULLETS
        ld b,NB_MAX
.bloop: ld a,(ix+EN_ACTIVE)
        or a
        jr z,.bnext
        push bc
        push ix
        ld iy,ENEMIES
        ld b,NE_MAX
.el:    ld a,(iy+EN_ACTIVE)
        or a
        jr z,.enext
        call hit_test
        or a
        jr z,.enext
        ; direct hit: explode the enemy, score, next bullet
        ld (ix+EN_ACTIVE),0
        ld (iy+EN_ACTIVE),0
        ld l,(iy+EN_X)
        ld h,(iy+EN_X+1)
        ld (EXP_X),hl
        ld l,(iy+EN_Y)
        ld h,(iy+EN_Y+1)
        ld (EXP_Y),hl
        call spawn_explosion
        call score_add_100
        pop ix
        pop bc
        jp .bnext
.enext: ld de,12
        add iy,de
        djnz .el
        pop ix
        pop bc
.bnext: ld de,8
        add ix,de
        djnz .bloop
        ret

; coll_enemies_player: enemy vs player
coll_enemies_player:
        ld a,(PLAYER_INV)
        or a
        ret nz
        ld hl,(PLAYER_X)
        ld (PSTRUCT+EN_X),hl
        ld hl,224
        ld (PSTRUCT+EN_Y),hl
        ld ix,ENEMIES
        ld b,NE_MAX
.loop:  ld a,(ix+EN_ACTIVE)
        or a
        jr z,.next
        ld iy,PSTRUCT
        call hit_test
        or a
        jr z,.next
        ld (ix+EN_ACTIVE),0
        ld l,(ix+EN_X)
        ld h,(ix+EN_X+1)
        ld (EXP_X),hl
        ld l,(ix+EN_Y)
        ld h,(ix+EN_Y+1)
        ld (EXP_Y),hl
        call spawn_explosion
        call player_hit
        ret
.next:  ld de,12
        add ix,de
        djnz .loop
        ret

; coll_ebullets_player: enemy bullet vs player
coll_ebullets_player:
        ld a,(PLAYER_INV)
        or a
        ret nz
        ld hl,(PLAYER_X)
        ld (PSTRUCT+EN_X),hl
        ld hl,224
        ld (PSTRUCT+EN_Y),hl
        ld ix,EBULLETS
        ld b,NEB_MAX
.loop:  ld a,(ix+EN_ACTIVE)
        or a
        jr z,.next
        ld iy,PSTRUCT
        call hit_test
        or a
        jr z,.next
        ld (ix+EN_ACTIVE),0
        ld l,(ix+EN_X)
        ld h,(ix+EN_X+1)
        ld (EXP_X),hl
        ld l,(ix+EN_Y)
        ld h,(ix+EN_Y+1)
        ld (EXP_Y),hl
        call spawn_explosion
        call player_hit
        ret
.next:  ld de,8
        add ix,de
        djnz .loop
        ret

; play_logic: one frame of gameplay
play_logic:
        call player_move
        call player_fire
        call update_bullets
        call update_enemies
        call update_ebullets
        call update_explosions
        call spawn_logic
        call enemy_fire
        call coll_bullets_enemies
        call coll_enemies_player
        call coll_ebullets_player
        ret

; shadow_put: write the 5 attribute bytes of sprite SP_SLOT into SPR_SHADOW
; preserves every register (works on the alternate register set)
shadow_put:
        exx
        ex af,af'
        call shadow_put_body
        ex af,af'
        exx
        ret

shadow_put_body:
        ld a,(SP_SLOT)
        ld c,a
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl                       ; HL = slot*4
        ld a,l
        add a,c
        ld l,a                          ; L = slot*5 (max 245, no carry)
        ld h,SPR_SHADOW_HI
        ld a,(SP_X)
        ld (hl),a
        inc hl
        ld a,(SP_Y)
        ld (hl),a
        inc hl
        ld a,(SP_PAL)
        rlca
        rlca
        rlca
        rlca                            ; palette offset high nibble
        ld c,a
        ld a,(SP_X+1)
        and 1
        or c
        ld (hl),a
        inc hl
        ld a,(SP_PATTERN)
        and $3F
        ld c,a
        ld a,(SP_VIS)
        and 1
        jr z,.v0
        ld a,$80                        ; V = visible in attribute bit 7
        jr .v1
.v0:    xor a
.v1:    or c
        or $40                          ; extended attributes present
        ld (hl),a
        inc hl
        ld a,(SP_PATTERN)
        and $40
        ld c,a
        ld a,(SP_Y+1)
        and 1
        or c
        or $80                          ; 4-bit pattern
        ld (hl),a
        ret

; ent_to_sprites: IX = entity array, B = count, C = first slot, D = struct size,
; E = pattern, SP_PAL = palette offset. Fills shadow slots for all entities.
ent_to_sprites:
.loop:  ld a,(ix+EN_ACTIVE)
        or a
        jr z,.hidden
        ld a,c
        ld (SP_SLOT),a
        ld a,e
        ld (SP_PATTERN),a
        ld l,(ix+EN_X)
        ld h,(ix+EN_X+1)
        ld (SP_X),hl
        ld l,(ix+EN_Y)
        ld h,(ix+EN_Y+1)
        ld (SP_Y),hl
        ld a,1
        ld (SP_VIS),a
        call shadow_put
        jr .next
.hidden: ld a,c
        ld (SP_SLOT),a
        xor a
        ld (SP_VIS),a
        call shadow_put
.next:  push de
        ld e,d
        ld d,0
        add ix,de
        pop de
        inc c
        djnz .loop
        ret

; set_digit: DIG_VALUE = digit, DIG_POS = position 0..5
set_digit:
        exx
        ex af,af'
        ld a,(DIG_POS)
        add a,SPR_DIGIT
        ld (SP_SLOT),a
        ld a,(DIG_VALUE)
        add a,PAT_DIGIT
        ld (SP_PATTERN),a
        ld a,PAL_DIGIT
        ld (SP_PAL),a
        ld a,1
        ld (SP_VIS),a
        ld a,(DIG_POS)
        ld hl,DIG_XS
        add a,l
        ld l,a
        jr nc,.nx
        inc h
.nx:    ld a,(hl)
        ld (SP_X),a
        xor a
        ld (SP_X+1),a
        ld a,4
        ld (SP_Y),a
        xor a
        ld (SP_Y+1),a
        call shadow_put_body
        ex af,af'
        exx
        ret

; build_sprites: rebuild shadow slots 0..49 for the current state
build_sprites:
        ld a,(STATE)
        cp ST_PLAY
        jr z,.playpart
        jp .notplay
.playpart:
        ; player ship, blinking while invulnerable
        ld a,SPR_PLAYER
        ld (SP_SLOT),a
        ld a,PAT_PLAYER
        ld (SP_PATTERN),a
        ld a,PAL_PLAYER
        ld (SP_PAL),a
        ld hl,(PLAYER_X)
        ld (SP_X),hl
        ld hl,224
        ld (SP_Y),hl
        ld a,(PLAYER_INV)
        and 4
        jr z,.pv
        xor a
        jr .pv2
.pv:    ld a,1
.pv2:   ld (SP_VIS),a
        call shadow_put
        ; enemies
        ld ix,ENEMIES
        ld b,NE_MAX
        ld c,SPR_ENEMY
        ld d,12
.eloop: ld a,(ix+EN_ACTIVE)
        or a
        jr z,.ehidden
        ld a,c
        ld (SP_SLOT),a
        ld a,(ix+EN_TYPE)
        ld (SP_PAL),a
        add a,PAT_ENEMY_A
        ld (SP_PATTERN),a
        ld l,(ix+EN_X)
        ld h,(ix+EN_X+1)
        ld (SP_X),hl
        ld l,(ix+EN_Y)
        ld h,(ix+EN_Y+1)
        ld (SP_Y),hl
        ld a,1
        ld (SP_VIS),a
        call shadow_put
        jr .enext
.ehidden: ld a,c
        ld (SP_SLOT),a
        xor a
        ld (SP_VIS),a
        call shadow_put
.enext: ld de,12
        add ix,de
        inc c
        djnz .eloop
        ; player bullets
        ld ix,BULLETS
        ld b,NB_MAX
        ld c,SPR_BULLET
        ld d,8
        ld e,PAT_BULLET
        ld a,PAL_BULLET
        ld (SP_PAL),a
        call ent_to_sprites
        ; enemy bullets
        ld ix,EBULLETS
        ld b,NEB_MAX
        ld c,SPR_EBULLET
        ld d,8
        ld e,PAT_EBULLET
        ld a,PAL_EBULLET
        ld (SP_PAL),a
        call ent_to_sprites
        ; explosions
        ld ix,EXPLOSIONS
        ld b,NX_MAX
        ld c,SPR_EXPLOSION
.xloop: ld a,(ix+EN_ACTIVE)
        or a
        jr z,.xhidden
        ld a,c
        ld (SP_SLOT),a
        ld a,(ix+EN_TIMER)
        rrca
        and $7F
        rrca
        and $7F                         ; timer / 4
        add a,PAT_EXP1
        ld (SP_PATTERN),a
        ld a,PAL_EXPLOSION
        ld (SP_PAL),a
        ld l,(ix+EN_X)
        ld h,(ix+EN_X+1)
        ld (SP_X),hl
        ld l,(ix+EN_Y)
        ld h,(ix+EN_Y+1)
        ld (SP_Y),hl
        ld a,1
        ld (SP_VIS),a
        call shadow_put
        jr .xnext
.xhidden: ld a,c
        ld (SP_SLOT),a
        xor a
        ld (SP_VIS),a
        call shadow_put
.xnext: ld de,8
        add ix,de
        inc c
        djnz .xloop
        ; score digits
        ld b,6
        ld c,0
.dloop: push bc
        ld a,c
        rrca
        and $7F                         ; byte index = pos / 2
        ld hl,SCORE
        add a,l
        ld l,a
        jr nc,.nx2
        inc h
.nx2:   ld a,(hl)
        ld b,a
        ld a,c
        and 1
        jr z,.low
        ld a,b
        rrca
        rrca
        rrca
        rrca
        and $0F
        jr .got
.low:   ld a,b
        and $0F
.got:   ld (DIG_VALUE),a
        ld a,c
        ld (DIG_POS),a
        call set_digit
        pop bc
        inc c
        djnz .dloop
        ; lives icons
        ld b,3
        ld c,0
.lloop: push bc
        ld a,(LIVES)
        cp c
        jr c,.lhide
        jr z,.lhide
        ld a,1
        jr .lvis
.lhide: xor a
.lvis:  ld (SP_VIS),a
        ld a,c
        add a,SPR_LIFE
        ld (SP_SLOT),a
        ld a,PAT_PLAYER
        ld (SP_PATTERN),a
        ld a,PAL_PLAYER
        ld (SP_PAL),a
        ld a,c
        ld hl,LIFE_XS
        add a,l
        ld l,a
        jr nc,.nx3
        inc h
.nx3:   ld a,(hl)
        ld (SP_X),a
        xor a
        ld (SP_X+1),a
        ld a,236
        ld (SP_Y),a
        xor a
        ld (SP_Y+1),a
        call shadow_put
        pop bc
        inc c
        djnz .lloop
        ret
.notplay:
        ld b,SPR_USED
        ld c,0
.hide:  push bc
        ld a,c
        ld (SP_SLOT),a
        xor a
        ld (SP_VIS),a
        call shadow_put
        pop bc
        inc c
        djnz .hide
        ret

; upload_sprites: send shadow slots 0..49 to the sprite hardware
upload_sprites:
        xor a
        ld bc,SPR_SEL
        out (c),a
        ld hl,SPR_SHADOW
        ld bc,SPR_USED*5
.loop:  ld a,(hl)
        out (SPR_ATTR),a
        inc hl
        dec bc
        ld a,b
        or c
        jr nz,.loop
        ret

; do_frame: one frame of the main loop
do_frame:
        call read_input
        call scroll_stars
        ld a,(STATE)
        cp ST_PLAY
        jr z,.play
        call enter_edge
        or a
        jr z,.nodes
        call start_play
        jr .nodes
.play:  call play_logic
.nodes: call build_sprites
        call upload_sprites
        call audio_frame
        call copper_frame
        ld a,(INPUT)
        ld (PREV_INPUT),a
        ret

; isr: IM1 handler, installed at $0038 in bank 3 RAM
isr:
        ex af,af'
        exx
        ld a,(FRAME)
        inc a
        ld (FRAME),a
        exx
        ex af,af'
        ei
        ret

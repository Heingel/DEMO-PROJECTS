; audio.asm - TurboSound Next audio: 3 AY chips, 9 channels
;   chip 0 (left+right) : music lead / bass / arpeggio (tone channels)
;   chip 1 (left)       : SFX shoot (tone), boom (noise), hit (tone+noise)
;   chip 2 (right)      : drums kick (tone) / snare (noise) / hat (tone)
; Mixer values are constant per chip, so no per-note mixer updates are needed.

; ay_w: A = chip select byte, B = AY register, C = value
; destroys AF and BC
ay_w:
        push bc
        ld bc,AY_SEL
        out (c),a               ; select the chip
        pop bc
        push bc
        ld a,b
        ld bc,AY_SEL
        out (c),a               ; select the register
        pop bc
        ld a,c
        ld bc,AY_DATA
        out (c),a               ; write the value
        ret

; audio_init: mixers, silent channels, note channel states, sfx states
audio_init:
        ld a,CHIP_MUSIC
        ld b,7
        ld c,$38                ; all three channels tone
        call ay_w
        ld a,CHIP_SFX
        ld b,7
        ld c,$0A                ; A tone, B noise, C tone+noise
        call ay_w
        ld a,CHIP_DRUMS
        ld b,7
        ld c,$2A                ; A tone, B noise, C tone
        call ay_w
        ld a,CHIP_MUSIC
        ld (AUD_CHIPSEL),a
        call audio_clear_chip
        ld a,CHIP_SFX
        ld (AUD_CHIPSEL),a
        call audio_clear_chip
        ld a,CHIP_DRUMS
        ld (AUD_CHIPSEL),a
        call audio_clear_chip
        ld hl,NC_INIT
        ld de,NC_STATE
        ld bc,36
        ldir
        ld hl,SFX_STATE
        ld bc,9
        xor a
        call fill
        ret

; audio_clear_chip: silence registers 6 and 8..10 of the chip in AUD_CHIPSEL
audio_clear_chip:
        push bc
        ld b,6
        xor a
        ld c,a
        ld a,(AUD_CHIPSEL)
        call ay_w
        pop bc
        ld b,8
.loop:  push bc
        xor a
        ld c,a
        ld a,(AUD_CHIPSEL)
        call ay_w
        pop bc
        inc b
        ld a,b
        cp 11
        jr nz,.loop
        ret

; audio_frame: advance all note channels and sfx channels by one frame
audio_frame:
        ld b,6
        ld c,0
.loop:  push bc
        ld a,c
        call note_channel_frame
        pop bc
        inc c
        djnz .loop
        ld b,3
        ld c,0
.loop2: push bc
        ld a,c
        call sfx_channel_frame
        pop bc
        inc c
        djnz .loop2
        ret

; note_channel_frame: A = note channel 0..5
; state: NC_STATE + ch*6 -> ptr(2), wait(1), regbase(1), chip index(1), chip select(1)
note_channel_frame:
        ld (AUD_TMP),a
        ld l,a
        ld h,0
        add hl,hl                       ; 2ch
        ld d,h
        ld e,l
        ld a,(AUD_TMP)
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl                       ; 4ch
        add hl,de                       ; 6ch
        ld de,NC_STATE
        add hl,de
        push hl
        pop ix
        ld a,(ix+2)
        or a
        jr z,.load
        dec a
        ld (ix+2),a
        ret nz
.load:  ld l,(ix+0)
        ld h,(ix+1)
        ld a,(hl)
        ld (AUD_PL),a
        inc hl
        ld a,(hl)
        ld (AUD_PH),a
        inc hl
        ld a,(hl)
        or a
        jr nz,.have_dur                 ; duration 0 = end of track
        jp .loop_track
.have_dur:
        ld (AUD_DUR),a
        inc hl
        ld a,(hl)
        ld (AUD_CTRL),a
        inc hl
        ld (ix+0),l
        ld (ix+1),h
        ld a,(AUD_CTRL)
        and $0F
        ld (AUD_FLAGS),a
        and 1
        jr z,.sound
        ; rest: amplitude 0
        ld a,(ix+3)
        add a,8
        ld b,a
        xor a
        ld c,a
        ld a,(ix+5)
        call ay_w
        ld a,(AUD_DUR)
        ld (ix+2),a
        ret
.sound: ld a,(AUD_CTRL)
        rrca
        rrca
        rrca
        rrca
        and $0F
        ld (AUD_AMP),a
        ld a,(AUD_FLAGS)
        and 2
        jr z,.tone
        ; noise channel: noise period register
        ld b,6
        ld a,(AUD_PL)
        and $1F
        ld c,a
        ld a,(ix+5)
        call ay_w
        jr .amp
.tone:  ld a,(ix+3)
        ld b,a
        ld a,(AUD_PL)
        ld c,a
        ld a,(ix+5)
        call ay_w
        ld a,(ix+3)
        inc a
        ld b,a
        ld a,(AUD_PH)
        ld c,a
        ld a,(ix+5)
        call ay_w
.amp:   ld a,(ix+3)
        add a,8
        ld b,a
        ld a,(AUD_AMP)
        ld c,a
        ld a,(ix+5)
        call ay_w
        ld a,(AUD_DUR)
        ld (ix+2),a
        ret
.loop_track:
        ; loop: reload the track start from NC_INIT
        ld a,(AUD_TMP)
        ld l,a
        ld h,0
        add hl,hl                       ; 2ch
        ld d,h
        ld e,l
        ld a,(AUD_TMP)
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl                       ; 4ch
        add hl,de                       ; 6ch
        ld de,NC_INIT
        add hl,de
        ld a,(hl)
        ld (ix+0),a
        inc hl
        ld a,(hl)
        ld (ix+1),a
        jp .load

; sfx_trigger: A = effect id (0 shoot, 1 boom, 2 hit, 3 game over)
sfx_trigger:
        ld (AUD_SFXID),a
        cp 3
        jr nz,.notover
        xor a                           ; game over uses the tone channel
        jr .havechan
.notover:
        ; A = id = channel (0..2)
.havechan:ld (AUD_CH),a
        ld a,(AUD_SFXID)
        ld l,a
        ld h,0
        add hl,hl
        ld de,SFX_TRACK
        add hl,de
        ld a,(hl)
        ld (AUD_PTR),a
        inc hl
        ld a,(hl)
        ld (AUD_PTR+1),a
        ld a,(AUD_CH)
        ld (AUD_TMP),a
        ld l,a
        ld h,0
        add hl,hl                       ; 2ch
        ld a,(AUD_TMP)
        add a,l
        ld l,a
        jr nc,.nx
        inc h
.nx:    ld de,SFX_STATE
        add hl,de                       ; HL = SFX_STATE + ch*3
        push hl
        pop ix
        ld a,(AUD_PTR)
        ld (ix+0),a
        ld a,(AUD_PTR+1)
        ld (ix+1),a
        ld a,1
        ld (ix+2),a
        ret

; sfx_channel_frame: A = sfx channel 0..2
; state: SFX_STATE + ch*3 -> ptr(2), active(1)
sfx_channel_frame:
        ld (AUD_TMP),a
        ld l,a
        ld h,0
        add hl,hl
        ld a,(AUD_TMP)
        add a,l
        ld l,a
        jr nc,.nx
        inc h
.nx:    ld de,SFX_STATE
        add hl,de
        push hl
        pop ix
        ld a,(ix+2)
        or a
        ret z
        ld l,(ix+0)
        ld h,(ix+1)
        ld a,(hl)
        ld (AUD_PL),a
        inc hl
        ld a,(hl)
        ld (AUD_PH),a
        inc hl
        ld a,(hl)
        ld (AUD_CTRL),a
        inc hl
        ld a,(hl)
        ld (AUD_NOISE),a
        inc hl
        ld (ix+0),l
        ld (ix+1),h
        ld a,(AUD_CTRL)
        and $80
        jr z,.cont
        ; effect finished: deactivate and silence the channel
        ld (ix+2),0
        ld a,(AUD_CH)
        add a,8
        ld b,a
        xor a
        ld c,a
        ld a,CHIP_SFX
        call ay_w
        ret
.cont:  ld a,(AUD_CH)
        cp 1
        jr z,.noise
        cp 2
        jr z,.both
        ; channel 0: tone only
        ld b,0
        ld a,(AUD_PL)
        ld c,a
        ld a,CHIP_SFX
        call ay_w
        ld b,1
        ld a,(AUD_PH)
        ld c,a
        ld a,CHIP_SFX
        call ay_w
        ld b,8
        ld a,(AUD_CTRL)
        and $0F
        ld c,a
        ld a,CHIP_SFX
        call ay_w
        ret
.noise: ; channel 1: noise only
        ld b,6
        ld a,(AUD_NOISE)
        and $1F
        ld c,a
        ld a,CHIP_SFX
        call ay_w
        ld b,9
        ld a,(AUD_CTRL)
        and $0F
        ld c,a
        ld a,CHIP_SFX
        call ay_w
        ret
.both:  ; channel 2: tone + noise
        ld b,4
        ld a,(AUD_PL)
        ld c,a
        ld a,CHIP_SFX
        call ay_w
        ld b,5
        ld a,(AUD_PH)
        ld c,a
        ld a,CHIP_SFX
        call ay_w
        ld b,6
        ld a,(AUD_NOISE)
        and $1F
        ld c,a
        ld a,CHIP_SFX
        call ay_w
        ld b,10
        ld a,(AUD_CTRL)
        and $0F
        ld c,a
        ld a,CHIP_SFX
        call ay_w
        ret

; audio data tables (track addresses live in the asset area)
SFX_TRACK:  dw SFX_SHOOT, SFX_BOOM, SFX_HIT, SFX_OVER

; note channel initial states: ptr(2), wait, regbase, chip index, chip select
NC_INIT:
        dw MUSIC_LEAD
        db 0, 0, 0, CHIP_MUSIC
        dw MUSIC_BASS
        db 0, 2, 0, CHIP_MUSIC
        dw MUSIC_ARP
        db 0, 4, 0, CHIP_MUSIC
        dw DRUMS_KICK
        db 0, 0, 2, CHIP_DRUMS
        dw DRUMS_SNARE
        db 0, 2, 2, CHIP_DRUMS
        dw DRUMS_HAT
        db 0, 4, 2, CHIP_DRUMS

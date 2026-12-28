; hw.asm - hardware setup, asset upload, copper, frame synchronisation

; nr_read: A = register number -> A = value
nr_read:
        push bc
        ld bc,NR_SEL
        out (c),a
        inc b
        in a,(c)
        pop bc
        ret

; nr_write: A = register number, E = value
nr_write:
        push bc
        ld bc,NR_SEL
        out (c),a
        inc b
        out (c),e
        pop bc
        ret

; fill: HL = destination, BC = count, A = value
fill:
        ld (hl),a
        dec bc
        ld a,b
        or c
        ret z
        ld d,h
        ld e,l
        inc de
        ldir
        ret

; pal_load8: A = NR $43 palette select, HL = source (9-bit colour pairs),
; BC = entry count. Every index is written explicitly; each entry takes two
; consecutive NR $44 writes (RRRGGGBB, then blue LSB).
pal_load8:
        nextreg NR_PAL_CTRL,a
        ld d,0
.loop:  ld a,d
        nextreg NR_PAL_IDX,a
        ld a,(hl)
        nextreg NR_PAL_VAL9,a
        inc hl
        ld a,(hl)
        nextreg NR_PAL_VAL9,a
        inc hl
        inc d
        dec bc
        ld a,b
        or c
        jr nz,.loop
        ret

; set_screen: A = first 16K bank of the Layer 2 screen
set_screen:
        nextreg NR_L2_BANK,a
        ret

; clip_l2_full: show the whole 320x256 Layer 2 area
clip_l2_full:
        nextreg NR_CLIP_CTRL,$01
        ld hl,clip_l2_vals
        ld b,4
        ld c,NR_CLIP_L2
.loop:  ld a,c
        ld e,(hl)
        call nr_write
        inc hl
        djnz .loop
        ret
clip_l2_vals: db 0,159,0,255

; hw_init: CPU, audio subsystem, layers, tilemap, Layer 2 mode
hw_init:
        nextreg NR_CPU_SPEED,2          ; 14 MHz
        nextreg NR_INT_CTRL,0           ; pulse maskable interrupt mode
        nextreg NR_MMU0,6               ; bank 3 RAM at $0000-$1FFF (ISR vector)
        nextreg NR_MMU1,7               ; bank 3 RAM at $2000-$3FFF
        nextreg NR_PERIPH3,$62          ; no contention, ACB stereo, TurboSound on
        nextreg NR_PERIPH2,1            ; AY sound chips
        nextreg NR_PERIPH4,0            ; stereo AY, scanlines off
        nextreg NR_ULA_CTRL,0           ; ULA layer on, but its palette is transparent
        nextreg NR_FALLBACK,0           ; black fallback colour
        nextreg NR_GLOBAL_TRANS,$E3
        nextreg NR_SPR_TRANS,0          ; 4-bit sprite index 0 is transparent
        nextreg NR_TM_TRANS,$0F         ; tilemap pixel index 15 is transparent
        nextreg NR_SPR_LAYERS,$0B       ; sprites over tilemap over Layer 2, over border
        call clip_l2_full
        nextreg NR_L2_MODE,$10          ; 320x256 8bpp
        ld bc,L2_PORT
        ld a,$02
        out (c),a                       ; Layer 2 visible
        nextreg NR_TM_BASE,$08          ; tilemap at $4800 in bank 5
        nextreg NR_TM_TILES,$1C         ; tile graphics at $5C00 in bank 5
        nextreg NR_TM_CTRL,$80          ; enable, 40x32, attributes, 256 tiles
        nextreg NR_TM_XMSB,0
        nextreg NR_TM_XLSB,0
        nextreg NR_TM_Y,0
        ret

; assets_init: palettes, sprite patterns, sprite clear, copper, audio
assets_init:
        ld a,PAL_ULA
        ld hl,PAL_ULA_DATA
        ld bc,32
        call pal_load8
        ld a,PAL_L2
        ld hl,PAL_L2_DATA
        ld bc,256
        call pal_load8
        ld a,PAL_SPR
        ld hl,PAL_SPR_DATA
        ld bc,256
        call pal_load8
        ld a,PAL_TM
        ld hl,PAL_TM_DATA
        ld bc,16
        call pal_load8
        nextreg NR_PAL_CTRL,PAL_L2      ; leave NR $40/$41 aimed at Layer 2
        call sprites_upload_patterns
        call sprites_clear_all
        call copper_init
        call audio_init
        ld a,9
        call set_screen                 ; title screen banks 9..13
        nextreg NR_SPR_LAYERS,$0B       ; sprites on
        ret

; sprites_upload_patterns: upload pattern slots 0..8 and 16..25
sprites_upload_patterns:
        ld c,0
.r1:    push bc
        ld a,c
        call spr_upload_one
        pop bc
        inc c
        ld a,c
        cp 9
        jr nz,.r1
        ld c,16
.r2:    push bc
        ld a,c
        call spr_upload_one
        pop bc
        inc c
        ld a,c
        cp 26
        jr nz,.r2
        ret

; spr_upload_one: A = 4-bit pattern slot (0..63), uploads 128 bytes
spr_upload_one:
        push af
        ld bc,SPR_SEL
        out (c),a
        pop af
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl                       ; HL = slot * 128
        ld de,PATTERNS_DATA
        add hl,de
        ld bc,128
.loop:  ld a,(hl)
        out (SPR_PAT),a
        inc hl
        dec bc
        ld a,b
        or c
        jr nz,.loop
        ret

; sprites_clear_all: hide all 128 sprites through the shadow area
sprites_clear_all:
        ld ix,SPR_SHADOW
        ld b,128
.loop:  ld (ix+0),0
        ld (ix+1),0
        ld (ix+2),0
        ld (ix+3),$40                   ; E=1, V=0
        ld (ix+4),$80                   ; H=1 (4-bit pattern)
        ld de,5
        add ix,de
        djnz .loop
        xor a
        ld bc,SPR_SEL
        out (c),a
        ld hl,SPR_SHADOW
        ld bc,128*5
.up:    ld a,(hl)
        out (SPR_ATTR),a
        inc hl
        dec bc
        ld a,b
        or c
        jr nz,.up
        ret

; copper_init: copy the copper program to RAM, patch raster lines, upload
copper_init:
        ld hl,COPPER_SRC
        ld de,COPPER_RAM
        ld bc,50
        ldir
        ld ix,COPPER_RAM
        ld b,8
.patch: ld a,(ix+1)
        add a,COPPER_Y_OFFSET
        ld (ix+1),a
        ld de,6
        add ix,de
        djnz .patch
        nextreg NR_COPPER_HI,$00        ; stop, list index high = 0
        xor a
        nextreg NR_COPPER_LO,a          ; list index = 0
        ld hl,COPPER_RAM
        ld bc,50
.up:    ld a,(hl)
        nextreg NR_COPPER_DATA,a
        inc hl
        dec bc
        ld a,b
        or c
        jr nz,.up
        nextreg NR_COPPER_HI,$C0        ; mode %11: restart at every frame
        ret

; copper_frame: animate the 8 copper-controlled scanline colours
copper_frame:
        nextreg NR_PAL_CTRL,PAL_L2      ; copper palette writes go to Layer 2
        nextreg NR_COPPER_HI,$00        ; stop copper while patching
        ld d,5                          ; copper list index of first colour byte
        ld a,(FRAME)
        rrca
        and $7F                         ; A = frame / 2
        ld e,a                          ; E = colour table index
        ld b,8
.loop:  ld a,d
        nextreg NR_COPPER_LO,a
        ld a,e
        and $3F
        ld hl,HUECYCLE_DATA
        add a,l
        ld l,a
        jr nc,.nx
        inc h
.nx:    ld a,(hl)
        nextreg NR_COPPER_DATA,a
        ld a,d
        add a,6
        ld d,a
        ld a,e
        add a,8
        ld e,a
        djnz .loop
        nextreg NR_COPPER_HI,$C0        ; restart copper, synced to frame
        ret

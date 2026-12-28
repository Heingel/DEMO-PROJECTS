; main.asm - NEON STRIKE, a ZX Spectrum Next shooter
; Build: sjasmplus --zxnext --nologo main.asm   (from the src directory)
; Output: ../build/neon_strike.nex

        DEVICE ZXSPECTRUMNEXT
        include "next.inc"

; ---------------------------------------------------------------------------
; code + code data: 16K bank 2 at $8000, stack at $BFF0
; ---------------------------------------------------------------------------
        ORG $8000
start:
        di
        ld sp,$BFF0
        ld hl,$1234
        ld (RNG),hl
        xor a
        ld (STATE),a                    ; ST_TITLE
        ld (FRAME),a
        ld (PREV_INPUT),a
        ld (TILE_Y),a
        call hw_init
        call assets_init
        im 1
        ei
.main:  halt
        call do_frame
        jr .main

        include "hw.asm"
        include "game.asm"
        include "audio.asm"

; small lookup tables used by the game code
SPAWN_XS: db 24,96,168,240
LIFE_XS:  db 4,22,40
DIG_XS:   db 4,22,40,58,76,94

; ---------------------------------------------------------------------------
; assets: 16K bank 0 at $C000
; ---------------------------------------------------------------------------
        ORG $C000
PAL_ULA_DATA:    INCBIN "../assets/palette_ula.bin"
PAL_L2_DATA:     INCBIN "../assets/palette_l2.bin"
PAL_SPR_DATA:    INCBIN "../assets/palette_spr.bin"
PAL_TM_DATA:     INCBIN "../assets/palette_tm.bin"
PATTERNS_DATA:   INCBIN "../assets/patterns.bin"
HUECYCLE_DATA:   INCBIN "../assets/huecycle.bin"
SINE_DATA:       INCBIN "../assets/sine.bin"
COPPER_SRC:      INCBIN "../assets/copper.bin"
MUSIC_LEAD:      INCBIN "../assets/music_lead.bin"
MUSIC_BASS:      INCBIN "../assets/music_bass.bin"
MUSIC_ARP:       INCBIN "../assets/music_arp.bin"
DRUMS_KICK:      INCBIN "../assets/drums_kick.bin"
DRUMS_SNARE:     INCBIN "../assets/drums_snare.bin"
DRUMS_HAT:       INCBIN "../assets/drums_hat.bin"
SFX_SHOOT:       INCBIN "../assets/sfx_shoot.bin"
SFX_BOOM:        INCBIN "../assets/sfx_boom.bin"
SFX_HIT:         INCBIN "../assets/sfx_hit.bin"
SFX_OVER:        INCBIN "../assets/sfx_over.bin"
        ASSERT $<=$F000

; ---------------------------------------------------------------------------
; variables: upper part of bank 0
; ---------------------------------------------------------------------------
        ORG $F000
FRAME:          ds 1
RNG:            ds 2
STATE:          ds 1
PREV_INPUT:     ds 1
INPUT:          ds 1
TILE_Y:         ds 1
PLAYER_X:       ds 2
PLAYER_INV:     ds 1
FIRE_CD:        ds 1
LIVES:          ds 1
SCORE:          ds 3                   ; BCD, three bytes = six digits
SPAWN_T:        ds 1
EFIRE_T:        ds 1
WAVE:           ds 1
ENEMIES:        ds NE_MAX*12
BULLETS:        ds NB_MAX*8
EBULLETS:       ds NEB_MAX*8
EXPLOSIONS:     ds NX_MAX*8
SP_SLOT:        ds 1
SP_PATTERN:     ds 1
SP_PAL:         ds 1
SP_VIS:         ds 1
SP_X:           ds 2
SP_Y:           ds 2
SP_TMP:         ds 1
DIG_VALUE:      ds 1
DIG_POS:        ds 1
EXP_X:          ds 2
EXP_Y:          ds 2
SPAWN_X:        ds 2
SPAWN_Y:        ds 2
SPAWN_TYPE:     ds 1
SPAWN_VY:       ds 1
SPAWN_PHASE:    ds 1
PSTRUCT:        ds 8
COPPER_RAM:     ds 50
NC_STATE:       ds 36
SFX_STATE:      ds 9
AUD_TMP:        ds 1
AUD_CH:         ds 1
AUD_SFXID:      ds 1
AUD_PTR:        ds 2
AUD_PL:         ds 1
AUD_PH:         ds 1
AUD_DUR:        ds 1
AUD_CTRL:       ds 1
AUD_FLAGS:      ds 1
AUD_AMP:        ds 1
AUD_NOISE:      ds 1
AUD_CHIPSEL:    ds 1

; sprite attribute shadow, 256-byte aligned (equated in next.inc)
        ORG SPR_SHADOW
        ds 640

; ---------------------------------------------------------------------------
; bank 5: tilemap and tile graphics (loaded straight from the .nex file)
; ---------------------------------------------------------------------------
        SLOT 0
        PAGE 6                          ; $0000-$1FFF = bank 3 lower half
        ORG $0038
        JP isr                          ; IM1 vector in RAM

        SLOT 2
        PAGE 10                         ; $4000-$5FFF = bank 5 lower half
        ORG $4800
        INCBIN "../assets/tilemap.bin"  ; 40x64 cells, 2 bytes each
        ORG $5C00
        INCBIN "../assets/tiles.bin"    ; 16 tiles, 32 bytes each

; ---------------------------------------------------------------------------
; Layer 2 pixel data: title banks 9..13, game 14..18, game over 19..23
; (generated include with SLOT/PAGE/INCBIN blocks)
; ---------------------------------------------------------------------------
        include "l2_banks.asm"

; ---------------------------------------------------------------------------
; NEX container
; ---------------------------------------------------------------------------
        SAVENEX OPEN "../build/neon_strike.nex", start, $BFF0
        SAVENEX CORE 3,0,6              ; 320x256 Layer 2 needs core 3.0.6
        SAVENEX CFG 0
        SAVENEX BANK 5, 2, 0, 3, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23
        SAVENEX CLOSE

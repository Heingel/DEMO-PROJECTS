; next.inc - ZX Spectrum Next ports and registers used by NEON STRIKE
; Reference: wiki.specnext.dev (official SpecNext wiki)

NR_SEL          equ $243B   ; NextReg select port
NR_DATA         equ $253B   ; NextReg data port

NR_PERIPH2      equ $06     ; audio chip mode
NR_CPU_SPEED    equ $07     ; CPU speed
NR_PERIPH3      equ $08     ; turbosound enable, contention, stereo mode
NR_PERIPH4      equ $09     ; AY mono, sprite lockstep, scanlines
NR_L2_BANK      equ $12     ; Layer 2 first 16K bank
NR_GLOBAL_TRANS equ $14     ; Layer 2/ULA transparent colour
NR_SPR_LAYERS   equ $15     ; sprite/layer priority and visibility
NR_CLIP_L2      equ $18     ; Layer 2 clip window
NR_CLIP_CTRL    equ $1C     ; clip index resets
NR_MMU0         equ $50     ; MMU slot 0 (8K)
NR_MMU1         equ $51     ; MMU slot 1 (8K)
NR_INT_CTRL     equ $C0     ; interrupt mode control
NR_TM_XMSB      equ $2F     ; tilemap X scroll high bits
NR_TM_XLSB      equ $30     ; tilemap X scroll low 8 bits
NR_TM_Y         equ $31     ; tilemap Y scroll
NR_SPR_NUM      equ $34     ; sprite number for attribute registers
NR_SPR_A0       equ $35     ; sprite attribute 0 (X low)
NR_SPR_A1       equ $36     ; sprite attribute 1 (Y low)
NR_SPR_A2       equ $37     ; sprite attribute 2 (palette, mirrors, X9)
NR_SPR_A3       equ $38     ; sprite attribute 3 (visible, extended, pattern)
NR_SPR_A4       equ $39     ; sprite attribute 4 (4-bit, N6, scale, Y9)
NR_COPPER_DATA  equ $60     ; copper program upload (auto-increment index)
NR_COPPER_LO    equ $61     ; copper list index low byte
NR_COPPER_HI    equ $62     ; copper control mode + index high bits
NR_PAL_IDX      equ $40     ; palette index
NR_PAL_VAL8     equ $41     ; palette value, 8-bit RRRGGGBB
NR_PAL_VAL9     equ $44     ; palette value, two writes for 9-bit colour
NR_PAL_CTRL     equ $43     ; palette select
NR_FALLBACK     equ $4A     ; fallback colour
NR_SPR_TRANS    equ $4B     ; sprite transparent index
NR_TM_TRANS     equ $4C     ; tilemap transparent index
NR_ULA_CTRL     equ $68     ; ULA output control
NR_L2_MODE      equ $70     ; Layer 2 resolution + palette offset
NR_TM_CTRL      equ $6B     ; tilemap control
NR_TM_ATTR      equ $6C     ; default tilemap attribute
NR_TM_BASE      equ $6E     ; tilemap base address
NR_TM_TILES     equ $6F     ; tile definitions base address

SPR_SEL         equ $303B   ; sprite/pattern slot select
SPR_ATTR        equ $57     ; sprite attribute upload port
SPR_PAT         equ $5B     ; sprite pattern upload port
L2_PORT         equ $123B   ; Layer 2 control/paging port

AY_SEL          equ $FFFD   ; AY register select + chip select
AY_DATA         equ $BFFD   ; AY register write

; NR $43 palette select values (auto-increment enabled)
PAL_ULA         equ $00     ; ULA first palette
PAL_L2          equ $10     ; Layer 2 first palette
PAL_SPR         equ $20     ; sprites first palette
PAL_TM          equ $30     ; tilemap first palette

; AY chip select bytes for port $FFFD (bit7=1, bits4-2=1)
; chip ids 1/2/3 select the three independent AY chips
CHIP_MUSIC      equ $FD     ; chip 1, left+right
CHIP_SFX        equ $DE     ; chip 2, left only
CHIP_DRUMS      equ $BF     ; chip 3, right only

; game states
ST_TITLE        equ 0
ST_PLAY         equ 1
ST_OVER         equ 2

; sprite slots
SPR_PLAYER      equ 0
SPR_ENEMY       equ 1       ; 1..16
SPR_BULLET      equ 17      ; 17..24
SPR_EBULLET     equ 25      ; 25..32
SPR_EXPLOSION   equ 33      ; 33..40
SPR_DIGIT       equ 41      ; 41..46
SPR_LIFE        equ 47      ; 47..49
SPR_USED        equ 50      ; sprites 0..49 are managed

; sprite pattern slots (4-bit patterns, 128 bytes each)
PAT_PLAYER      equ 0
PAT_ENEMY_A     equ 1
PAT_ENEMY_B     equ 2
PAT_ENEMY_C     equ 3
PAT_BULLET      equ 4
PAT_EBULLET     equ 5
PAT_EXP1        equ 6
PAT_DIGIT       equ 16      ; 16..25 = digits 0..9

; palette offsets for 4-bit sprites
PAL_PLAYER      equ 0
PAL_ENEMY_A     equ 1
PAL_ENEMY_B     equ 2
PAL_ENEMY_C     equ 3
PAL_BULLET      equ 4
PAL_EBULLET     equ 5
PAL_EXPLOSION   equ 6
PAL_DIGIT       equ 7

; sprite shadow RAM (256-byte aligned, slots 0..49 use at most 245 bytes)
SPR_SHADOW      equ $F300
SPR_SHADOW_HI   equ $F3

; copper raster line correction (calibrated with the emulator)
COPPER_Y_OFFSET equ 0

; entity struct layout (all entity arrays)
EN_ACTIVE       equ 0
EN_TYPE         equ 1
EN_X            equ 2       ; 16-bit, 9 bits used
EN_Y            equ 4       ; 16-bit signed, 9 bits used on screen
EN_VY           equ 6
EN_PHASE        equ 7
EN_BASE_X       equ 8       ; enemies only (struct size 12)
EN_TIMER        equ 1       ; explosions

NE_MAX          equ 16
NB_MAX          equ 8
NEB_MAX         equ 8
NX_MAX          equ 8

# NEON STRIKE — ZX Spectrum Next shooter

A complete vertical shooter for the **ZX Spectrum Next**, packaged as a single
`build/neon_strike.nex` (NEX V1.2, 19 RAM banks, ~305 KiB). It is a technology
demonstration as much as a game: nearly every visual and audio feature that the
original 48K Spectrum could not do is used at once.

## Controls

| Key | Action |
| --- | --- |
| **Enter** | Start / retry |
| **A** / **D** | Move left / right |
| **Space** | Fire (hold for repeated shots) |

Three lives, six-digit BCD score, three enemy types, enemy return fire,
explosions and a game-over screen with retry.

## Hardware features used

- **Layer 2 at 320×256, 8 bpp with 9-bit colour** (core 3.0.6+). Three complete
  full-colour screens — title, game and game over — are stored directly in Next
  RAM banks 9–23 inside the `.nex`; switching screens is just a write to NextReg
  `$12`. No runtime decompression or blitting is needed.
- **Tilemap starfield**: a 40×64 cell, 4-bit tilemap in bank 5 with per-pixel
  transparency, scrolled every frame by NextReg `$31`. The map repeats every 32
  rows, so scrolling wraps seamlessly for 256 pixels.
- **128 hardware sprites**, 4-bit patterns with per-sprite palette offsets:
  player, three enemy types, bullets, three explosion frames, score digits and
  life icons. Attributes are rebuilt each frame and uploaded through port `$57`.
- **Copper raster effects**: eight scanlines near the top of the screen are
  recoloured every frame through the Copper, producing a travelling rainbow.
  The Copper program is uploaded through NextReg `$60` and restarted in mode
  `%11` at every video frame; only the eight colour bytes change per frame.
- **Three AY-3-8912 chips (TurboSound Next, 9 channels) in stereo**: chip 1 plays
  a three-channel music loop (lead, bass, arpeggio) centred, chip 2 plays sound
  effects on the left, chip 3 plays drums on the right. Music and drums use a
  compact note-event format; effects use per-frame register streams.
- **IM1 frame synchronisation** with a RAM-resident interrupt vector in bank 3,
  running the game at 14 MHz with CPU contention disabled.

The ULA layer is kept enabled but its palette is set entirely to the global
transparent colour, so the tilemap can composite above Layer 2 without the ULA
fallback colour covering the background.

## Building

Requirements: **sjasmplus** (Z80N + `SAVENEX` support, tested with v1.24.1) and
Python 3 with Pillow and numpy only if you want to regenerate assets (the
generated files are committed).

```sh
make            # produces build/neon_strike.nex and build/neon_strike.sld
make assets     # regenerate art/sprite/tilemap/music data
make test       # headless verification in JNEXT
```

To run it on a Next, copy `build/neon_strike.nex` to the SD card and start it
from the NextZXOS browser, or load it in an emulator such as JNEXT, CSpect or
ZEsarUX.

## Verification

`make test` runs `tools/verify.py`, which drives JNEXT headless and checks:

1. the title composite renders (Layer 2 + tilemap + Copper),
2. the Copper changes scanline colours between frames,
3. Enter starts gameplay and hardware sprites are drawn,
4. the audio recording is non-silent.

The game logic was additionally exercised with scripted keypresses: enemy
waves spawn, bullets fire, kills increment the BCD score, collisions remove
lives, and at zero lives the game-over screen appears and Enter retries.

## Project layout

```
src/main.asm       entry point, memory map, assets and NEX container
src/next.inc       Next port/register equates and game constants
src/hw.asm         hardware setup, palette/sprite upload, Copper, frame ISR support
src/game.asm       input, game states, entities, collisions, sprite management
src/audio.asm      three-chip AY music, drums and sound-effect players
src/l2_banks.asm   generated Layer 2 banking include (SLOT/PAGE/INCBIN)
assets/            generated binary art, palettes, patterns and music data
tools/gen_assets.py  scenes, palettes, sprites, tilemap, Copper program
tools/gen_music.py   music and sound-effect event data
tools/verify.py      headless JNEXT checks
```

## References

Register and format behaviour follows the official SpecNext wiki
(<https://wiki.specnext.dev>), in particular the NEX file format, Layer 2,
tilemap, sprites, Copper, palettes and TurboSound Next documentation.

## Screenshots

- [Title screen](docs/title.png)
- [Gameplay](docs/gameplay.png)
- [Game over](docs/gameover.png)

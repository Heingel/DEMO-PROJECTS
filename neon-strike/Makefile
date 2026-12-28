SJASM ?= sjasmplus
PYTHON ?= python3
JNEXT ?= jnext

NEX := build/neon_strike.nex
SRC := src/main.asm src/next.inc src/hw.asm src/game.asm src/audio.asm src/l2_banks.asm

all: $(NEX)

$(NEX): $(SRC)
	mkdir -p build
	cd src && $(SJASM) --zxnext --fullpath --nologo --sld=../build/neon_strike.sld main.asm

# Regenerate art, sprite, tilemap and music data (needs Pillow and numpy).
# The generated files are committed, so this is only needed after editing
# tools/gen_assets.py or tools/gen_music.py.
assets:
	mkdir -p build
	$(PYTHON) tools/gen_assets.py
	$(PYTHON) tools/gen_music.py

# Headless verification in JNEXT: title render, Copper animation, gameplay
# sprites and non-silent three-chip audio.
test: $(NEX)
	JNEXT=$(JNEXT) $(PYTHON) tools/verify.py

clean:
	rm -rf build

.PHONY: all assets test clean

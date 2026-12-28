PYTHONPATH := tools/python
export PYTHONPATH

.PHONY: all assets browser c64 next disk test test-next

all: assets browser c64 next disk

assets:
	python3 tools/emberwild_assets.py

browser: assets
	python3 tools/build_browser.py
	node --check browser/game.js
	node --check browser/data.js

c64: assets
	mkdir -p build/c64
	ca65 -o build/c64/fast.o src/c64/fast.asm
	cl65 -t none -C src/c64/c64-game.cfg -O -Wl -Ln,build/c64/emberwild.labels -o build/c64/emberwild.bin src/c64/main.c src/c64/assets.c build/c64/fast.o

next: assets
	mkdir -p build/next dist/next
	z80asm -L -o build/next/emberwild.bin src/next/main.asm 2> build/next/labels.txt
	python3 tools/make_next_nex.py

disk: c64
	python3 tools/make_c64_disk.py

test: all
	node tools/test_browser.js
	python3 tools/test_c64_py65.py
	python3 tools/validate_artifacts.py

test-next: next
	python3 tools/test_next.py

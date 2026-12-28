# Emberwild

Emberwild est un mini-jeu d'aventure original réalisé en clean-room. Il ne reprend ni le binaire, ni le code, ni les assets, ni l'histoire du jeu commercial mentionné dans la demande initiale.

Le joueur guide une petite braise, allume trois balises, collecte des braises et revient au foyer avant l'aube.

## Cibles

- `dist/browser/emberwild.html` : jeu monobloc HTML/JavaScript, sans serveur ni dépendance externe.
- `dist/c64/emberwild.d64` : image disque Commodore 64 avec `boot` et `emberwild`, rendu en Multicolor Bitmap Mode.
- `dist/next/emberwild.nex` : programme ZX Spectrum Next utilisant Layer 2 en 256×192, 8 bits par pixel.

## Commandes

- Flèches ou WASD/ZQSD selon le clavier : déplacement.
- Entrée : commencer, pause ou retour au titre.
- `R` : recommencer.
- `P` : pause dans la version navigateur.
- Commandes tactiles dans la version navigateur.

## Compilation

Prérequis : Python 3 avec Pillow, Node.js, cc65 (`cl65`, `ca65`), `z80asm`, `c1541` et `make`.

```sh
make all
```

Les bibliothèques Python utilisées pour les assets et py65 sont installées localement dans `tools/python`; le Makefile ajoute ce chemin à `PYTHONPATH`.

Cibles individuelles :

```sh
make browser
make c64
make next
make disk
```

Les images PNG originales sont dans `assets/png`; les données converties sont dans `assets/generated`.

## Tests

```sh
make test
```

- `node tools/test_browser.js` teste la logique navigateur avec un DOM/canvas simulé : pause, déplacement, objets, défaite, expiration et monobloc.
- `python3 tools/test_c64_py65.py` exécute le binaire 6502 sous py65 : titre, entrées, déplacements, objets, pause, redémarrage et états de fin.
- `python3 tools/validate_artifacts.py` vérifie le monobloc HTML, le stub et la taille du D64, ainsi que l’en-tête et la décompression RLE du NEX.
- `python3 tools/test_next.py` (`make test-next`) génère les scripts JNEXT avec les adresses du build et vérifie la victoire, le timer et le déplacement Next.
- La capture Next peut être reproduite avec les options `--delayed-screenshot` de JNEXT.

Le workflow [GitHub Actions](../.github/workflows/emberwild.yml) installe les dépendances et exécute `make test` puis `make test-next` sur Ubuntu 24.04.

## Émulation Next

Le binaire JNEXT compilé est disponible ici :

```sh
tools/src/jnext/build/gui-release-non-pgo/jnext --load dist/next/emberwild.nex
```

Test headless sans carte SD :

```sh
tools/src/jnext/build/gui-release-non-pgo/jnext \
  --headless --no-sdcard --load dist/next/emberwild.nex \
  --delayed-keypress-frames 250 ENTER \
  --delayed-screenshot build/next/game.png \
  --delayed-screenshot-frames 750 \
  --delayed-automatic-exit-frames 770
```

## Émulation Commodore 64

VICE (`x64sc`) et `c1541` sont utilisés pour le disque et les tests. Après avoir fourni vos dumps légaux, lancez :

```sh
x64sc -attach dist/c64/emberwild.d64 -autostart build/c64/boot.prg
```

Si votre version de VICE ne démarre pas directement le PRG, attachez le D64 puis chargez le fichier `boot` depuis le disque.

### ROMs propriétaire

VICE ne fournit pas les ROMs C64/1541. Elles ne sont pas incluses dans ce projet. Placez vos dumps légaux dans :

- `roms/C64/` pour `kernal`, `basic` et `chargen`.
- `roms/DRIVES/` pour les ROMs du lecteur 1541, notamment `dir` et `drive-m2` selon la version de VICE.

Copiez ou liez ensuite ces fichiers vers `~/.vice/C64/` et `~/.vice/DRIVES/`, ou configurez VICE pour utiliser ces répertoires. Les tests py65 ne nécessitent aucune ROM.

## Outils du workspace

JNEXT, VICE, py65 et Pillow sont des outils de développement, pas des dépendances du jeu. Les sources et builds volumineux d'émulateurs sont exclus du suivi Git par `.gitignore`; VICE doit être installé sur la machine de test. Les tests py65 utilisent les bibliothèques locales de `tools/python`.

## Navigateur

Ouvrez `dist/browser/emberwild.html` dans un navigateur moderne. Les images PNG et les données sont incorporées dans le fichier.

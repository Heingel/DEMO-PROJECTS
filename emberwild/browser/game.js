(() => {
  const data = EMBERWILD_DATA;
  const canvas = document.getElementById("game");
  const ctx = canvas.getContext("2d");
  ctx.imageSmoothingEnabled = false;
  const images = {};
  const sprites = {};
  const cellPalettes = decode(data.cellPalettes);
  const font = decodeFont(data.fontChars, data.fontData);
  const keys = new Set();
  let state = "title";
  let paused = false;
  let last = 0;
  let game;

  function decode(value) {
    const binary = atob(value);
    const result = new Uint8Array(binary.length);
    for (let i = 0; i < binary.length; i++) result[i] = binary.charCodeAt(i);
    return result;
  }

  function decodeFont(chars, bytes) {
    const result = {};
    const raw = decode(bytes);
    chars.forEach((char, index) => {
      result[char] = Array.from(raw.slice(index * 7, index * 7 + 7));
    });
    return result;
  }

  function loadImage(name, value) {
    const image = new Image();
    image.src = "data:image/png;base64," + value;
    images[name] = image;
  }

  function loadSprite(name) {
    const [width, height] = data.spriteSizes[name];
    sprites[name] = { width, height, pixels: decode(data.sprites[name]) };
  }

  loadImage("game", data.gamePng);
  loadImage("title", data.titlePng);
  ["player0", "player1", "wisp", "beacon_unlit", "beacon_lit", "ember"].forEach(loadSprite);

  function tileAt(x, y) {
    const tx = Math.floor(x / 8);
    const ty = Math.floor(y / 8);
    if (ty < 0 || ty >= 12 || tx < 0 || tx >= 20) return "#";
    return data.mapRows[ty][tx];
  }

  function blocked(x, y) {
    const tile = tileAt(x, y);
    return tile === "#" || tile === "~";
  }

  function boxBlocked(x, y) {
    return blocked(x, y) || blocked(x + 5, y) || blocked(x, y + 5) || blocked(x + 5, y + 5);
  }

  function centerOfTile(tx, ty) {
    return { x: tx * 8 + 4, y: ty * 8 + 4 };
  }

  function findTiles(char) {
    const result = [];
    data.mapRows.forEach((row, ty) => {
      [...row].forEach((value, tx) => {
        if (value === char) result.push({ tx, ty });
      });
    });
    return result;
  }

  function resetGame() {
    const start = findTiles("S")[0];
    const startCenter = centerOfTile(start.tx, start.ty);
    const beacons = findTiles("B").map((tile, index) => ({
      x: tile.tx * 8,
      y: tile.ty * 8,
      lit: false,
      index,
    }));
    const embers = findTiles("E").map((tile, index) => {
      const center = centerOfTile(tile.tx, tile.ty);
      return { x: center.x - 2, y: center.y - 2, collected: false, index };
    });
    const wispTiles = [{ tx: 17, ty: 1 }, { tx: 3, ty: 8 }];
    const wisps = wispTiles.map((tile, index) => {
      const center = centerOfTile(tile.tx, tile.ty);
      return { x: center.x - 4, y: center.y - 4, index };
    });
    game = {
      player: { x: startCenter.x - 4, y: startCenter.y - 4, frame: 0 },
      start: startCenter,
      beacons,
      embers,
      wisps,
      hearts: 3,
      time: 120,
      invulnerable: 0,
      frame: 0,
      message: "",
    };
    paused = false;
  }

  function intersects(a, b) {
    return a.x < b.x + b.w && a.x + a.w > b.x && a.y < b.y + b.h && a.y + a.h > b.y;
  }

  function playerBox() {
    return { x: game.player.x + 1, y: game.player.y + 1, w: 6, h: 6 };
  }

  function beep(frequency, duration = 0.08) {
    try {
      const AudioContext = window.AudioContext || window.webkitAudioContext;
      const audio = new AudioContext();
      const oscillator = audio.createOscillator();
      const gain = audio.createGain();
      oscillator.frequency.value = frequency;
      gain.gain.value = 0.04;
      oscillator.connect(gain);
      gain.connect(audio.destination);
      oscillator.start();
      oscillator.stop(audio.currentTime + duration);
      oscillator.onended = () => audio.close();
    } catch (_) {}
  }

  function hurt() {
    if (game.invulnerable > 0) return;
    game.hearts--;
    game.invulnerable = 120;
    game.player.x = game.start.x - 4;
    game.player.y = game.start.y - 4;
    beep(90, 0.18);
    if (game.hearts <= 0) {
      state = "lose";
      game.message = "GAME OVER";
    }
  }

  function updateWisp(wisp, dt) {
    const dx = game.player.x - wisp.x;
    const dy = game.player.y - wisp.y;
    const length = Math.hypot(dx, dy) || 1;
    const speed = 11 * dt;
    const nx = wisp.x + dx / length * speed;
    const ny = wisp.y + dy / length * speed;
    if (!boxBlocked(nx, wisp.y)) wisp.x = nx;
    if (!boxBlocked(wisp.x, ny)) wisp.y = ny;
    if (intersects(playerBox(), { x: wisp.x + 1, y: wisp.y + 1, w: 6, h: 6 })) hurt();
  }

  function update(dt) {
    if (state !== "play" || paused) return;
    game.frame += dt;
    game.invulnerable = Math.max(0, game.invulnerable - dt * 60);
    game.time = Math.max(0, game.time - dt);
    if (game.time <= 0) {
      state = "lose";
      game.message = "L AUBE EST PASSEE";
      return;
    }
    let dx = 0;
    let dy = 0;
    if (keys.has("arrowleft") || keys.has("a") || keys.has("q")) dx--;
    if (keys.has("arrowright") || keys.has("d")) dx++;
    if (keys.has("arrowup") || keys.has("w")) dy--;
    if (keys.has("arrowdown") || keys.has("s")) dy++;
    if (dx && dy) {
      dx *= 0.7071;
      dy *= 0.7071;
    }
    const speed = 30 * dt;
    const nx = game.player.x + dx * speed;
    const ny = game.player.y + dy * speed;
    if (!boxBlocked(nx, game.player.y)) game.player.x = nx;
    if (!boxBlocked(game.player.x, ny)) game.player.y = ny;
    game.player.x = Math.max(0, Math.min(152, game.player.x));
    game.player.y = Math.max(0, Math.min(88, game.player.y));
    game.player.frame = Math.floor(game.frame * 6) % 2;
    const box = playerBox();
    game.beacons.forEach(beacon => {
      if (!beacon.lit && intersects(box, { x: beacon.x, y: beacon.y, w: 8, h: 8 })) {
        beacon.lit = true;
        beep(520 + beacon.index * 90);
      }
    });
    game.embers.forEach(ember => {
      if (!ember.collected && intersects(box, { x: ember.x, y: ember.y, w: 4, h: 4 })) {
        ember.collected = true;
        beep(760, 0.05);
      }
    });
    game.wisps.forEach(wisp => updateWisp(wisp, dt));
    if (state !== "play") return;
    const lit = game.beacons.filter(beacon => beacon.lit).length;
    const distance = Math.hypot(game.player.x + 4 - game.start.x, game.player.y + 4 - game.start.y);
    if (lit === 3 && distance < 7) {
      state = "win";
      game.message = "VOUS AVEZ GAGNE";
      beep(880, 0.3);
    }
  }

  function logicalColor(x, y, semantic) {
    const cell = Math.floor(y / 8) * 40 + Math.floor(x / 4);
    return data.palette[cellPalettes[cell * 3 + semantic - 1]];
  }

  function drawSprite(sprite, x, y, map = true) {
    const originY = map ? 40 : 0;
    for (let sy = 0; sy < sprite.height; sy++) {
      for (let sx = 0; sx < sprite.width; sx++) {
        const semantic = sprite.pixels[sy * sprite.width + sx];
        if (!semantic) continue;
        const logicalX = x + sx;
        const logicalY = y + sy + originY;
        ctx.fillStyle = logicalColor(logicalX, logicalY, semantic);
        ctx.fillRect(logicalX * 2, logicalY, 2, 1);
      }
    }
  }

  function drawText(text, x, y, scale = 1, semantic = 3) {
    let cursor = x;
    for (const char of text.toUpperCase()) {
      const glyph = font[char] || font["?"];
      glyph.forEach((row, gy) => {
        for (let gx = 0; gx < 5; gx++) {
          if (!(row & (1 << (4 - gx)))) continue;
          for (let sy = 0; sy < scale; sy++) {
            for (let sx = 0; sx < scale; sx++) {
              const logicalX = cursor + gx * scale + sx;
              const logicalY = y + gy * scale + sy;
              ctx.fillStyle = logicalColor(logicalX, logicalY, semantic);
              ctx.fillRect(logicalX * 2, logicalY, scale * 2, scale);
            }
          }
        }
      });
      cursor += 6 * scale;
    }
  }

  function drawHud() {
    const lit = game.beacons.filter(beacon => beacon.lit).length;
    const collected = game.embers.filter(ember => ember.collected).length;
    const time = Math.ceil(game.time);
    drawText(`B${lit}/3 E${collected} V${game.hearts} T${time}`, 4, 30, 1, 3);
    if (paused) drawText("PAUSE", 68, 74, 2, 3);
    if (state === "win" || state === "lose") {
      const width = game.message.length * 6 - 1;
      drawText(game.message, Math.max(2, Math.floor((160 - width) / 2)), 164, 1, 3);
    }
  }

  function render() {
    ctx.clearRect(0, 0, 320, 200);
    if (state === "title") {
      if (images.title.complete) ctx.drawImage(images.title, 0, 0, 320, 200);
      return;
    }
    if (images.game.complete) ctx.drawImage(images.game, 0, 0, 320, 200);
    game.embers.forEach(ember => {
      if (!ember.collected) drawSprite(sprites.ember, ember.x, ember.y);
    });
    game.beacons.forEach(beacon => {
      drawSprite(beacon.lit ? sprites.beacon_lit : sprites.beacon_unlit, beacon.x, beacon.y);
    });
    game.wisps.forEach(wisp => drawSprite(sprites.wisp, wisp.x, wisp.y));
    if (game.invulnerable <= 0 || Math.floor(game.invulnerable / 4) % 2 === 0) {
      drawSprite(game.player.frame ? sprites.player1 : sprites.player0, game.player.x, game.player.y);
    }
    drawHud();
  }

  function frame(timestamp) {
    const dt = Math.min(0.05, (timestamp - last) / 1000 || 0);
    last = timestamp;
    update(dt);
    render();
    requestAnimationFrame(frame);
  }

  function keyName(event) {
    return event.key.toLowerCase();
  }

  window.addEventListener("keydown", event => {
    const key = keyName(event);
    if (["arrowleft", "arrowright", "arrowup", "arrowdown", " "].includes(key)) event.preventDefault();
    if (event.repeat) return;
    keys.add(key);
    if (key === "enter") {
      if (state === "title") {
        resetGame();
        state = "play";
      } else if (state === "play") {
        paused = !paused;
      } else {
        state = "title";
      }
    }
    if (key === "r") {
      resetGame();
      state = "play";
    }
    if (key === "p" && state === "play") paused = !paused;
  });
  window.addEventListener("keyup", event => keys.delete(keyName(event)));
  window.addEventListener("blur", () => keys.clear());

  document.querySelectorAll("[data-key]").forEach(button => {
    const key = button.dataset.key;
    button.addEventListener("pointerdown", event => {
      event.preventDefault();
      keys.add(key);
    });
    ["pointerup", "pointerleave", "pointercancel"].forEach(name => {
      button.addEventListener(name, () => keys.delete(key));
    });
  });

  resetGame();
  requestAnimationFrame(frame);
})();

const assert = require("assert");
const fs = require("fs");
const vm = require("vm");

const listeners = {};
const context2d = {
  clearRect() {},
  drawImage() {},
  fillRect() {},
  imageSmoothingEnabled: true,
};
const canvas = { getContext: () => context2d };
const document = {
  getElementById: () => canvas,
  querySelectorAll: () => [],
};
const window = {
  addEventListener: (name, callback) => { listeners[name] = callback; },
};
class ImageMock {
  constructor() { this.complete = true; }
}
const sandbox = {
  console,
  document,
  window,
  Image: ImageMock,
  requestAnimationFrame: () => {},
  atob: value => Buffer.from(value, "base64").toString("binary"),
};
sandbox.globalThis = sandbox;
vm.createContext(sandbox);
vm.runInContext(fs.readFileSync("browser/data.js", "utf8"), sandbox);
let source = fs.readFileSync("browser/game.js", "utf8");
source = source.replace(
  "  resetGame();\n  requestAnimationFrame(frame);",
  "  globalThis.__emberwildTest = { get state() { return state; }, get game() { return game; }, get paused() { return paused; }, update, resetGame };\n  resetGame();\n  requestAnimationFrame(frame);"
);
vm.runInContext(source, sandbox);
const api = sandbox.__emberwildTest;
const key = (type, value, repeat = false) => listeners[type]({ key: value, repeat, preventDefault() {} });

assert.strictEqual(api.state, "title");
key("keydown", "Enter");
key("keyup", "Enter");
assert.strictEqual(api.state, "play");
assert.strictEqual(api.game.wisps[1].y, 64);
key("keydown", "Enter", true);
key("keyup", "Enter");
assert.strictEqual(api.paused, false);
key("keydown", "Enter");
key("keyup", "Enter");
assert.strictEqual(api.paused, true);
const pausedTime = api.game.time;
api.update(1 / 60);
assert.strictEqual(api.game.time, pausedTime);
key("keydown", "Enter");
key("keyup", "Enter");
assert.strictEqual(api.paused, false);

const startX = api.game.player.x;
key("keydown", "d");
api.update(1 / 60);
key("keyup", "d");
assert(api.game.player.x > startX);
api.game.beacons.forEach(beacon => { beacon.lit = true; });
api.game.player.x = api.game.start.x - 4;
api.game.player.y = api.game.start.y - 4;
api.update(1 / 60);
assert.strictEqual(api.state, "win");

key("keydown", "r");
key("keyup", "r");
assert.strictEqual(api.state, "play");
assert.strictEqual(api.game.hearts, 3);
api.game.beacons.forEach(beacon => { beacon.lit = true; });
api.game.hearts = 1;
api.game.invulnerable = 0;
api.game.player.x = api.game.start.x - 4;
api.game.player.y = api.game.start.y - 4;
api.game.wisps[0].x = api.game.player.x;
api.game.wisps[0].y = api.game.player.y;
api.game.wisps[1].x = 150;
api.game.wisps[1].y = 80;
api.update(1 / 60);
assert.strictEqual(api.state, "lose");
assert.strictEqual(api.game.message, "GAME OVER");

key("keydown", "r");
key("keyup", "r");
const ember = api.game.embers[0];
api.game.player.x = ember.x;
api.game.player.y = ember.y;
api.game.invulnerable = 999;
api.update(1 / 60);
assert.strictEqual(ember.collected, true);
api.game.time = 0.001;
api.update(0.01);
assert.strictEqual(api.state, "lose");
assert.strictEqual(api.game.message, "L AUBE EST PASSEE");

const monobloc = fs.readFileSync("dist/browser/emberwild.html", "utf8");
assert(!monobloc.includes("__DATA__"));
assert(!monobloc.includes("__GAME__"));
assert(monobloc.includes("data:image/png;base64,"));
console.log("browser logic, edge cases and monobloc OK");

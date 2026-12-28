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
  "  globalThis.__emberwildTest = { get state() { return state; }, get game() { return game; }, update, resetGame };\n  resetGame();\n  requestAnimationFrame(frame);"
);
vm.runInContext(source, sandbox);
const api = sandbox.__emberwildTest;
const key = (type, value) => listeners[type]({ key: value, preventDefault() {} });
assert.strictEqual(api.state, "title");
key("keydown", "Enter");
assert.strictEqual(api.state, "play");
assert.strictEqual(api.game.wisps[1].y, 64);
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
assert.strictEqual(api.state, "play");
assert.strictEqual(api.game.hearts, 3);
const monobloc = fs.readFileSync("dist/browser/emberwild.html", "utf8");
assert(!monobloc.includes("__DATA__"));
assert(!monobloc.includes("__GAME__"));
assert(monobloc.includes("data:image/png;base64,"));
console.log("browser logic and monobloc OK");

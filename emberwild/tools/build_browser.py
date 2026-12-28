from pathlib import Path

root = Path(__file__).resolve().parents[1]
template = (root / "browser" / "template.html").read_text(encoding="utf-8")
data = (root / "browser" / "data.js").read_text(encoding="utf-8")
game = (root / "browser" / "game.js").read_text(encoding="utf-8")
output = template.replace("__DATA__", data).replace("__GAME__", game)
target = root / "dist" / "browser" / "emberwild.html"
target.parent.mkdir(parents=True, exist_ok=True)
target.write_text(output, encoding="utf-8")
print(target, target.stat().st_size)

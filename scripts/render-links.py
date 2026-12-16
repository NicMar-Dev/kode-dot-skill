"""Resolve local links for the standalone release Markdown."""
import re
import sys
from pathlib import Path
from urllib.parse import urlsplit

root = Path(__file__).resolve().parents[1]
file = Path(sys.argv[1])
repo = f"https://github.com/NicMar-Dev/kode-dot-skill"
version = sys.argv[2]

def resolve(match):
    url = urlsplit(match[2])
    if url.scheme or not url.path:
        return match[0]
    target = (file.parent / url.path).resolve()
    kind = "tree" if target.is_dir() else "blob"
    href = f"{repo}/{kind}/v{version}/{target.relative_to(root).as_posix()}"
    return match[1] + href + ("#" + url.fragment if url.fragment else "") + ")"

in_code = False
for line in file.read_text(encoding="utf-8").splitlines(keepends=True):
    if line.startswith("```"):
        in_code = not in_code
    if not in_code:
        line = re.sub(r"(\[[^\]]*\]\()([^)]*)\)", resolve, line)
    print(line, end="")

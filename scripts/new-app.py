"""Create a Kode Dot project from a bundled template using only Python 3."""
import argparse
import json
from pathlib import Path
import re
import shutil

assets = Path(__file__).resolve().parents[1] / "assets"
templates = {p.name[4:]: p for p in assets.glob("app_*") if p.is_dir()}
parser = argparse.ArgumentParser(description=__doc__)
mode = parser.add_mutually_exclusive_group()
mode.add_argument("--list", action="store_true", help="List available template keys")
mode.add_argument("--dry-run", action="store_true", help="Validate and preview without writing")
parser.add_argument("destination", nargs="?", type=Path, help="New directory, basename is the project ID")
parser.add_argument("--template", choices=sorted(templates), default="minimal_c")
parser.add_argument("--title", help="Launcher title, defaults to project ID")
parser.add_argument("--category", choices="ai communication games media tools wireless".split())
parser.add_argument("--description", help="Replace the template description in appdata/app.json")
args = parser.parse_args()
if args.list:
    if args.destination is not None:
        parser.error("--list takes no destination")
    print("\n".join(sorted(templates)))
    parser.exit()
if args.destination is None:
    parser.error("Provide a destination or use --list")
dest = args.destination.absolute()
if not re.fullmatch("[a-z0-9_]{1,31}", dest.name):
    parser.error("Use 1–31 lowercase ASCII letters, digits or underscores for the project ID")
title = dest.name if args.title is None else args.title.strip()
if not title.isprintable() or not 1 <= len(title.encode()) <= 31:
    parser.error("Use a printable title of 1–31 UTF-8 bytes")
source = templates[args.template]
if assets in dest.resolve().parents:
    parser.error("Choose a destination outside the bundled assets directory")

def read(path):
    return (source / path).read_text(encoding="utf-8")

cmake = read("CMakeLists.txt")
project = f"project({source.name})"
main = read("main/app_main.c")
matches = list(re.finditer(r'^KODE_APP_MANIFEST\("[^"]*", "([a-z]+)"\);$', main, re.M))
if cmake.count(project) != 1 or len(matches) != 1:
    parser.error("Unexpected template layout. Check project() and KODE_APP_MANIFEST.")
match = matches[0]
category = args.category or match[1]
manifest = f'KODE_APP_MANIFEST({json.dumps(title, ensure_ascii=False)}, "{category}");'
changes = {
    "CMakeLists.txt": cmake.replace(project, f"project({dest.name})"),
    "main/app_main.c": main[:match.start()] + manifest + main[match.end():],
}
if args.description is not None:
    data = json.loads(read("appdata/app.json"))
    data["description"] = args.description
    changes["appdata/app.json"] = json.dumps(data, ensure_ascii=False, indent=2) + "\n"

if args.dry_run:
    if dest.exists() or dest.is_symlink() or not dest.parent.is_dir():
        parser.error("Use a new directory under an existing parent")
    print(f"Would create {dest} from {args.template} (title={title!r}, category={category})")
    parser.exit()

try:
    dest.mkdir()
except OSError as exc:
    parser.error(str(exc))
ignore = shutil.ignore_patterns("build", "managed_components", "sdkconfig", "sdkconfig.old",
                                "dependencies.lock", "*.log", ".git", ".DS_Store", "__pycache__")
shutil.copytree(source, dest, dirs_exist_ok=True, ignore=ignore)
for path, text in changes.items():
    (dest / path).write_text(text, encoding="utf-8")
print(f"Created {dest}. Review README.md and appdata/app.json before publishing.")

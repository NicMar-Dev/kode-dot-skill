#!/usr/bin/env bash
# Validate the skill: metadata, JSON/YAML, links, code fences, scripts.
# Usage: bash scripts/validate.sh
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT" || exit 1
FAIL=0

python3 - <<'PY' || FAIL=1
import json, os, re, sys
from pathlib import Path

try:
    import yaml
except ImportError:
    print("install pyyaml: python3 -m pip install pyyaml")
    sys.exit(1)

root = Path(".").resolve()
errors = []

version = (root / "VERSION").read_text(encoding="utf-8").strip()
if not re.fullmatch(r"\d+\.\d+\.\d+", version):
    errors.append(f"VERSION is not semver: {version!r}")

# Bundled templates track the reviewed pins, even when the catalog also
# accepts an older release. Leave user projects outside this check.
pins = {}
for line in (root / "LAST_VERIFIED").read_text(encoding="utf-8").splitlines():
    key, _, value = line.partition(": ")
    if key.endswith("-sdk"):
        pins[key] = value

templates = sorted(p for p in (root / "assets").glob("app_*") if p.is_dir())
expected = {p.name for p in templates}

# Only count the folder column. Mentions in examples or routing tables
# must not hide a missing template entry.
for index in ("README.md", "README.es.md", "SKILL.md", "assets/README.md", "references/index.md"):
    path = root / index
    if not path.is_file():
        errors.append(f"{index}: missing template index")
        continue
    folders = set()
    for line in path.read_text(encoding="utf-8").splitlines():
        cells = line.strip().split("|", 2)
        if len(cells) != 3 or cells[0]:
            continue
        cell = cells[1].strip()
        if index == "references/index.md":
            match = re.fullmatch(r"\[assets/(app_[^/]+)/\]\(\.\./assets/\1/\)", cell)
        elif index == "assets/README.md":
            match = re.fullmatch(r"`(app_[^/]+)/`", cell)
        else:
            match = re.fullmatch(r"`assets/(app_[^/]+)/`", cell)
        if match:
            name = match[1]
            if name in folders:
                errors.append(f"{index}: duplicate template row for {name}")
            folders.add(name)
    for name in sorted(expected - folders):
        errors.append(f"{index}: missing template row for {name}")
    for name in sorted(folders - expected):
        errors.append(f"{index}: unknown template {name}")

for template in templates:
    defaults = template / "sdkconfig.defaults"
    if not defaults.is_file():
        errors.append(f"{defaults}: missing configuration")
    else:
        with defaults.open(encoding="utf-8") as config:
            header = config.readline().split()
        if header[:2] != ["#", template.name]:
            errors.append(f"{defaults}: expected header starting with '# {template.name}'")

    path = template / "main/idf_component.yml"
    try:
        deps = yaml.safe_load(path.read_text(encoding="utf-8"))["dependencies"]
        module = template.name[4:]
        required = {"kodediy/kode"}
        if f"kode-{module}-sdk" in pins:
            required.add(f"kodediy/{module}")
        for missing in required.difference(deps):
            errors.append(f"{path}: missing {missing}")
        for name, spec in deps.items():
            if not name.startswith("kodediy/"):
                continue
            component = name.split("/", 1)[1]
            repo = f"kode-{component}-sdk"
            if repo not in pins:
                repo = "kode-sdk"
            expected = {"git": f"https://github.com/kodediy/{repo}.git",
                        "path": f"components/{component}", "version": pins[repo]}
            if "override_path" in spec or any(spec.get(k) != v for k, v in expected.items()):
                errors.append(f"{path}: {name} must match {expected} without override_path")
    except (OSError, KeyError, TypeError, AttributeError, yaml.YAMLError) as exc:
        errors.append(f"{path}: invalid dependency manifest: {exc}")

for path in root.rglob("*.json"):
    try:
        json.loads(path.read_text(encoding="utf-8"))
    except Exception as exc:
        errors.append(f"{path}: invalid JSON: {exc}")

for path in list(root.rglob("*.yml")) + list(root.rglob("*.yaml")):
    try:
        yaml.safe_load(path.read_text(encoding="utf-8"))
    except Exception as exc:
        errors.append(f"{path}: invalid YAML: {exc}")

for path in root.rglob("*.md"):
    text = path.read_text(encoding="utf-8")
    fences = sum(1 for line in text.splitlines() if line.startswith("```"))
    if fences % 2:
        errors.append(f"{path}: odd number of code fences ({fences})")
    for m in re.finditer(r"\[[^\]]*\]\(([^)]+)\)", text):
        link = m.group(1).strip()
        if link.startswith(("#", "http://", "https://", "mailto:")):
            continue
        target = link.split("#", 1)[0]
        if not target:
            continue
        resolved = (path.parent / target).resolve()
        try:
            resolved.relative_to(root)
        except ValueError:
            errors.append(f"{path}: link escapes the repo: {link}")
            continue
        if not resolved.exists():
            errors.append(f"{path}: missing link target: {link}")
    for m in re.finditer(r"`((?:references|assets|scripts)/[A-Za-z0-9_./-]+)`", text):
        if not (root / m.group(1)).exists():
            errors.append(f"{path}: missing path in backticks: {m.group(1)}")

for script in sorted((root / "scripts").glob("*.sh")):
    if not os.access(script, os.X_OK):
        errors.append(f"{script}: not executable")

skill = (root / "SKILL.md").read_text(encoding="utf-8")
try:
    header = re.match(r"^---\n(.*?)^---[ \t]*$", skill, re.M | re.S)
    meta = yaml.safe_load(header[1]) if header else None
    if not isinstance(meta, dict) or meta.get("name") != "kode-dot":
        errors.append("SKILL.md: expected YAML frontmatter with name kode-dot")
    elif not isinstance(meta.get("description"), str) or not meta["description"].strip():
        errors.append("SKILL.md: expected a nonempty description")
except yaml.YAMLError as exc:
    errors.append(f"SKILL.md: invalid YAML: {exc}")

try:
    config = yaml.safe_load((root / "agents/openai.yaml").read_text(encoding="utf-8"))
    interface = config["interface"]
    for field in ("display_name", "short_description", "default_prompt"):
        if not isinstance(interface[field], str) or not interface[field].strip():
            errors.append(f"agents/openai.yaml: expected nonempty {field}")
    if "$kode-dot" not in str(interface["default_prompt"]).split():
        errors.append("agents/openai.yaml: default_prompt must invoke $kode-dot")
    if config["policy"]["allow_implicit_invocation"] is not True:
        errors.append("agents/openai.yaml: expected implicit invocation enabled")
except (OSError, KeyError, TypeError, yaml.YAMLError) as exc:
    errors.append(f"agents/openai.yaml: {exc}")

if errors:
    print("\n".join(errors))
    sys.exit(1)
print(f"metadata, links and fences OK (version {version})")
PY

python3 scripts/docs-index.py --check || FAIL=1
python3 scripts/test-new-app.py || FAIL=1
python3 scripts/test-cli.py || FAIL=1
python3 scripts/test-doctor.py || FAIL=1
for f in scripts/*.sh ci/*.sh; do
  bash -n "$f" || { echo "syntax error: $f"; FAIL=1; }
  if command -v shellcheck >/dev/null 2>&1; then
    shellcheck -S warning "$f" || FAIL=1
  fi
done

if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  git diff --check || FAIL=1
fi

if [ "$FAIL" -ne 0 ]; then
  echo "validation failed"
  exit 1
fi
echo "all checks passed"

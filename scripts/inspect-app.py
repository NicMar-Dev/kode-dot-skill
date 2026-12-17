"""Inspect an ESP-IDF Kode Dot project without executing project code."""
import re
from pathlib import Path
from diagnostics import ROOT, parser, report

cli = parser(__doc__)
cli.add_argument("project", type=Path)
args = cli.parse_args()
try:
    import yaml
except ImportError:
    report(args, 2, issues=["Install PyYAML with python3 -m pip install pyyaml"])

base = args.project.resolve()
issues = []
pins = []
try:
    versions = yaml.safe_load((ROOT / "LAST_VERIFIED").read_text(encoding="utf-8"))
    for name in ("CMakeLists.txt", "main/CMakeLists.txt"):
        if not (base / name).is_file():
            issues.append(f"Missing {name}. Check the project root and component registration.")
    for name in ("sdkconfig", "sdkconfig.defaults"):
        path = base / name
        if path.is_file():
            match = re.search(r'^CONFIG_IDF_TARGET="?([\w-]+)', path.read_text(encoding="utf-8"), re.M)
            if match and match[1] != "esp32p4":
                issues.append(f"{name} targets {match[1]}. Check esp32p4 before rebuilding.")
    manifest = base / "main/idf_component.yml"
    data = yaml.safe_load(manifest.read_text(encoding="utf-8"))
    if not isinstance(data, dict) or not isinstance(data.get("dependencies"), dict):
        report(args, 2, issues=["Expected a dependencies mapping in main/idf_component.yml"])
    deps = data["dependencies"]
    if "kodediy/kode" not in deps:
        issues.append("Missing kodediy/kode dependency")
    for key, spec in deps.items():
        if not isinstance(key, str) or not key.startswith("kodediy/"):
            continue
        component = key.split("/", 1)[1]
        repo = f"kode-{component}-sdk"
        if repo not in versions:
            repo = "kode-sdk"
        spec = spec if isinstance(spec, dict) else {"version": spec}
        pin = spec.get("version")
        pins.append(f"{key} {pin}")
        if pin != versions[repo]:
            issues.append(f"{key} differs from reviewed {versions[repo]}. Check compatibility before migrating.")
        if spec.get("git") not in (f"https://github.com/kodediy/{repo}.git",
                                   f"git@github.com:kodediy/{repo}.git") or \
                spec.get("path") != f"components/{component}" or "override_path" in spec:
            issues.append(f"Review {key} source, component path and overrides against catalog rule B1")
except (OSError, UnicodeError, yaml.YAMLError) as exc:
    report(args, 2, issues=[f"Cannot read project metadata ({type(exc).__name__}). Check path and YAML."])
report(args, int(bool(issues)), project=str(base), dependencies=pins, issues=issues)

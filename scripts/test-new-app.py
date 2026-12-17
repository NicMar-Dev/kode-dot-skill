"""Offline smoke tests for the bundled project generator."""
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[1]

def generate(dest, *args, success=True, skill=root):
    result = subprocess.run([sys.executable, str(skill / "scripts/new-app.py"), str(dest), *args],
                            capture_output=True, text=True)
    assert result.returncode == (0 if success else 2), result.stderr

with tempfile.TemporaryDirectory() as tmp:
    base = Path(tmp)
    templates = sorted((root / "assets").glob("app_*"))
    assert templates
    for template in templates:
        dest = base / ("demo_" + template.name)
        generate(dest, "--template", template.name[4:], "--title", 'Café "A"',
                 "--description", "Prueba", "--category", "media")
        assert f"project({dest.name})" in (dest / "CMakeLists.txt").read_text()
        assert r'KODE_APP_MANIFEST("Café \"A\"", "media");' in (dest / "main/app_main.c").read_text()
        assert json.loads((dest / "appdata/app.json").read_text())["description"] == "Prueba"
        for name in ("main/idf_component.yml", "main/CMakeLists.txt", "sdkconfig.defaults"):
            assert (dest / name).read_bytes() == (template / name).read_bytes()
    generate(base / "Bad-ID", success=False)
    generate(base / "long_title", "--title", "é" * 16, success=False)
    assert not (base / "long_title").exists()
    # Use a disposable skill so even a regression cannot modify the checkout.
    skill = base / "skill"
    (skill / "scripts").mkdir(parents=True)
    shutil.copy(root / "scripts/new-app.py", skill / "scripts")
    shutil.copytree(root / "assets/app_minimal_c", skill / "assets/app_minimal_c")
    generate(skill / "assets/other", skill=skill, success=False)
    alias = base / "alias"
    try:
        alias.symlink_to(skill / "assets/app_minimal_c", target_is_directory=True)
    except OSError:
        print("Skipping symlink check (symlink creation unavailable)")
    else:
        generate(alias / "nested", skill=skill, success=False)
        assert not (alias / "nested").exists()
    canvas = base / "canvas"
    generate(canvas, "--template", "canvas")
    generate(canvas, success=False)
    assert 'KODE_APP_MANIFEST("canvas", "games");' in (canvas / "main/app_main.c").read_text()
    print(f"{len(templates)} templates and input checks passed")

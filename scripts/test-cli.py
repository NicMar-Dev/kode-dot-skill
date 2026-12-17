"""Offline diagnostic and generator regression tests."""
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile

scripts = Path(__file__).resolve().parent


def invoke(name, *args, status=0):
    proc = subprocess.run([sys.executable, str(scripts / (name + ".py")), *args],
                          capture_output=True, text=True)
    assert proc.returncode == status, (args, proc.stdout, proc.stderr)
    return proc.stdout


with tempfile.TemporaryDirectory() as tmp:
    # Missing tools must produce actionable JSON even without an SDK.
    doctor = subprocess.run([sys.executable, str(scripts / "doctor.py"), "--json"],
                            env=dict(os.environ, PATH=tmp), capture_output=True, text=True)
    assert doctor.returncode == 1
    assert any("idf.py" in issue for issue in json.loads(doctor.stdout)["issues"])
    project = Path(tmp) / "demo"
    templates = invoke("new-app", "--list").splitlines()
    assert templates == sorted(p.name[4:] for p in (scripts.parent / "assets").glob("app_*") if p.is_dir())
    for name in templates:
        invoke("new-app", project, "--template", name, "--dry-run")
        assert not project.exists()
        source = scripts.parent / "assets" / ("app_" + name)
        assert json.loads(invoke("inspect-app", source, "--json"))["ok"]
    invoke("new-app", project)
    invoke("new-app", project, "--dry-run", status=2)
    manifest = project / "main/idf_component.yml"
    original = manifest.read_text()
    manifest.write_text(original.replace("version: v", "version: old"))
    (project / "sdkconfig").write_text('CONFIG_IDF_TARGET="esp32s3"\n')
    result = json.loads(invoke("inspect-app", project, "--json", status=1))
    assert any("esp32s3" in i for i in result["issues"])
    assert any("differs" in i for i in result["issues"])
    manifest.write_text("invalid: [")
    assert not json.loads(invoke("inspect-app", project, "--json", status=2))["ok"]
    assert manifest.read_text() == "invalid: ["
print("CLI previews, reviewed pins, target mismatch and malformed YAML passed")

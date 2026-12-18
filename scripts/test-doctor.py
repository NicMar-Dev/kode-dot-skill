"""Exercise the diagnostic CLI on each runner, without installing ESP-IDF."""
import json
import os
from pathlib import Path
import platform
import subprocess
import sys
import tempfile


def doctor(directory, status):
    result = subprocess.run(
        [sys.executable, str(Path(__file__).with_name("doctor.py")), "--json"],
        env=dict(os.environ, PATH=str(directory)), capture_output=True, text=True,
    )
    assert result.returncode == status, (result.stdout, result.stderr)
    data = json.loads(result.stdout)
    assert data["system"] == platform.system()
    assert data["exit_code"] == status and data["ok"] == (status == 0)
    return data


with tempfile.TemporaryDirectory(prefix="Kode tools ") as folder:
    root = Path(folder)
    assert any("idf.py missing" in issue for issue in doctor(root, 1)["issues"])
    for tool in ("git", "cmake", "ninja", "riscv32-esp-elf-gcc"):
        path = root / (tool + ".cmd" if os.name == "nt" else tool)
        path.write_text("@echo test\n" if os.name == "nt" else "#!/bin/sh\necho test\n")
        path.chmod(0o755)
    idf = root / "idf.py"
    for version, status in (("6.1", 1), ("6.1.10", 1), ("6.1.1", 0)):
        idf.write_text(f"#!/usr/bin/env python3\nprint('ESP-IDF v{version}')\n")
        idf.chmod(0o755)
        data = doctor(root, status)
        assert len(data["tools"]) == 5 and "ESP-IDF v" + version in data["tools"][3]
        if status:
            assert len(data["issues"]) == 1 and "idf.py" in data["issues"][0]
print("doctor missing tools and version checks passed on", platform.system())

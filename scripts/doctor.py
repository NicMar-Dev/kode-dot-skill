"""Check the active ESP32-P4 development environment."""
import importlib.util
import platform
import re
import shutil
import sys
from diagnostics import parser, report, run

args = parser(__doc__).parse_args()
checks = []
issues = []
if sys.version_info < (3, 8):
    issues.append("Use Python 3.8+")
for tool in ("git", "cmake", "ninja", "idf.py", "riscv32-esp-elf-gcc"):
    path = shutil.which(tool)
    if not path:
        issues.append(f"{tool} missing. Install build tools and activate ESP-IDF 6.1.1 for esp32p4.")
        continue
    code, output = run([path, "--version"])
    checks.append(f"{tool} = {path} ({output.splitlines()[0] if output else 'unknown'})")
    if code or (tool == "idf.py" and not re.search(r'\bv6\.1\.1\b', output)):
        issues.append(f"Check {tool} in an activated ESP-IDF 6.1.1 shell")
if not importlib.util.find_spec("yaml"):
    issues.append("Install PyYAML with python3 -m pip install pyyaml for validation")
report(args, int(bool(issues)), system=platform.system(), python=platform.python_version(),
       tools=checks, emulator=shutil.which("kode-emu") or "optional, unavailable", issues=issues)

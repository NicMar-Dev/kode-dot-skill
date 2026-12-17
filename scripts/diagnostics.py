"""Common reporting for read-only Kode Dot checks."""
import argparse
import json
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]


def parser(description):
    cli = argparse.ArgumentParser(description=description)
    cli.add_argument("--json", action="store_true", help="Print one JSON report")
    return cli


def run(argv, timeout=30):
    try:
        result = subprocess.run(argv, capture_output=True, text=True, errors="replace",
                                timeout=timeout, cwd=ROOT)
        return result.returncode, (result.stdout + result.stderr).strip()
    except (OSError, subprocess.TimeoutExpired) as exc:
        return 2, str(exc)


def report(args, code, **data):
    if args.json:
        print(json.dumps(dict(ok=code == 0, exit_code=code, **data), ensure_ascii=False))
    else:
        for key, value in data.items():
            if isinstance(value, list):
                value = "\n  ".join(value) or "none"
            print(f"{key}: {value}")
    raise SystemExit(code)

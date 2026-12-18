"""Check an archived kode-emu review independently of its boot verdict."""
import argparse
import json
from pathlib import Path
import re
import sys


def check(directory, template):
    verdict = json.loads((directory / "verdict.json").read_text())
    checks = {c["name"]: c for c in verdict["checks"]}
    required = ("kodeos_boots", "installs", "app_starts", "home_by_reset", "no_crash")
    if not verdict["ok"] or not all(checks[c]["ok"] for c in required):
        raise ValueError("incomplete or failed boot review")
    if checks["app_starts"]["detail"] != "booted app_" + template:
        raise ValueError("unexpected project")
    # KodeOS itself can initialize BLE and log transport errors. Only assess
    # the installed application's session, up to the return to the launcher.
    log = (directory / "console.log").read_text(errors="replace")
    start = re.search(r"Project name:\s+app_" + template + r"\b", log)
    if not start:
        raise ValueError("missing app boot marker")
    session = re.split(r"(?m)^.*?(?:Project name:|rst:0x|ESP-ROM:)", log[start.end():], 1)[0]
    if template == "ble":
        if re.search(r"no CP_INIT|Failed to get ESP_Hosted", session):
            raise ValueError("C5 transport failed after handoff")
        scan = re.search(r"kdrv\.ble scan: (\d+) device", session)
        if not scan:
            raise ValueError("no completed BLE scan")
        return "BLE scan completed, devices found = " + scan[1]

    from PIL import Image

    def screen(name):
        with Image.open(directory / (name + ".png")) as im:
            if im.size != (410, 502):
                raise ValueError("unexpected display size")
            return im.convert("RGB")

    if template == "minimal_c":
        digits = [screen(n).crop((95, 132, 205, 216)).tobytes()
                  for n in ("before", "after_top", "three_presses", "after_reset")]
        if len(set(digits[:3])) != 3 or digits[0] != digits[-1]:
            raise ValueError("counter did not change twice and reset")
        return "counter changed twice and returned to its initial value"

    if "kaos.imu up" not in session:
        raise ValueError("IMU did not start")
    # Count distinct text bands inside the five dark widgets, excluding title.
    # A wrapped value adds a band. The three axis rows also need numeric text.
    im = screen("sample")
    bands = []
    for y in range(75, 502):
        if any(im.getpixel((x, y))[0] > 170 for x in range(50, 360)):
            if not bands or y - bands[-1][-1] > 5:
                bands.append([])
            bands[-1].append(y)
    if len(bands) != 5 or any(b[0] - a[0] < 50 for a, b in zip(bands, bands[1:])):
        raise ValueError(f"expected five evenly spaced, single-line IMU rows (bands: {len(bands)})")
    for band in bands[:3]:
        if not any(r > 200 and b < 90 for y in band for x in range(90, 330)
                   for r, g, b in [im.getpixel((x, y))]):
            raise ValueError("missing IMU values")
    return "IMU initialized and five rows fit the screen"


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("template", choices=("minimal_c", "imu", "ble"))
    cli.add_argument("directory", type=Path)
    args = cli.parse_args()
    try:
        print(check(args.directory, args.template))
    except (OSError, KeyError, ValueError, TypeError) as exc:
        sys.exit(f"{args.template} review failed: {exc}")

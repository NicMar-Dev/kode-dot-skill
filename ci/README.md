# CI build validation

`scripts/ci-build.sh` performs the real ESP-IDF build check for every template
under `assets/app_*` that has a top-level `CMakeLists.txt`. GitHub Actions runs each template in a separate job.

## Local usage

Prerequisites:

- **ESP-IDF v6.1.1** with `esp32p4` support (see `references/project-setup.md`).
- **Network access**: the component manager fetches `kode-sdk`, `kbsp` and the
  other template dependencies from GitHub on the first build of each copy.
- **Python 3 + PyYAML** for `scripts/validate.sh`, unless you pass
  `--skip-validate`.

The script works with macOS's stock bash 3.2 and Linux bash. It looks for
ESP-IDF in this order:

1. `idf.py` already in `PATH`.
2. `$IDF_PATH/export.sh` when `IDF_PATH` is set (sourced only if `idf.py` is
   not already in `PATH`).
3. `~/esp/esp-idf/export.sh` and
   `~/.espressif/tools/activate_idf_v6.1.1.sh` when present.

If none is found, the script prints installation and activation commands for
ESP-IDF v6.1.1 and exits non-zero.

On macOS, install ESP-IDF 6.1.1 with EIM and activate it in the terminal:

```bash
. ~/.espressif/tools/activate_idf_v6.1.1.sh
idf.py --version    # ESP-IDF v6.1.1
```

Then from the repository root:

```bash
bash scripts/validate.sh              # metadata, links, shellcheck
scripts/ci-build.sh                   # validate, then build every template
scripts/ci-build.sh app_imu app_canvas
scripts/ci-build.sh --skip-validate --check-prereqs
scripts/ci-build.sh --help
```

What the build does:

- Selects every `assets/app_*` directory with a top-level `CMakeLists.txt`
  (or the templates named as arguments), so new module templates are picked
  up automatically.
- Copies each template to a fresh directory under `${TMPDIR:-/tmp}` and removes
  generated `build/`, `managed_components/`, `dist/`, `.git/`, `sdkconfig`,
  `sdkconfig.old` and `dependencies.lock` from the copy.
- Exports `IDF_TARGET=esp32p4`, runs `idf.py -C <copy> set-target esp32p4`,
  then `idf.py -C <copy> build`.
- Deletes all temporary copies on exit (including on failure) and prints a
  pass/fail summary for every template. Exit status is non-zero if any build
  fails.

`--check-prereqs` checks bash, the validation script, Python/PyYAML and
ESP-IDF, then exits 0 when ready or 1 when something is missing. It does not
build anything.

## GitHub Actions

The source repository defines Kode Dot CI in `.github/workflows/kode-build.yml`.
Pull requests to any branch, pushes to main, manual runs and version tags validate
the skill, compare ZIP and tar.gz, and test discovery with Codex CLI in an
isolated project. Each template then builds in the ESP-IDF 6.1.1 container.
Check individual jobs for the first compiler error. Jobs run independently.

The weekly audit runs Mondays at 06:17 UTC on the default branch. Download
the audit artifact to compare published releases and documentation hashes.
This job never writes to the repository. Run it locally with
`python3 scripts/audit.py --json` or add `--offline` to skip network requests.

## Release procedure

After merging and reviewing the CI results, create and push an annotated
v-prefixed tag matching VERSION on the reviewed commit. Only a tag push
starts publication. The release job creates a draft from the changelog,
uploads the three packages and SHA256SUMS, downloads them and verifies the
hashes before publishing. Failed uploads leave a draft. Re-run the failed job
to replace incomplete draft assets. A published release cannot be overwritten
by this workflow. Creating or changing workflows requires workflow write access.

Local package test on Linux or macOS with Git, unzip, tar, diff and Codex CLI:

```bash
bash scripts/package.sh
python3 scripts/test-package.py
```

## Emulator regression checks

Run **Kode Dot emulator** from Actions → Run workflow. It builds the counter
and IMU from source, installs each under KodeOS and uploads the console,
screenshots and verdicts. The separate checker compares the counter area
after one press, three presses and reset, and checks that the IMU starts
with three numeric axis rows and two additional rows. The workflow needs
no radio, account credentials, connected board or external app service.
The regular CI runs offline doctor tests with simulated tools on Linux,
Windows and macOS. ESP-IDF firmware builds run on Linux.

To repeat locally, put kode-emu v0.5.0 on PATH, install Pillow in the active
Python environment and activate ESP-IDF 6.1.1. On Linux x86_64 the preparation
script downloads and verifies esp-emu 1.6.0 and KodeOS v0.1.6. Use a fresh
working directory outside the skill for every run. Run from the skill root.

```bash
set -e
work=$(mktemp -d)
bash ci/prepare-emulator.sh "$work/host"
export KODE_EMU_ESP_EMU="$work/host/esp-emu"
export KODE_IMAGE_DIR="$work/images"
bash scripts/ci-build.sh minimal_c imu
for app in minimal_c imu; do
  kode-emu review "$work/images/app_$app.bin" "ci/scenarios/$app.json" \
    --kodeos "$work/host" --out "$work/$app"
  python3 ci/check-review.py "$app" "$work/$app"
done
```

Set `KODE_IMAGE_DIR` only when retaining binaries. Each successful build
copies its app image there before removing its temporary project.

### Radio diagnostic

Run this separately with `KODE_EMU_C5` pointing to the directory containing
the C5 v0.1.4 merged image and ELF. It deliberately fails if the app never
completes a scan, even if the basic verdict is green. The [emulator guide](../references/emulator-and-modules.md)
describes the direct-boot comparison and known handoff issue.

```bash
bash scripts/ci-build.sh ble
kode-emu review "$work/images/app_ble.bin" ci/scenarios/ble.json \
  --kodeos "$work/host" --out "$work/ble"
python3 ci/check-review.py ble "$work/ble"
```

### Functional evidence

Record the build, installation and return, functional result, and physical
test separately for each app. Preserve the console and screenshots. For file
operations also inspect the bytes on the card. Suggested controlled cases
for the emulator's interactive window follow.

| App | Action and acceptance |
|---|---|
| IMU and dashboard | Set motion to −600, 800 and 0 mg. Check the signs and allow 2 mg of quantization. Verify the first good IMU reading turns the LED green. |
| NFC | Hold UID `04A1B2C3D4E5F6` and tap Read. Check all seven bytes. Use a writable physical Type 2 tag for Write and verify. |
| IR learning | Insert a blank FAT32 card, tap Read and send NEC address 0, command 16. Check `sd/remote000.txt` contains `nec 0x0000 0x0010`. |
| Files | Create a folder containing a known CSV. Open it, compare the byte count and return with Up. |
| Audio | Play a mono 48 kHz 16-bit WAV, stop it manually, then try a stereo 22.05 kHz file and check rejection. |
| Network | Enable Wi-Fi, wait for an address and valid time. Verify the HTTPS title and use a private TLS broker and unique test topics for MQTT. The placeholder cannot connect. |

Final checks on a physical Dot include speaker quality, compass calibration,
BLE reception, NFC writing, and the four J3 modules with their intended hardware.

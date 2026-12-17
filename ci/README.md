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

# CI build validation

`scripts/ci-build.sh` performs the real ESP-IDF build check for every template
under `assets/app_*` that has a top-level `CMakeLists.txt`. This directory holds
the ready-to-enable GitHub Actions workflow that runs it in CI.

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

## Enabling the GitHub Actions workflow

The workflow template is `ci/github-actions-build.yml`. It is intentionally
not under `.github/workflows/` yet: the authenticated `gh` token used for this
work has only `gist`, `read:org` and `repo` scopes, and GitHub rejects pushes
that add workflow files without the `workflow` scope.

To enable it, the maintainer must refresh the token with the `workflow` scope
or create the file in the GitHub web UI:

```bash
gh auth refresh -h github.com -s workflow
mkdir -p .github/workflows
cp ci/github-actions-build.yml .github/workflows/kode-build.yml
git add .github/workflows/kode-build.yml
git commit -m "ci: add ESP-IDF template build workflow"
git push origin main    # or master, depending on the default branch
```

Alternatively, create `.github/workflows/kode-build.yml` in GitHub's web UI
and paste the contents of `ci/github-actions-build.yml`; after that the
workflow can also be started with **Actions → Kode Dot CI → Run workflow**
(`workflow_dispatch`).

### What the workflow runs

- `validate` job: checks out the repo, sets up Python 3.12, installs PyYAML
  with pip, and runs `bash scripts/validate.sh`.
- `build` job (after `validate`): checks out the repo and uses Espressif's
  official composite action `espressif/esp-idf-ci-action@v1.2.0` with
  `esp_idf_version: v6.1.1` and `target: esp32p4`. The action runs the official
  Docker image `espressif/idf:v6.1.1` and executes
  `bash scripts/ci-build.sh --skip-validate` inside it, building every
  `assets/app_*` template in isolated temporary copies.

Verified upstream references (checked while preparing this template):

- Docker Hub `espressif/idf:v6.1.1` exists (linux/amd64 and linux/arm64,
  published 2026-11-13, digest
  `sha256:2b4f966c37eaedc19542b0637a5f850b2eff9478d8e858192aa0073d92c2dc91`).
  The image sets `IDF_PATH=/opt/esp/idf` and its entrypoint activates the
  toolchain, as documented in Espressif's v6.1.1 IDF Docker Image guide.
- `espressif/esp-idf-ci-action` release `v1.2.0` exists and takes
  `esp_idf_version`, `target` and `command` inputs, running the matching
  `espressif/idf:<version>` image.
- ESP-IDF git tag `v6.1.1` exists upstream.

The workflow triggers on push and pull requests to `main` and `master`, plus
manual `workflow_dispatch`. Build failures and compiler logs appear in the
normal Actions job log for the `build` job; no artifacts are uploaded and no
cache is configured because each isolated build runs in a fresh container and
the component manager populates `managed_components/` per template. If builds
become slow, a future change can cache the Docker image or the component
manager cache without changing the validation logic.

## Notes

- The workflow file is valid YAML. PyYAML's `safe_load` uses YAML 1.1, which
  parses the bare `on:` key as boolean `True`; GitHub uses YAML 1.2 and reads
  it as the string `on`. To validate syntax without YAML 1.1 key coercion, use
  `python3 -c "import yaml; yaml.load(open('ci/github-actions-build.yml'), Loader=yaml.BaseLoader)"`.
- Do not run `ci-build.sh` against the working tree directly; it always builds
  from temporary copies so `sdkconfig`, `managed_components/`, `build/` and
  `PROJECT_VER` changes never touch the repo.

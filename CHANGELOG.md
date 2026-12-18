# Changelog

All notable changes to this skill. The format follows Keep a Changelog and
SemVer.

## 2.0.1 — 2026-12-18

- Show one IMU axis per row and update the status LED on the first sample.
  Document the 200 ms delay and the speaker amplifier's startup behavior.
- Add a manual Linux emulator workflow for the counter and IMU, plus a
  separate BLE scan check. A successful boot alone can hide a C5 link failure
  after installation. See the emulator guide for the reproduction steps.
- Exercise doctor on Linux, macOS and Windows with simulated build tools.
  Run idf.py with the active Python interpreter.

## 2.0.0 — 2026-12-17

- Add NFC UID reading, text writing with read-back verification, configurable
  NEC transmission and numbered NEC capture files on microSD.
- Index all twenty templates. Hardware validation remains pending.

## 1.9.0 — 2026-12-17

- Add four microSD templates for WAV playback, recording, read-only browsing
  and CSV motion logs. Recording and logging require an explicit button press.
- Correct three template headers and check all five template indexes for
  missing, duplicate or stale rows.

## 1.8.1 — 2026-12-17

### Fixed

- `references/index.md`: added `app_dashboard`, `app_wifi_http`, `app_mqtt`
  and `app_ble` to the intent routing and Templates table.
- `assets/app_dashboard/sdkconfig.defaults`: corrected the header comment
  from `app_minimal_c` to `app_dashboard`.

## 1.8.0 — 2026-12-17

- Add four standalone templates for an LVGL sensor dashboard, HTTPS JSON,
  MQTT telemetry and BLE discovery. Use saved Wi-Fi networks without embedding credentials.
- Exercise all twelve projects in the generator and CI matrix.
- Include setup instructions and manual test scenarios in English and Spanish.

## 1.7.0 — 2026-12-17

- Preview projects without writing files and list available templates.
- Add JSON environment diagnostics, read-only project inspection and audits.
- Test archive parity and Codex discovery. Build each ESP32-P4 template in
  a separate CI job and run a weekly read-only audit.
- Verify downloaded assets in a draft before publishing a version tag.
- Expand English and Spanish usage examples and Codex troubleshooting guidance.

## 1.6.0 — 2026-12-17

- Rechecked 176 sitemap entries, 174 Markdown hashes, two HTML landing pages,
  the upstream template pin, catalog rule B1 and seven published releases.
  SDK and module versions remain unchanged.
- Compare upstream releases and the template pin with LAST_VERIFIED. Return
  a nonzero status on drift or failed queries and show the full catalog rule.
- Check bundled dependency pins offline. Reject generator destinations within
  bundled assets, including symlink aliases.

- Built app_camera for ESP32-P4 with ESP-IDF 6.1.1. Hardware testing remains pending.
- Add Codex interface metadata, bilingual installation and invocation examples,
  workspace guidance, package support and metadata validation.

## 1.5.0 — 2026-12-16

- Add a bilingual official directory generated from the reviewed sitemap and link local guides by task.
- Add a maintenance guide, offline directory checks and automatic inclusion of new references in the Markdown package.
- Update kode-emu to v0.5.0 in the guides and correct browser fallback checks.
- Propagate documentation check failures to the upstream audit.

## 1.4.0 — 2026-12-16

- Generate projects from eight bundled templates with scripts/new-app.py.
- Separate project editing, building, device flashing and publication.
- Parse skill metadata as YAML and check both YAML extensions.

## 1.3.1 — 2026-12-16

### Changed

- Audit pass for 2026-12-16: docs baseline unchanged (176 sitemap URLs, 174
  Markdown pages with 0 drift); kode-sdk/KodeOS v0.1.6, kode-emu v0.4.0,
  Camera v0.1.2, Mesh v0.1.1, Robotics v0.1.1, F*CK v0.2.3, template pin
  v0.1.5 and catalog rule B1/module list unchanged.
- `references/versions.md` now records unreleased kode-sdk `develop` work
  merged 16 Dec (PRs #396–#398): several `kode_screen` screens, widget
  placement and new widgets, `kode_screen_wait_frame()`, the P4 pixel
  accelerator node stage (`kstage`), and widgets drawn by that engine. It is
  explicitly not part of v0.1.6.
- `references/standard-api.md` adds a v0.1.6 warning beside the simple-screen
  API so the unreleased calls are not mixed into a v0.1.6 project.
- Dates refreshed to 2026-12-16 (`SKILL.md`, `README*`, `versions.md`,
  `emulator-and-modules.md`, `LAST_VERIFIED`).

## 1.3.0 — 2026-12-15

### Added

- `references/kody-and-assets.md`: Kody/Lottie animation player (`kui_kody_*`),
  pack reader/validator (`kui_pack_*`), `kode.json` schema, pack layout,
  install/update workflow, limits, runtime memory/performance, Kconfig/CMake
  requirements and examples. Calls out verified v0.1.6 discrepancies (built-in
  animation list and official pack file count vs the docs).
- `references/recipes.md`: new recipes for BLE HID mouse/keyboard, MQTT
  (task and AO layers), RFID T5577 write/emulation, infrared NEC/raw
  capture/replay, speaker streaming and low-power rest/sleep/off (`kode_rest`,
  `kode_sys_rest`, `kode_sys_power_sleep`; no task-layer `kode_power_sleep` in
  v0.1.6).
- Four complete module templates: `assets/app_camera/`, `assets/app_mesh/`,
  `assets/app_robotics/` and `assets/app_fck/`, each with pinned kode-sdk
  v0.1.6 + module dependency, module Kconfig, `appdata/app.json`, README and a
  safe button-triggered demo (Camera JPEG, Mesh receive-only LoRa, Robotics
  watchdog-fed motor, F*CK passive Wi-Fi/BLE survey).
- Full docs drift baseline: `scripts/check-docs.sh` and
  `scripts/docs-manifest.tsv` cover all 176 sitemap URLs (174 hashed Markdown
  pages + 2 landing URLs without `.md`), with read-only checks and an explicit
  `--update` refresh; `scripts/check-upstream.sh` now runs it.
- Real-build CI automation: `scripts/ci-build.sh` builds every `assets/app_*`
  template in isolated copies with ESP-IDF 6.1.1 for `esp32p4`;
  `ci/github-actions-build.yml` is a ready-to-enable GitHub Actions workflow
  (official Espressif CI action / `espressif/idf:v6.1.1`) and `ci/README.md`
  explains local and CI usage.

### Changed

- `SKILL.md`, `references/index.md`, `README.md`, `README.es.md`,
  `assets/README.md` and `scripts/package.sh` route and package 20 references
  and eight templates; `ci/` is included in the package. The skill description
  now covers Kody/Lottie and the expansion modules.
- `references/module-recipes.md`, `emulator-and-modules.md`,
  `lvgl-cookbook.md`, `ui-and-display.md` and `recipes.md` cross-link the new
  templates and references; `versions.md` and `LAST_VERIFIED` record the full
  docs baseline and refresh workflow.
- The GitHub Actions workflow is staged under `ci/` rather than
  `.github/workflows/` because the current `gh` token lacks the `workflow`
  scope; `ci/README.md` has the exact enable steps.

### Verified

- `bash scripts/validate.sh` and `bash scripts/package.sh` pass; every script
  passes `bash -n` and `shellcheck -S warning`; all JSON/YAML and Markdown
  links/fences validate.
- Live docs check: 174 Markdown pages fetched and matched the manifest; the 2
  landing URLs without `.md` are reported unchanged.
- Base templates were syntax-checked against kode-sdk v0.1.6 + LVGL 9.6;
  module templates and all new APIs were checked against the published module
  and kode-sdk headers. A full `idf.py build` was not run here because ESP-IDF
  is not installed; `scripts/ci-build.sh` is prepared for that check and the
  workflow activates after `gh auth refresh -h github.com -s workflow`.

## 1.2.9 — 2026-12-15

### Added

- `references/kode-sys.md`: complete map of every public `kode_sys` call in
  kode-sdk v0.1.6 — 47 requests, 43 commands and 48 immediate calls — with
  each request's answer signal, `kode_sys_*_answer_t` type and fields, plus
  door/queue/lent-buffer rules and published events.
- `references/module-recipes.md`: task-layer and AO recipes for the four
  module SDKs: Camera (photos, video, autofocus, touch focus), Mesh (LoRa
  receive/send, GNSS, AO requests), Robotics (motors, stepper, servo,
  outputs, watchdog, faults), and F*CK (passive/active Wi-Fi and BLE, nRF
  2.4 GHz, GNSS, sub-GHz listen/capture/decode and transmit cautions).

### Changed

- `SKILL.md`, `references/index.md`, `README.md`, `README.es.md` and
  `scripts/package.sh` route and package 19 references; the skill
  description now mentions the expansion modules.
- `references/active-objects.md` and `references/emulator-and-modules.md`
  point to the two new references; module review date is 2026-12-15.

### Verified

- All 47 request rows, answer signals and answer types were checked against
  `kode_sys.h`/`kqp_signals.h` at kode-sdk v0.1.6; module recipes were built
  from the published module SDK headers and examples.
- `scripts/validate.sh` and `scripts/package.sh` pass. No new upstream
  release or docs change since the 2026-12-15 audit: kode-sdk/KodeOS v0.1.6,
  kode-emu v0.4.0, Camera v0.1.2, Mesh v0.1.1, Robotics v0.1.1, F*CK v0.2.3.

## 1.2.8 — 2026-12-15

### Changed

- Noted unreleased upstream work: **kode-sdk `develop` (15 Dec) adds an app
  `data/` folder** packed into `.kfw` and read as `data/<name>`. kodeOS
  v0.1.6 refuses such a package, so the skill says not to use `data/` with a
  v0.1.6 pin.
- `standard-api.md` now states v0.1.6 supports only `sd/` and `flash/`.
- `testing-and-tools.md` adds `kmirror.py` for a live board mirror.
- Dates refreshed to 2026-12-15. Docs (50 pages, 176 sitemap URLs) and
  published releases are unchanged: kode-sdk/KodeOS v0.1.6, kode-emu v0.4.0,
  Camera v0.1.2, Mesh v0.1.1, Robotics v0.1.1, F*CK v0.2.3.

## 1.2.7 — 2026-12-14

### Fixed

- `SKILL.md`: typo "The first files the app" → "The first category files the
  app".
- `emulator-and-modules.md`: clarified that J3/microSD hot-plug is in
  kode-emu `main` (esp-emu 1.4.0), not in the v0.4.0 release.
- `scripts/macos-setup.sh`: initialise `rc` before the ERR trap (ShellCheck
  SC2154).
- `scripts/validate.sh`: `cd` with an explicit failure, and require
  `shellcheck -S warning` (all scripts are clean).

### Audit

- No upstream changes since 2026-12-14's earlier audit: 50 docs pages
  identical, 176 sitemap URLs, kode-sdk/KodeOS v0.1.6, kode-emu v0.4.0,
  module SDKs at Camera v0.1.2 / Mesh v0.1.1 / Robotics v0.1.1 /
  F\*CK v0.2.3, catalog rules hash unchanged.
- Templates re-checked against v0.1.6 headers and LVGL 9.6.
- `scripts/validate.sh` and `scripts/package.sh` pass.

## 1.2.6 — 2026-12-14

### Changed

- **kode-camera-sdk v0.1.2**, **kode-mesh-sdk v0.1.1** and
  **kode-robotics-sdk v0.1.1** (14 Dec): all lend J3 by IO on kode-sdk
  v0.1.6. Mesh also ends a listen with its packet. The "not run on a module
  yet" caveats are unchanged.
- Docs (50 skill pages, 176 sitemap URLs), kode-sdk/KodeOS v0.1.6,
  kode-emu v0.4.0, kode-fck-sdk v0.2.3 and the catalog rules are unchanged.

## 1.2.5 — 2026-12-11

### Changed

- Audit pass, no upstream changes: the docs (50 pages, 176 sitemap URLs),
  kode-sdk/KodeOS v0.1.6, kode-emu v0.4.0 (main ahead, unreleased),
  kode-fck-sdk v0.2.3, the other module SDKs and the catalog rules are all
  unchanged since 2026-12-10.
- Fixed a stale review date in `emulator-and-modules.md` and a stale docs
  date in `versions.md`.
- `scripts/*.sh` are now executable, and `validate.sh` checks it.
- Re-verified: the five template C files pass
  `gcc -fsyntax-only -Wall -Wextra -Werror` against the v0.1.6 headers and
  LVGL 9.6; internal links, JSON/YAML, fences and script syntax pass.

## 1.2.4 — 2026-12-10

### Changed

- **kode-fck-sdk v0.2.3** (9 Dec): each band is sent through the leg the
  schematic labels (`fck_bsp` routing fix).
- Dates refreshed to 2026-12-10. Docs (50 pages, 176 sitemap URLs),
  kode-sdk/KodeOS v0.1.6, kode-emu v0.4.0 and the catalog rules are
  unchanged.

## 1.2.3 — 2026-12-09

### Changed

- **kode-fck-sdk v0.2.2** (8 Dec): lends J3 by IO under kode-sdk v0.1.6's
  pin names, and keeps the GNSS SDA and nRF recovery fixes.
- Dates refreshed to 2026-12-09. Docs (50 pages, 176 sitemap URLs) and the
  published kode-sdk/KodeOS/kode-emu releases are unchanged.

## 1.2.2 — 2026-12-07

### Changed

- Audit correction: `kode-emu` `main` is ahead of v0.4.0 (esp-emu 1.4.0 and
  J3/microSD hot-plug, 6 Dec) with no new release. The skill notes this and
  still recommends pinning v0.4.0.
- `emulator-and-modules.md` review date refreshed.
- No docs or release changes were found; the 50 documentation pages the skill
  uses are byte-identical to 2026-12-04, the sitemap still has 176 URLs, and
  kode-sdk/KodeOS remain v0.1.6.

## 1.2.1 — 2026-12-07

### Changed

- Refresh audit: the docs site and the published releases of kode-sdk,
  KodeOS, kode-emu and the module SDKs are unchanged since 2026-12-04;
  dates updated.
- `SKILL.md` optimised: hard rules and quality bar merged, duplicated task
  and reference tables trimmed.
- The component graph now lives only in `versions.md`; `project-setup.md`
  links to it.
- The module table now lives only in `emulator-and-modules.md`; `hardware.md`
  links to it.
- `scripts/validate.sh` remains the local gate; no Actions workflow is
  committed because the GitHub token lacks `workflow` scope.

## 1.2.0 — 2026-12-04

First public repository release.

### Added

- `references/index.md`, a task → file router.
- `references/versions.md`: v0.1.5 vs v0.1.6 matrix, component graph, module
  SDKs, and the procedure to refresh the skill.
- `references/testing-and-tools.md`: `kode-emu review` scenarios, `test
  component=…`, host tests, `kcli.py`, screenshots, core dumps.
- `references/console.md`: kodeOS console verbs, the protocol, `kcli.py` and
  the BLE console.
- `references/recipes.md`: BLE peripheral, HTTP headers, NFC messages, audio
  and IMU.
- `references/power-and-security.md`: battery budget, TLS, pairing, secrets.
- `references/arduino.md`: the Arduino board entry, pins, what works.
- `assets/app_imu/`, a complete IMU readout template.
- `scripts/package.sh` and `scripts/check-upstream.sh`.
- `VERSION`, `LAST_VERIFIED`, `CHANGELOG.md`, `NOTICE.md`, `README.es.md`.
- `scripts/validate.sh`, a local validation runner.
- A clear **AI-assisted** provenance note.

### Changed

- `SKILL.md` is now a router (~280 lines) instead of a 426-line mini-reference.
- `troubleshooting.md` has an index of exact error strings.
- All references, templates and scripts are aligned to kode-sdk **v0.1.6**.
- The templates pin v0.1.6; the upstream template still pins v0.1.5 and both
  pass catalog B1.

## 1.1.0 — 2026-12-04

### Added

- kode-sdk v0.1.6 support: J3 pins IO8–IO21, HTTP request headers, NFC
  255/491 B limits, 2 h audio recording and microphone stream, 96 B file
  names and 87 B write paths, JPEG, `kode_draw_pixels`, LED current, and the
  `pin_power_5v_cut` event.
- v0.1.6-specific notes in the API, hardware and troubleshooting references.

### Changed

- All version pins from v0.1.5 to v0.1.6.

## 1.0.0 — 2026-12-01

### Added

- The first skill: project setup, standard API, C patterns, display/LVGL,
  active objects, hardware, emulator/modules, publishing, troubleshooting.
- Three templates: `app_minimal_c`, `app_canvas`, `app_lvgl_ui`.
- macOS preflight and setup scripts.

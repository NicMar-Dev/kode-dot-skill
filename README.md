# kode-dot — agent skill

[Local guides](references/index.md) · [Components and drivers](references/hardware.md) · [Official directory](references/official.md) · [Maintenance](references/maintenance.md) · [Compatibility](references/versions.md)

An agent skill for building apps on the **Kode Dot**, the pocket ESP32-P4
handheld running **KodeOS**. It covers C apps with the kode SDK, the simple
screen (`kode_screen`), LVGL 9.6 with `kscreen`/`kui`, the sensors, audio,
NFC/RFID/IR, Wi-Fi/BLE/HTTP/MQTT, the J3 expansion header, the Camera, Mesh,
Robotics and F\*CK modules, Kody/Lottie animation packs, testing and
publishing.

[Leer en español](README.es.md)

> **Created with AI.** This skill was assembled and checked by an AI agent
> (OpenCode, DeepSeek V4.1 Flash) from the official Kode documentation and
> repositories. It is **not an official Kode product**. Verify a pin, a limit
> or a call against the SDK tag before relying on it. See [NOTICE.md](NOTICE.md).

**Last verified: 2026-12-16 · kode-sdk v0.1.6 · KodeOS v0.1.6.**

## Install

Copy the repository root into the skills directory your agent reads.

| Agent / scope | Destination |
|---|---|
| OpenCode, global | `~/.config/opencode/skills/kode-dot/` |
| OpenCode, per project | `<project>/.opencode/skills/kode-dot/` |
| Agents that use `~/.agents` | `~/.agents/skills/kode-dot/` |
| Codex | `~/.agents/skills/kode-dot/` |
| Claude Code | `~/.claude/skills/kode-dot/` |

```bash
git clone https://github.com/NicMar-Dev/kode-dot-skill.git \
  ~/.config/opencode/skills/kode-dot
```

Reload skills. It triggers on Kode Dot, KodeOS, kode-sdk, `kode_init`,
`kode_screen`, `kscreen`, `kui`, `KODE_APP_MANIFEST`, `docs.kode.diy`, or a
Kode `.bin` app.

## Create a project with Python 3.8+ from the skill root

```bash
python3 scripts/new-app.py --help
python3 scripts/new-app.py ../contador --title "Contador" --description "Cuenta pulsaciones."
```

## What is inside

| Path | What it is |
|---|---|
| `SKILL.md` | the router: board, shapes, quickstart, hard rules, task table |
| `references/` | Focused references (API, C, UI, AO, `kode_sys`, Kody/Lottie packs, hardware, testing, console, module recipes, publishing, versions…) |
| `assets/` | eight complete ESP-IDF projects: four base templates and four module templates |
| `scripts/` | macOS setup/preflight, upstream and full-docs checks, CI build, packaging |
| `ci/` | prepared GitHub Actions workflow and activation notes (`ci/README.md`) |
| `VERSION`, `CHANGELOG.md`, `LAST_VERIFIED` | release metadata |
| `scripts/validate.sh` | local validation (metadata, links, JSON/YAML, scripts) |

### Templates

| Folder | Shows |
|---|---|
| `assets/app_minimal_c/` | plain C: value, button, LED, simple screen |
| `assets/app_canvas/` | full-glass bouncing ball, partial repaint |
| `assets/app_lvgl_ui/` | `kscreen` + LVGL + `kui`: pills, level, sheet |
| `assets/app_imu/` | IMU readout with `NAN` handling |
| `assets/app_camera/` | Camera OV5640: top-button JPEG to `/sdcard/photo.jpg` |
| `assets/app_mesh/` | Mesh: receive-only 868 MHz SF9 LoRa, packet stats |
| `assets/app_robotics/` | Robotics: watchdog-fed motor A 50 % for 2 s on button |
| `assets/app_fck/` | F\*CK: passive Wi-Fi channel + BLE survey, no transmit |

Each is an ESP-IDF project with `CMakeLists.txt`, `sdkconfig.defaults`,
`main/` and `appdata/`. Copy it, change `project(...)` and
`KODE_APP_MANIFEST(...)`, then `idf.py build`. The four module templates add
one task-layer module component at its published tag and require
`CONFIG_KODEOS_RADIO=y` (Mesh and F\*CK also set `CONFIG_UART_ISR_IN_IRAM=y`);
see `assets/README.md` and each template's README for wiring and safety.

## Version note

The skill targets **kode-sdk v0.1.6**. The docs site and the upstream
`kode-app-template` still show or pin **v0.1.5** in places. Catalog rule B1
accepts the newest release or the one before it, so both pass. The differences
that break code — J3 pins `1–14` vs `IO8–IO21`, HTTP signatures, NFC limits,
audio limits — are in [`references/versions.md`](references/versions.md).

## Validate

```bash
bash scripts/validate.sh                # metadata, links, JSON/YAML, scripts
bash scripts/check-upstream.sh          # releases, template pin, module tags, docs
bash scripts/check-docs.sh              # all docs URLs vs scripts/docs-manifest.tsv
bash scripts/ci-build.sh                # real ESP-IDF 6.1.1 build of every assets/app_* template
bash scripts/package.sh                 # ZIP + tar.gz + single Markdown
```

The four base templates were checked with
`gcc -fsyntax-only -Wall -Wextra -Werror` against the real v0.1.6 headers and
LVGL 9.6. The four module templates were checked against the published
kode-sdk v0.1.6 and module SDK headers (Camera v0.1.2, Mesh v0.1.1, Robotics
v0.1.1, F\*CK v0.2.3). A full `idf.py build` needs ESP-IDF 6.1.1 and has not
been run in this environment because ESP-IDF is not installed;
`scripts/ci-build.sh` runs that build for all templates, and
`ci/github-actions-build.yml` is ready to enable after
`gh auth refresh -h github.com -s workflow` (see `ci/README.md`).
`scripts/check-docs.sh --update` refreshes the docs baseline. Then run `python3 scripts/docs-index.py`.

## Licence

GPL-3.0-or-later. The app templates carry the same SPDX header as Kode's own
template. Kode, Kode Dot, kodeOS and Kody are trademarks of Kode; see
[NOTICE.md](NOTICE.md).

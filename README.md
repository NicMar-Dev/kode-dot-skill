# kode-dot — agent skill

An agent skill for building apps on the **Kode Dot**, the pocket ESP32-P4
handheld running **KodeOS**. It covers C apps with the kode SDK, the simple
screen (`kode_screen`), LVGL 9.6 with `kscreen`/`kui`, the sensors, audio,
NFC/RFID/IR, Wi-Fi/BLE/HTTP/MQTT, the J3 expansion header, testing and
publishing.

[Leer en español](README.es.md)

> **Created with AI.** This skill was assembled and checked by an AI agent
> (OpenCode, DeepSeek V4.1 Flash) from the official Kode documentation and
> repositories. It is **not an official Kode product**. Verify a pin, a limit
> or a call against the SDK tag before relying on it. See [NOTICE.md](NOTICE.md).

**Last verified: 2026-12-15 · kode-sdk v0.1.6 · KodeOS v0.1.6.**

## Install

Copy the repository root into the skills directory your agent reads.

| Agent / scope | Destination |
|---|---|
| OpenCode, global | `~/.config/opencode/skills/kode-dot/` |
| OpenCode, per project | `<project>/.opencode/skills/kode-dot/` |
| Agents that use `~/.agents` | `~/.agents/skills/kode-dot/` |
| Claude Code | `~/.claude/skills/kode-dot/` |

```bash
git clone https://github.com/NicMar-Dev/kode-dot-skill.git \
  ~/.config/opencode/skills/kode-dot
```

Reload skills. It triggers on Kode Dot, KodeOS, kode-sdk, `kode_init`,
`kode_screen`, `kscreen`, `kui`, `KODE_APP_MANIFEST`, `docs.kode.diy`, or a
Kode `.bin` app.

## What is inside

| Path | What it is |
|---|---|
| `SKILL.md` | the router: board, shapes, quickstart, hard rules, task table |
| `references/` | 19 focused references (API, C, UI, AO, `kode_sys`, hardware, testing, console, module recipes, publishing, versions…) |
| `assets/` | four complete, buildable ESP-IDF projects |
| `scripts/` | macOS setup/preflight, upstream check, packaging |
| `VERSION`, `CHANGELOG.md`, `LAST_VERIFIED` | release metadata |
| `scripts/validate.sh` | local validation (metadata, links, JSON/YAML, scripts) |

### Templates

| Folder | Shows |
|---|---|
| `assets/app_minimal_c/` | plain C: value, button, LED, simple screen |
| `assets/app_canvas/` | full-glass bouncing ball, partial repaint |
| `assets/app_lvgl_ui/` | `kscreen` + LVGL + `kui`: pills, level, sheet |
| `assets/app_imu/` | IMU readout with `NAN` handling |

Each is an ESP-IDF project with `CMakeLists.txt`, `sdkconfig.defaults`,
`main/` and `appdata/`. Copy it, change `project(...)` and
`KODE_APP_MANIFEST(...)`, then `idf.py build`.

## Version note

The skill targets **kode-sdk v0.1.6**. The docs site and the upstream
`kode-app-template` still show or pin **v0.1.5** in places. Catalog rule B1
accepts the newest release or the one before it, so both pass. The differences
that break code — J3 pins `1–14` vs `IO8–IO21`, HTTP signatures, NFC limits,
audio limits — are in [`references/versions.md`](references/versions.md).

## Validate

```bash
bash scripts/validate.sh                # metadata, links, JSON/YAML, scripts
bash scripts/check-upstream.sh          # latest releases, template pin, docs
bash scripts/package.sh                 # ZIP + tar.gz + single Markdown
```

The four templates were checked with `gcc -fsyntax-only -Wall -Wextra -Werror`
against the real v0.1.6 headers and LVGL 9.6. A full `idf.py build` needs
ESP-IDF 6.1 and is done on the Mac; see `references/project-setup.md`.

## Licence

GPL-3.0-or-later. The app templates carry the same SPDX header as Kode's own
template. Kode, Kode Dot, kodeOS and Kody are trademarks of Kode; see
[NOTICE.md](NOTICE.md).

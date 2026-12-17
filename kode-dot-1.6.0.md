# Kode Dot — skill 1.6.0 (single Markdown)

Last verified: 2026-12-17

The complete projects, scripts and CI template are in the ZIP, under `kode-dot/assets/`, `kode-dot/scripts/` and `kode-dot/ci/`.

## Index

- SKILL.md
- references/index.md
- references/active-objects.md
- references/arduino.md
- references/c-for-kode.md
- references/codex.md
- references/console.md
- references/emulator-and-modules.md
- references/hardware.md
- references/kode-sys.md
- references/kody-and-assets.md
- references/lvgl-cookbook.md
- references/maintenance.md
- references/module-recipes.md
- references/official.md
- references/power-and-security.md
- references/project-setup.md
- references/publishing.md
- references/recipes.md
- references/standard-api.md
- references/testing-and-tools.md
- references/troubleshooting.md
- references/ui-and-display.md
- references/versions.md
- assets/README.md
- ci/README.md


---

# Archivo: SKILL.md

---
name: kode-dot
description: Create, adapt, build and debug Kode Dot apps for KodeOS on ESP32-P4. Use for kode-sdk projects, kode_screen or kscreen/kui interfaces, hardware modules, Kody packs, emulator tests, flashing and KODE_APP_MANIFEST publishing. Applies to Spanish requests such as crear una app para Kode Dot or depurar KodeOS.
metadata:
  short-description: Build and publish Kode Dot (KodeOS) apps
---

# Kode Dot apps

The Kode Dot is a pocket ESP32-P4 handheld running **KodeOS**. An app is a
**whole firmware**, not a plugin: an ESP-IDF project in C that includes the
kode SDK, calls `kode_init()` and runs on the board. KodeOS installs the built
`.bin` into its apps region and starts it; any reset returns to KodeOS.

**Last verified: 2026-12-17, kode-sdk v0.1.6.** The docs site and the upstream
template still show v0.1.5 in places. Check the project's pin before writing a
pin number or a limit:

```bash
grep -n 'version:' main/idf_component.yml
```

The differences that break code are in `references/versions.md`.

## Working in Codex

Use `$kode-dot` for Kode Dot tasks in English or Spanish. Respond in the
user’s language. For installation and discovery see [Codex](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/codex.md).
Resolve `SKILL_DIR` from the loaded SKILL.md, including when installed via a
symlink. It is not a predefined variable. Keep the app workspace separate
from the skill files. Run project commands from the app root. For a new app,
generate into a fresh directory in the user's workspace.

Check `idf.py --version` before building. If the toolchain is unavailable,
continue with source checks and identify what remains unverified. Distinguish
a successful build from a device test. Only flash when requested and the
target device and app partition are known.

## The board in one table

| Part | Value |
|---|---|
| Main chip | ESP32-P4, 2× RISC-V @ 400 MHz, 32 MB PSRAM, 32 MB flash |
| Radio | ESP32-C5: Wi-Fi 2.4/5 GHz + BLE (LE only), over SDIO |
| Screen | 2.06" AMOLED, **410 × 502**, capacitive touch, RGB565 |
| Buttons | D-pad + Action (`top`) + Back (`bottom`) |
| Motion | QMI8658A accel/gyro + QMC5883P compass |
| Sound | ES8311 codec, mic + speaker, 48 kHz / 16-bit / mono |
| Short range | NFC 13.56 MHz, RFID 125 kHz, IR 38 kHz |
| Light / feel | RGB LED (KTD2026), LRA haptic (AW86233) |
| Power | 1000 mAh, USB-C, BQ25896 charger + CW2217 gauge |
| Storage | microSD (FAT32) + 2 MB internal FAT (`flash/`) |
| Expansion | J3: 14 GPIOs **IO8–IO21**, 3.3 V, 5 V, I2C/SPI/UART |
| Toolchain | ESP-IDF **v6.1** (v6.1.1), target `esp32p4` |
| SDK | kode-sdk **v0.1.6**; catalog B1 accepts v0.1.6 or v0.1.5 |

## Pick the shape

| Shape | Use when | Draws with |
|---|---|---|
| Plain task loop | utilities, sensors, LED, files, simple UI | `kode_screen` + canvas |
| Active Object (AO) | event-driven work, workers, several things at once | `kscreen` + LVGL + `kui` |
| Arduino sketch | quick sketch or an Arduino-only library | `arduino.md` |

Start with the plain loop unless the app needs a real UI or concurrency.
`kode_screen` is limited: 32 widgets, 4 canvases, text, value, button, PNG.

## Start from the user's project

- **Existing app** — inspect root and main CMake files, SDK pins, sdkconfig.defaults
  and app_main before editing. Preserve project identity, SDK tag and renderer
  unless a migration is requested. For build failures, start with the first
  actionable error and consult `references/troubleshooting.md`.
- **New ESP-IDF app** — choose the closest template below. Run the bundled
  generator from the intended parent directory with SKILL_DIR set to the
  directory containing this SKILL.md. It requires Python 3.8+ and a new path.
- **Questions, Arduino or Kody packs** — go directly to the relevant reference.

```bash
python3 "$SKILL_DIR/scripts/new-app.py" contador --template minimal_c --title "Contador" --category tools --description "Cuenta pulsaciones."
cd contador
idf.py build
```

Activate ESP-IDF first if needed (see `references/project-setup.md`). Template
keys omit the app_ prefix. The destination basename becomes the project ID
([a-z0-9_], 1–31 characters). The generator sets the launcher title (conservative
31-byte UTF-8 limit), preserving the template category unless overridden.
Adapt the actual UI strings, logic, README and appdata to the requested behavior.
For multiple categories edit the manifest directly (up to four, primary first).
Raise PROJECT_VER for published updates.

## Rules

1. **Never `idf.py erase-flash`.** Start from Kode's template; a plain
   ESP-IDF project overwrites KodeOS.
2. `kode_init()` is the first call in `app_main()`.
3. `kode.h` calls block; `kode_sys.h` calls do not.
4. An AO never blocks. A blocking call in a state handler stalls its queue and
   QP asserts. Use `kode_sys_*` or a worker. A worker's stack is in PSRAM: no
   flash, partition, NVS or `kode_setting_*` calls in it.
5. The screen needs `kode_screen` (simple) or `kscreen` (LVGL) in the
   dependency and `REQUIRES`, or the link fails.
6. Do not drive a device an SDK Active Object owns; ask its owner. J3 is the
   app's, through `kode_pin_*` / `kode_i2c_*` / `kode_spi_*` / `kode_uart_*`.
7. A failed IMU/compass read returns `NAN`; test with `isnan()`.
8. Wi-Fi, BLE, IR, the speaker amp and J3's 3.3 V need
   `CONFIG_KODEOS_RADIO=y`.
9. `KODE_DENIED` usually means busy, bad argument or owner not built.
10. Never store secrets with `kode_setting_*` / NVS.
11. Hold BOT must always return to KodeOS; do not set
    `CONFIG_KODEOS_HOME_HOLD=n`.
12. In v0.1.6 J3 pins are **IO8–IO21**; v0.1.5 and the docs use 1–14.
13. C style: sized types, constants on the left, no ternary, `snprintf` with
    bounds, no large local arrays.
14. LVGL only on the owning AO thread, built after `kscreen_open()` returns
    `KODE_OK`; one renderer at `KODE_PRIO_USER_GUI`.

## If you want to…

| Task | Read |
|---|---|
| Install ESP-IDF, build, flash | `references/project-setup.md` |
| Write correct C or look up a call | `references/c-for-kode.md`, `references/standard-api.md` |
| Draw a value, button or canvas | `references/ui-and-display.md`, `assets/app_canvas/` |
| Build a list, sheet or animation | `references/lvgl-cookbook.md`, `assets/app_lvgl_ui/` |
| Animate Kody or build/install a Kody pack | `references/kody-and-assets.md` |
| Build an AO, worker or event flow | `references/active-objects.md`, `references/kode-sys.md` |
| Wire a sensor, LED, file or power call | `references/standard-api.md`, `references/hardware.md` |
| Add BLE (incl. HID), HTTP, MQTT, NFC, RFID, IR, audio or IMU | `references/recipes.md`, `references/standard-api.md` |
| Save power/rest or handle secrets | `references/recipes.md`, `references/power-and-security.md` |
| Use the console, test or debug | `references/console.md`, `references/testing-and-tools.md`, `references/troubleshooting.md` |
| Use Camera, Mesh, Robotics or F\*CK | `references/module-recipes.md`, `references/emulator-and-modules.md`, `assets/README.md` |
| Use the emulator, check module SDK versions or publish | `references/emulator-and-modules.md`, `references/publishing.md` |
| Write an Arduino sketch | `references/arduino.md` |

Use `references/index.md` for local guides, `references/official.md` for official component links and `references/maintenance.md` for updates.

## Verify the requested change

- For firmware changes build the affected project with `idf.py build`. Check
  RAM diagnostics and identify the resulting build/<project>.bin. Reserve
  `scripts/ci-build.sh` for validating all templates.
- For UI changes use `kode-emu review` or exercise the changed screens on a
  board. For memory-sensitive changes run `test component=mem` after peak use.
- Flash only when requested, after a successful build and identifying the
  intended device. Use `idf.py -p <port> flash monitor`. Verify boot and
  Back + Left (2 s). Check the data cable if the board is missing.
- For publication check 410 × 502 screenshots and a square opaque icon.
  Preparing the package does not authorize submission.
- Report checks actually run, expected visible behavior and any unverified
  hardware paths. For documentation-only edits run the skill validator.

## Templates

| Folder | What it is |
|---|---|
| `assets/app_minimal_c/` | plain C: value, button, LED, simple screen |
| `assets/app_canvas/` | full-glass bouncing ball, partial repaint |
| `assets/app_lvgl_ui/` | `kscreen` + LVGL + `kui`: pills, level, sheet |
| `assets/app_imu/` | IMU readout with `kode_screen` |
| `assets/app_camera/` | Camera OV5640: top-button JPEG to `/sdcard/photo.jpg` |
| `assets/app_mesh/` | Mesh: receive-only 868 MHz SF9 LoRa, packet stats |
| `assets/app_robotics/` | Robotics: watchdog-fed motor A 50 % for 2 s on button |
| `assets/app_fck/` | F\*CK: passive Wi-Fi channel + BLE survey, no transmit |

Each is a complete ESP-IDF project. Copy it, change `project(...)` and
`KODE_APP_MANIFEST(...)`, then `idf.py build`. The module templates pin their
module component in `main/idf_component.yml`; see each template and
`assets/README.md`.

## Scripts

| File | Use |
|---|---|
| `scripts/new-app.py` | creates a project from a bundled template |
| `scripts/macos-setup.sh` | installs ESP-IDF 6.1.1 + Rust + kode-emu and builds the template |
| `scripts/macos-preflight.sh` | read-only check on the Mac |
| `scripts/check-upstream.sh` | checks published releases and the template pin against LAST_VERIFIED and verifies the docs baseline |
| `scripts/check-docs.sh` | compares all docs URLs with `scripts/docs-manifest.tsv` (`--update` refreshes) |
| `scripts/ci-build.sh` | builds every `assets/app_*` template with ESP-IDF 6.1.1 for `esp32p4` |
| `scripts/validate.sh` | checks links, JSON/YAML, fences and script syntax |
| `scripts/package.sh` | rebuilds the ZIP, tar.gz, single Markdown and checksums |
| `ci/github-actions-build.yml` | ready-to-enable GitHub Actions workflow; see `ci/README.md` |

## Provenance and working with the person

This skill is **AI-assisted**: it was assembled and checked against the
official docs and repositories, but it is not an official Kode product. Verify
a pin, a limit or a call against the SDK tag before relying on it.

- If you cannot open the docs, ask for the `.md` page; never invent a call,
  pin or address.
- The cloud is not public: you cannot install an app remotely or send commands
  to their board; only the marketplace or mobile app can install over Wi-Fi.


---

# Archivo: references/index.md

# Reference index

[Official documentation · ES / EN](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/official.md) · [Maintenance](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/maintenance.md)

Read `SKILL.md` first. It routes a request to one or two of these files; do
not read them all for one task.

## By intent

| The person wants to… | Read, in this order |
|---|---|
| Install, invoke or update the skill in Codex | [Codex · ES / EN](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/codex.md) |
| Install the toolchain, create a project, build, flash | [project-setup.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/project-setup.md) |
| Understand which SDK version a project uses | [versions.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/versions.md) |
| Write a first C app | [c-for-kode.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/c-for-kode.md), [standard-api.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/standard-api.md), [assets/app_minimal_c/](https://github.com/NicMar-Dev/kode-dot-skill/tree/v1.6.0/assets/app_minimal_c) |
| Draw a value, a button or a whole canvas | [ui-and-display.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/ui-and-display.md), [assets/app_canvas/](https://github.com/NicMar-Dev/kode-dot-skill/tree/v1.6.0/assets/app_canvas) |
| Build a list, a sheet, a settings screen or an animation | [lvgl-cookbook.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/lvgl-cookbook.md), [assets/app_lvgl_ui/](https://github.com/NicMar-Dev/kode-dot-skill/tree/v1.6.0/assets/app_lvgl_ui) |
| Animate Kody or build/install a Kody pack | [kody-and-assets.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/kody-and-assets.md), [lvgl-cookbook.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/lvgl-cookbook.md) |
| React to events, run work off the AO step | [active-objects.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/active-objects.md) |
| Look up a `kode_sys` request, answer signal or answer struct | [kode-sys.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/kode-sys.md), [active-objects.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/active-objects.md) |
| Read the IMU, compass, buttons, LED, files or power | [standard-api.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/standard-api.md), [hardware.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/hardware.md) |
| Use Wi-Fi, BLE (incl. HID), HTTP or MQTT | [standard-api.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/standard-api.md), [recipes.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/recipes.md), [power-and-security.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/power-and-security.md) |
| Use NFC, RFID or infrared | [standard-api.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/standard-api.md), [recipes.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/recipes.md) |
| Play/stream or record audio | [standard-api.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/standard-api.md), [recipes.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/recipes.md) |
| Rest parts of the board or sleep/power off | [recipes.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/recipes.md), [power-and-security.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/power-and-security.md) |
| Use a Camera, Mesh, Robotics or F\*CK module | [module-recipes.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/module-recipes.md), [emulator-and-modules.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/emulator-and-modules.md), [assets/README.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/assets/README.md) |
| Run without a board | [emulator-and-modules.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/emulator-and-modules.md) |
| Debug a build, a boot loop, a black screen or a refused call | [troubleshooting.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/troubleshooting.md), [testing-and-tools.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/testing-and-tools.md) |
| Use the kodeOS console or `kcli.py` | [console.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/console.md) |
| Test an app or take screenshots | [testing-and-tools.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/testing-and-tools.md) |
| Publish on apps.kode.diy | [publishing.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/publishing.md) |
| Write an Arduino sketch | [arduino.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/arduino.md) |
| Know what changed in a release | [versions.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/versions.md), [CHANGELOG.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/CHANGELOG.md) |

## By layer

| File | It answers |
|---|---|
| [project-setup.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/project-setup.md) | ESP-IDF 6.1, template, dependency pins, build, flash, logs |
| [versions.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/versions.md) | v0.1.5 vs v0.1.6, component graph, module SDKs, how to refresh |
| [standard-api.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/standard-api.md) | Every `kode.h` call, limits, failure shapes, v0.1.6 changes |
| [c-for-kode.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/c-for-kode.md) | C dialect, memory, strings, errors, FreeRTOS, style, debugging |
| [ui-and-display.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/ui-and-display.md) | `kode_screen`, canvases, `kscreen`, `kui`, tokens, fonts, glass |
| [lvgl-cookbook.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/lvgl-cookbook.md) | LVGL 9.6 layout, widgets, sheets, events, performance, recipes |
| [kody-and-assets.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/kody-and-assets.md) | Kody/Lottie player, `kui_pack`, `kode.json`, pack install and limits |
| [active-objects.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/active-objects.md) | QP/C, workers, queues, signals, console registration |
| [kode-sys.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/kode-sys.md) | Complete `kode_sys` map: 47 requests, 43 commands, 48 immediates, answer signals and structs |
| [hardware.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/hardware.md) | Pins, buses, I2C addresses, power, modules, electrical limits |
| [emulator-and-modules.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/emulator-and-modules.md) | `kode-emu`, module SDK versions/install and catalog B1 |
| [module-recipes.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/module-recipes.md) | Task and AO recipes for Camera, Mesh, Robotics and F\*CK |
| [recipes.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/recipes.md) | BLE HID, HTTP, MQTT, RFID, IR, audio stream, low-power rest, IMU |
| [power-and-security.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/power-and-security.md) | Battery budget, TLS, BLE pairing, secrets, NVS |
| [console.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/console.md) | kodeOS console verbs, `kcli.py`, BLE console |
| [testing-and-tools.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/testing-and-tools.md) | `kode-emu review`, `test component=…`, host tests, screenshots |
| [publishing.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/publishing.md) | `appdata/`, screenshots, catalog rules, marketplace |
| [troubleshooting.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/troubleshooting.md) | Symptoms and exact error strings |
| [arduino.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/arduino.md) | Arduino board entry, pins, what works, upload |

## Templates

| Folder | Shows |
|---|---|
| [assets/app_minimal_c/](https://github.com/NicMar-Dev/kode-dot-skill/tree/v1.6.0/assets/app_minimal_c) | plain C, widgets, buttons, LED |
| [assets/app_canvas/](https://github.com/NicMar-Dev/kode-dot-skill/tree/v1.6.0/assets/app_canvas) | full-glass canvas, partial repaint |
| [assets/app_lvgl_ui/](https://github.com/NicMar-Dev/kode-dot-skill/tree/v1.6.0/assets/app_lvgl_ui) | `kscreen` + LVGL + `kui`: pills, level, sheet |
| [assets/app_imu/](https://github.com/NicMar-Dev/kode-dot-skill/tree/v1.6.0/assets/app_imu) | IMU readout with `kode_screen` |
| [assets/app_camera/](https://github.com/NicMar-Dev/kode-dot-skill/tree/v1.6.0/assets/app_camera) | Camera: button-triggered JPEG |
| [assets/app_mesh/](https://github.com/NicMar-Dev/kode-dot-skill/tree/v1.6.0/assets/app_mesh) | Mesh: receive-only LoRa |
| [assets/app_robotics/](https://github.com/NicMar-Dev/kode-dot-skill/tree/v1.6.0/assets/app_robotics) | Robotics: watchdog-fed motor demo |
| [assets/app_fck/](https://github.com/NicMar-Dev/kode-dot-skill/tree/v1.6.0/assets/app_fck) | F\*CK: passive Wi-Fi/BLE survey |

## Golden path

1. [project-setup.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/project-setup.md) → build the template.
2. [assets/app_minimal_c/](https://github.com/NicMar-Dev/kode-dot-skill/tree/v1.6.0/assets/app_minimal_c) → change one thing.
3. [c-for-kode.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/c-for-kode.md) → keep the C correct.
4. [troubleshooting.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/troubleshooting.md) → when it fails.
5. [publishing.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/publishing.md) → when it works.

## Version reminder

The skill targets **kode-sdk v0.1.6**. The docs site and the upstream template
still show v0.1.5 in places; [versions.md](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/versions.md) lists the differences.


---

# Archivo: references/active-objects.md

# Active Objects, events and workers

Source: <https://docs.kode.diy/sdk/overview>, [sdk/kqp](https://docs.kode.diy/sdk/kqp), [sdk/kode](https://docs.kode.diy/sdk/kode),
[internals/apps-and-examples](https://docs.kode.diy/internals/apps-and-examples), [sdk/events](https://docs.kode.diy/sdk/events), [sdk/design-rules](https://docs.kode.diy/sdk/design-rules).

For the C types, memory rules, error shapes and style, read
`references/c-for-kode.md`. For every `kode_sys` request → answer signal →
answer struct, read `references/kode-sys.md`. For a complete AO with a UI,
read `assets/app_lvgl_ui/`.

## Why an Active Object

The kode SDK is built on **QP/C**: every device has exactly one owner, an
Active Object (AO). An AO is a task with:

- its own **queue** of events;
- its own **state machine**;
- its own **stack**.

It handles one event at a time, start to finish, so its data needs no locks.
The app's UI, long-running behaviours and event reactions belong in an AO. The
template already gives you one (`main/app_ao.c`) with a worker.

If the app is a straight-line loop — read a sensor, draw, repeat — skip the AO
and use `app_main()`.

## Rules that break code

| Rule | Consequence |
|---|---|
| An AO never blocks | Its queue fills, QP asserts, board resets. The supervisor logs steps >1 s (`watch: <ao> step <ms> ms`) |
| A worker runs one job and decides nothing | The AO keeps all state, sequencing and retries |
| A job must not touch flash/NVS | Its stack is in PSRAM; a flash cache-off period makes it crash. No `kode_setting_*`, no `kode_sys_nvs_get()`, no `esp_partition_*` |
| A job's argument outlives the submit | Store it in the AO struct or a static, never on the state handler's stack |
| The app's signals start at `MAX_SIG` | They are **posted**, never published; publishing above `MAX_PUB_SIG` asserts |
| Subscribe first, then ask | Owners announce state during `kode_init()`; latecomers miss it |
| One `QACTIVE_START` per priority | A second AO at `KODE_PRIO_USER_GUI` asserts |
| Name every AO before starting | Otherwise asserts say "AO" |

## Lifecycle

```c
/* 1. Static storage: queue, stack, instance. */
static QEvtPtr     s_queue[KQP_AO_QUEUE_LEN];                         /* 16 events */
static StackType_t s_stack[KQP_AO_STACK_BYTES / sizeof(StackType_t)]; /* 8 KiB */
static AppAo       s_ao;

/* 2. Constructor. */
QActive_ctor(&s_ao.super, Q_STATE_CAST(&AppAo_initial));

/* 3. Start: task name, priority, queue, stack. */
QActive_setAttr(&s_ao.super, TASK_NAME_ATTR, "app_ao");
QACTIVE_START(&s_ao.super, KODE_PRIO_USER_LOW, s_queue, Q_DIM(s_queue),
              s_stack, sizeof(s_stack), (void *)0);
```

`app_main()` order:

```c
void app_main(void)
{
    kode_init();          /* FIRST, always: queues and owners must exist */
    AppAo_ctor();
    AppAo_start();
}
```

An AO's initial transition runs once. Subscribe to SDK signals there, start the
worker there, and ask owners for their state there.

## Priorities

| Constant | Value | For |
|---|---|---|
| `KODE_PRIO_USER_LOW` | 1 | an app's own AO at the bottom (or `KODE_PRIO_TEST_DOT`=1 when E5 test is on) |
| `KODE_PRIO_USER_GUI` | 3 | the renderer (`kscreen`) — only one |
| `KODE_PRIO_USER_HIGH` | 16 | only with `CONFIG_KODE_SCHEDULER` off |

SDK owners occupy 2, 4–15, 17–24; an app AO must not take those. Start a
non-UI AO at `KODE_PRIO_USER_LOW`, a renderer at `KODE_PRIO_USER_GUI`.

## The two extended-layer call kinds

Include `kode_sys.h` (brings `kqp.h`). Never `kode.h` in an AO file — the SDK's
own layer check forbids it, because a blocking call in an AO is a bug.

### Commands — fire and forget

```c
kode_status_t kode_sys_led_set_rgb(uint8_t r, uint8_t g, uint8_t b);
kode_status_t kode_sys_audio_tone(uint16_t hz, uint16_t ms, uint8_t amp_pct);
kode_status_t kode_sys_power_off(void);
/* ... */
```

- Builds an event, posts it to the owner, returns `kode_status_t`.
- `KODE_OK` means **accepted**, not done.
- Safe from any AO or task.
- Refused with `KODE_NO_RESOURCES` when the owner's queue is near full (the
  SDK keeps a margin), `KODE_DENIED` for a bad argument or an owner not built.

### Requests — answer by event

```c
kode_status_t kode_sys_imu_read(QActive *me);            /* IMU_SAMPLE_RSP_SIG */
kode_status_t kode_sys_file_list(QActive *me, const char *path, uint16_t skip);
kode_status_t kode_sys_http_get(QActive *me, const char *url, void *buf, uint32_t cap);
```

- Takes `me` (the asking AO), posts to the owner and returns at once.
- The answer arrives as an event on the named signal, carrying `rc` and data.
- One open door per kind of request per AO: a second before the answer is
  `KODE_DENIED`. The door frees just before the answer is posted, so the AO may
  ask again from the answer's handler.
- A buffer too large to copy is **lent**: keep it valid and untouched from the
  call until the answer arrives.

Answer signals are also published for the console and kodeOS's screens, so an
AO must **not subscribe** to an answer signal it did not ask for; it would
receive other askers' answers. The complete request/signal/answer-struct map
is in `references/kode-sys.md`.

## New in v0.1.6

| Call | Kind | What it does |
|---|---|---|
| `kode_sys_led_set_max_current(ma)` | command | 1–24 mA per colour at level 255 |
| `kode_sys_audio_mic_open(me)` | request | opens the microphone reader; `AUDIO_MIC_OPEN_RSP_SIG` |
| `kode_sys_audio_mic_read(me, buf, n, got)` | immediate | takes frames the reader holds; never waits |
| `kode_sys_audio_mic_close(me)` | request | closes it; `AUDIO_MIC_CLOSE_RSP_SIG` |
| `kode_sys_nfc_ndef_read_message(me, buf, cap, ms)` | request | whole NDEF message; `NFC_NDEF_RSP_SIG` |
| `kode_sys_nfc_record(msg, len, &pos, &rec)` | immediate | next record, one call at a time |
| `kode_sys_wifi_left()` | immediate | a leave is made and nobody asked for a network since |
| `kode_sys_wifi_none_remembered()` | immediate | the C5 knows no saved network |

- `KODE_SYS_AUDIO_MIC_FRAMES` (240000) is about 5 s at 48 kHz; a reader that
  falls that far behind ends, and the next read is `KODE_NO_RESOURCES`.
- `KODE_SYS_NFC_TEXT_MAX` is 256 and `KODE_SYS_NFC_MESSAGE_MAX` is 491.
- `KODE_SYS_EXP_IO_FIRST/LAST` are **8 and 21** (IO numbers). `kode_sys_exp_*`
  and `kode_pin_*` changed from 1–14 in v0.1.5 to IO8–IO21 in v0.1.6.

## Subscriptions and events

```c
static QState AppAo_initial(AppAo * const me, void const * const par)
{
    (void)par;
    QActive_subscribe(&me->super, BUTTON_EVT_SIG);
    QActive_subscribe(&me->super, POWER_EVT_SIG);
    return Q_TRAN(&AppAo_running);
}
```

- `QActive_subscribe(me, sig)` receives every **published** event.
- `QACTIVE_POST(me, evt, margin)` posts to one AO.
- `QACTIVE_PUBLISH(evt, margin)` publishes to all subscribers.
- Every subscription and open request occupies queue space permanently or
  temporarily. Size the queue for the burst: `KQP_AO_QUEUE_LEN` (16) suits an
  AO above AO_Storage; an AO below it that lists files needs 32+.

Signals are listed in [sdk/events](https://docs.kode.diy/sdk/events); the important ones:

| Signal | Meaning |
|---|---|
| `BUTTON_EVT_SIG` | a button changed (`ButtonEvt.id`, `pressed`) |
| `TOUCH_EVT_SIG` | finger report (`TouchEvt`) |
| `DISPLAY_STATE_SIG` | panel announced (`DisplayStateEvt`) |
| `DISPLAY_REPAINT_SIG` | redraw everything |
| `DISPLAY_PARK_SIG` | stop drawing for sleep |
| `POWER_EVT_SIG`, `POWER_CTRL_SIG` | battery/power changes |
| `POWER_CRITICAL_SIG` | cell critical |
| `HOME_SIG` | user held Back 3 s; save then `kode_sys_home_now()` |
| `IMU_SAMPLE_RSP_SIG`, `MAG_SAMPLE_RSP_SIG` | answers to requests |
| `FILE_*_RSP_SIG`, `STORAGE_ENTRY_SIG` | storage answers/listing |
| `NET_HTTP_RSP_SIG`, `MQTT_MSG_SIG` | network |
| `WIFI_SCAN_ENTRY_SIG` / `WIFI_SCAN_RSP_SIG` | scan stream |
| `AUDIO_DONE_SIG`, `AUDIO_REC_RSP_SIG` | audio |
| `IR_*_RSP_SIG` | infrared |
| `NFC_*_RSP_SIG`, `RFID_*_RSP_SIG` | tags |

## Workers

Use a worker for anything that waits: HTTP, file I/O, IMU sampling at a slow
rate, NFC reads. The worker is a task whose stack lives in **PSRAM**.

```c
/* In the AO struct */
typedef struct {
    QActive       super;
    kode_worker_t worker;
    uint16_t      job_seq;
    int16_t       sample[512];
} AppAo;

/* Initial transition */
rc = kode_worker_start(&me->worker, &me->super, "app_worker",
                       8192U, (uint8_t)KODE_PRIO_USER_LOW, 1U);

/* Submit */
static kode_status_t read_imu(void *arg, uint32_t *value)
{
    AppAo *me = (AppAo *)arg;
    kode_imu_t s = kode_imu_read();          /* allowed: blocking on worker */
    if (isnan(s.accel_x)) { return KODE_ERROR; }
    *value = (uint32_t)(s.accel_x * 1000.0f);
    return KODE_OK;
}

(void)kode_worker_submit(&me->worker, read_imu, me, (enum_t)JOB_DONE_SIG, &me->job_seq);
```

The done event is `KqpWorkerDoneEvt` / `kode_worker_done_t`:

```c
case JOB_DONE_SIG: {
    kode_worker_done_t const *d = Q_EVT_CAST(kode_worker_done_t);
    if (me->job_seq == d->seq) {
        /* d->status, d->value */
    }
    return Q_HANDLED();
}
```

- Signature: `kode_status_t fn(void *arg, uint32_t *value)`.
- Stack ≥8192 bytes; raise it for deep calls.
- `depth` = jobs that may wait besides the running one.
- Only the owning AO submits. A late done event is told by `seq`.
- Jobs cannot touch flash/NVS (see rules).

## Events from the standard layer

If the app's only concurrency need is "tell me when a button/touch/tag
happened", you can skip the AO and use `kode_event_add_listener()` in a task.
That starts the standard layer's AO at priority 3, so an app AO cannot also
take `KODE_PRIO_USER_GUI`. Do not combine event listeners with `kscreen` —
pick one model.

## Console registration (optional)

Give the board's console verbs for your app:

```c
static const kode_variable_t vars[] = { /* name, getter */ };
kode_variables_add(vars, 1);

static const kode_function_t fns[] = { /* name, callback */ };
kode_functions_add(fns, 1);
```

Available as `variable name="..." [watch=<ms>]` and `function name="..."`.
Callbacks run in AO_Console's task: return promptly, never block. Limits: 32
variables in 4 tables, 64 functions, 32 config rows.

## Going home cleanly

With `CONFIG_KODEOS_HOME_HOLD` (default in apps), holding BOT 3 s publishes
`BUTTON_HOME_HOLD_SIG`, then `HOME_SIG`, then resets into KodeOS. An app with
state to save handles `HOME_SIG` and calls `kode_sys_home_defer()`, saves, then
`kode_sys_home_now()`. The deferral is capped at 3 s from `HOME_SIG`. The
600 ms hold (`BUTTON_HOLD_SIG`) remains the app's own.

## Complete pattern (state + worker + request)

```c
#include "kode_sys.h"
#include "kode_worker.h"

enum { TICK_SIG = MAX_SIG, JOB_DONE_SIG, IMU_RSP_SIG };

typedef struct {
    QActive        super;
    kode_worker_t  worker;
    QTimeEvt       tick;
    uint16_t       job_seq;
    uint32_t       accel_mg;
} AppAo;

static QEvtPtr     s_queue[KQP_AO_QUEUE_LEN];
static StackType_t s_stack[KQP_AO_STACK_BYTES / sizeof(StackType_t)];
static AppAo       s_ao;
static QTimeEvt    s_tick;

static kode_status_t job_read(void *arg, uint32_t *value)
{
    AppAo *me = (AppAo *)arg;
    kode_imu_t s = kode_imu_read();
    if (isnan(s.accel_x)) { return KODE_ERROR; }
    *value = (uint32_t)(s.accel_x * 1000.0f);
    return KODE_OK;
}

static QState App_running(AppAo * const me, QEvt const * const e)
{
    switch (e->sig) {
    case Q_ENTRY_SIG:
        QTimeEvt_armX(&s_tick, 500U, 500U);
        return Q_HANDLED();
    case TICK_SIG:
        (void)kode_worker_submit(&me->worker, job_read, me,
                                 (enum_t)JOB_DONE_SIG, &me->job_seq);
        return Q_HANDLED();
    case JOB_DONE_SIG: {
        kode_worker_done_t const *d = Q_EVT_CAST(kode_worker_done_t);
        if (me->job_seq == d->seq) { me->accel_mg = d->value; }
        return Q_HANDLED();
    }
    default:
        return Q_SUPER(&QHsm_top);
    }
}

static QState App_initial(AppAo * const me, void const * const par)
{
    (void)par;
    (void)kode_worker_start(&me->worker, &me->super, "app_worker",
                            8192U, (uint8_t)KODE_PRIO_USER_LOW, 1U);
    return Q_TRAN(&App_running);
}

void app_main(void)
{
    kode_init();
    QActive_ctor(&s_ao.super, Q_STATE_CAST(&App_initial));
    QTimeEvt_ctorX(&s_tick, &s_ao.super, TICK_SIG, 0U);
    QActive_setAttr(&s_ao.super, TASK_NAME_ATTR, "app_ao");
    QACTIVE_START(&s_ao.super, KODE_PRIO_USER_LOW, s_queue, Q_DIM(s_queue),
                  s_stack, sizeof(s_stack), (void *)0);
}
```

## Debugging AOs

- `ps` in the console lists tasks, priorities and stacks.
- `watch: <ao> step <ms> ms (signal 0x<sig>)` means a state handler ran long.
- An assert naming a queue means the queue is too short for the burst or an AO
  blocked.
- An assert naming two owners means two AOs claimed the same device.
- `Q_onError` output and a backtrace name the AO task if
  `QActive_setAttr(..., TASK_NAME_ATTR, ...)` was set.


---

# Archivo: references/arduino.md

# Arduino sketches

Source: [internals/arduino](https://docs.kode.diy/internals/arduino), `kode-sdk/examples/arduino_hello`,
`kode-emu` and the `arduino-esp32` fork.

## What it is

A sketch built for the Kode Dot is a complete ESP-IDF image, the same kind of
image as any app; kodeOS needs no special code for it. The **Kode Dot** board
entry makes the IDE build for the ESP32-P4 and upload to the mailbox.

The entry is **not in Boards Manager**. Clone `arduino-esp32` into the
sketchbook:

```bash
mkdir -p ~/Documents/Arduino/hardware/espressif
cd ~/Documents/Arduino/hardware/espressif
git clone https://github.com/espressif/arduino-esp32.git esp32
cd esp32/tools && python3 get.py     # about 9 GB of tools
```

Restart the IDE, choose **Tools → Board → ESP32 Arduino (in sketchbook) →
Kode Dot**. The FQBN is `espressif:esp32:kodedot`.

## Upload and return

- Upload writes only the mailbox at `0x1A00000`; it cannot touch kodeOS.
- kodeOS adopts the sketch at the next boot and runs it.
- The sketch survives the Serial Monitor, a software restart, a panic and a
  deep-sleep wake (a sticky boot request).
- **Return to kodeOS**: hold BOT + LEFT together for about 1 s.
- A second Upload while a sketch runs works without buttons.

## What a sketch has

| Thing | State |
|---|---|
| `Serial` | USB-Serial/JTAG, same port as the console |
| `Wire`, `SDA`, `SCL` | the internal I2C bus (GPIO4/5, 400 kHz) |
| `BUTTON_TOP` | GPIO35; the other five buttons are behind the I2C expander |
| `A0`–`A5` | GPIO16–GPIO21, ADC |
| `EXP1`–`EXP14` | J3 positions in connector order: 8,9,10,11,12,13,14,21,19,20,17,18,15,16 |
| `SD_MMC` | the microSD slot; `SD_MMC.begin()` powers the card |
| `Preferences`, `EEPROM`, `FFat`, `LittleFS` | work through the flash guard; name the partition for FFat/LittleFS |
| Wi-Fi / BLE | **not available** with the core's prebuilt libraries (they expect an ESP32-C6 slave; the Dot has a C5) |
| `LED_BUILTIN` | not defined; the RGB LED is a KTD2026 on `Wire` at `0x30` |
| `IR_TX` / `IR_RX` | not defined; the IR lines are on the C5 |

## Minimal sketch

```cpp
#include <Wire.h>

void setup()
{
  Serial.begin(115200);
  Wire.begin(SDA, SCL, 400000);
  pinMode(BUTTON_TOP, INPUT_PULLUP);
}

void loop()
{
  Serial.printf("uptime=%lu top=%d\n",
                (unsigned long)millis(), digitalRead(BUTTON_TOP));
  delay(500);
}
```

## Gotchas

- **Tools → Burn Bootloader wipes the board**: kodeOS, apps, settings and
  storage. A sketch never needs it.
- A core older than the 6 MB mailbox writes at `0x1C00000` and never runs; use
  a core whose `boards.txt` says `kodedot.build.flash_offset=0x1A00000`.
- A sketch shares the `nvs` partition with kodeOS; `initArduino()` can erase an
  NVS it finds full or of an unknown version. kodeOS then starts with defaults.
- A crashing sketch restarts until Upload or BOT + LEFT.
- Do not flash the board with OpenOCD; the stub addresses 24 bits and lands
  16 MB lower.
- For an app with the real SDK, use C, not Arduino.

## When to choose it

Use Arduino for a quick sketch, a library that only exists for Arduino, or a
classroom demo. For a published app, use the C SDK: the catalog expects the
`KODE_APP_MANIFEST` and the SDK structure, and an Arduino sketch cannot declare
it.


---

# Archivo: references/c-for-kode.md

# C for the kode SDK

Source: `kode.h` / `kode_sys.h` v0.1.6, [sdk/design-rules](https://docs.kode.diy/sdk/design-rules),
[internals/memory-budget](https://docs.kode.diy/internals/memory-budget), `kode-apps/RULES.md` (section E).

This is not a C course. It is the C dialect the Kode Dot expects, the traps
that cost time on this board, and the style the catalog checks.

## The style the catalog enforces

| Rule | What it means |
|---|---|
| E1 | Everything in English, ASCII only in sources and build files |
| E2 | Line 1: `/* SPDX-License-Identifier: GPL-3.0-or-later */`, then a `/** @file ... @brief ... */` block |
| E3 | Header guard `NAME_H_`, closed with `#endif /* NAME_H_ */`, and an `extern "C"` block |
| E4 | Sections separated by `/* ---- Calls ---- */` |
| E5 | Every function has `@brief`, `@param` per argument, `@return` if it returns |
| E6 | Brace on its own line; `} else` split; `( cond )` spacing; parentheses in compound conditions |
| E7 | Constant on the left: `NULL == p`, `0U < n` |
| E8 | No ternary operator; use `if` / `else` |
| E9 | Sized types (`uint8_t`, `uint16_t`, `uint32_t`, `size_t`), never plain `int`/`unsigned`/`long` except where an ESP-IDF API or `printf` needs one |
| E10 | No magic numbers: a named `#define` with a comment |
| E11 | `snake_case`; module prefix on public names; `_t` on types; file statics start with `s_`; `TAG` is `"module.sub"` |
| E12 | A `.c` includes its own header first, then `<std...>`, ESP-IDF, project |
| E13 | An ignored `kode_status_t` is cast to `(void)`; unchanging pointers are `const` |
| E14 | Comments say why, not history |
| E15 | Four spaces, no tabs |
| E16 | Markdown: one line per paragraph and bullet |

The catalog's `tools/cstyle.py` fixes E6 and E7:

```bash
python3 tools/cstyle.py blocks FILE
python3 tools/cstyle.py yoda FILE
python3 tools/cstyle.py lint FILE
```

## Types and arithmetic

- Use `uint8_t`, `uint16_t`, `uint32_t`, `int32_t`, `size_t`, `bool`, `float`.
  `int` only for `printf`/ESP-IDF boundaries, and cast explicitly.
- `kode_color_t` is `uint32_t` `0xRRGGBB`; `kode_rgb()` builds one.
- `kode_status_t` is the result of anything that can fail (see below).
- QP signals are `enum_t`; your own start at `MAX_SIG`.
- Compare constants on the left. No ternary. Parenthesise compound conditions.
- Avoid implicit narrowing: `(uint8_t)value`, `(int32_t)count`.
- `float` is fine on the P4, but do not put it in a tight per-pixel loop if an
  integer fixed-point version is easy.

## Memory: internal RAM is the scarce one

The P4 has **640 KB of internal RAM** and **32 MB of PSRAM**. Internal RAM is
for stacks, DMA buffers, the radio and the kernel; PSRAM is for pixels,
pictures, LVGL objects and large buffers.

| Thing | Where it lives | Rule |
|---|---|---|
| Task/AO stacks | Internal | keep them named and sized; `ram_budget.txt` |
| Worker stacks | PSRAM | a worker job must not touch flash/NVS |
| LVGL heap | PSRAM | `kui_mem.c` hooks; never fall back to internal |
| Framebuffers | PSRAM | ~402 KB each; partial buffers 41 KB |
| Big arrays | PSRAM | `khal_alloc_psram()`, not `static` |
| Small state | Internal | a few hundred bytes is fine |

- A data symbol ≥2048 bytes in internal RAM needs a line in `ram_budget.txt`.
- Prefer `static` state in the AO struct for small values; use PSRAM for
  buffers that grow.
- No VLAs and no large local arrays: the stack is 8 KB unless you raise it.
- Cache lines are 64 bytes; PPA output sizes must be multiples of 64.
- After the heaviest path, `test component=mem` must keep a 64 KB internal
  heap floor.

## Strings and buffers

- Use `snprintf()` and check the return value. A truncated path or label is a
  bug, not a detail.
- Limits are named: `KODE_WIDGET_TEXT_MAX` (128), `KODE_FILE_PATH_MAX` (91),
  `KODE_FILE_WRITE_PATH_MAX` (87), `KODE_PRINT_MAX` (200), `KODE_TAG_ID_MAX`
  (32), `KODE_NFC_TAG_DATA_MAX` (255 in v0.1.6).
- `kode_error()` returns a pointer valid until the task's next `kode.h` call.
  You may pass it directly as an argument: `kode_print("no file: %s",
  kode_error())` reads it before the call. Copy it into your own buffer if you
  need it after another `kode_*` call.
- Never `strcpy`, `strcat` or `sprintf` into a fixed buffer.
- A path has no leading `/`, no `.` or `..`, and uses `sd/` or `flash/`.

## Errors: four shapes

| Return | Meaning | Check with |
|---|---|---|
| `bool` | worked / did not | `if (!call)` + `kode_error()` |
| `kode_status_t` | nine-value result | `KODE_OK == rc` |
| `float` (IMU/mag) | `NAN` on failure | `isnan(value)` |
| pointer/struct | `NULL` or `ok == false` | null/`ok` check |

- `KODE_DENIED` is often "busy, bad argument or owner not built": wait and
  retry, do not treat it as fatal.
- `KODE_NO_RESOURCES` means the owner's queue or a pool is full.
- `KODE_TIMEOUT` means the far end did not answer; the operation may have
  happened.
- Cast an intentionally ignored result to `(void)`, e.g.
  `(void)kode_led_off();`.
- Log the reason on failure; a silent `false` is the most expensive bug.

## FreeRTOS and concurrency

- `kode.h` calls block; call them from `app_main()` or a task, never from an
  ISR or an AO.
- An AO never blocks; use `kode_sys_*` or a worker.
- A worker job has a PSRAM stack: **no flash, partition, NVS or
  `kode_sys_nvs_get()`**, and no `kode_setting_*`.
- ISR code posts a static event with `kqp_post_from_isr()` and returns.
- `volatile` is for variables an ISR writes; it is not a lock.
- Protect multi-word shared state with a queue or a critical section, not with
  hope.
- Priorities: app AO at `KODE_PRIO_USER_LOW` (1), renderer at
  `KODE_PRIO_USER_GUI` (3); never take an SDK owner's level.

## Logging and printing

```c
#define TAG "app.ao"

KLOG_D(TAG, "value %lu", (unsigned long)value); /* debug   */
KLOG_I(TAG, "up");                              /* info    */
KLOG_N(TAG, "ready");                           /* notice  */
KLOG_W(TAG, "busy");                            /* warning */
KLOG_E(TAG, "failed: %s", kode_error());        /* error   */
kode_print("user-visible line");                /* console, ≤199 bytes */
```

- `KLOG_*` is compiled by level; a shipped app can drop info with
  `CONFIG_KLOG_MAXIMUM_LEVEL_WARN=y`.
- `kode_print()` is the app's own line, shown whatever the log filter says
  (unless the log is off). It is not a debugger.
- Never log secrets; NVS is readable by anyone with the board.

## Build and optimization

- The template builds at ESP-IDF's default `-Og` (debuggable, slow).
- For compute-heavy frames add to `sdkconfig.defaults`:

```text
CONFIG_COMPILER_OPTIMIZATION_PERF=y
```

- A new Kconfig option is not picked up by `idf.py build`; run
  `idf.py reconfigure` and check `grep CONFIG_X sdkconfig`.
- After changing `sdkconfig.defaults` or a dependency pin, delete `sdkconfig`
  (and `dependencies.lock` for pins) and build again.
- Do not copy board facts (flash, PSRAM, cache) into `sdkconfig.defaults`.
- A UART on J3 loses bytes during flash writes unless
  `CONFIG_UART_ISR_IN_IRAM=y`.
- LEDC timers must be clocked from the PLL on this P4 revision:
  `.clk_cfg = LEDC_USE_PLL_DIV_CLK`.

## Debugging on the board

| Tool | Use |
|---|---|
| `idf.py -p <port> monitor` | the console; leave with `Ctrl+]` |
| `ps` | tasks, priorities, stack high-water marks |
| `watch` | the AO supervisor's slow-step warning |
| `test component=mem` | internal heap floor after the heaviest path |
| `screenshot` | a BMP of the glass, if `KODEOS_SCREENSHOT=y` |
| `kode-emu review` | headless boot + scenario + verdict, no board |
| backtrace | names the AO task if `TASK_NAME_ATTR` was set |

A crash that prints `assert failed: xQueueGenericSend` usually means something
posted to an AO before `kode_init()` returned, or an AO blocked and its queue
filled.

## C checklist before calling it done

1. `kode_init()` is the first call in `app_main()`.
2. No `kode.h` call in an AO or ISR.
3. Every buffer has a named maximum and a `snprintf`/bounds check.
4. Every failure is logged or deliberately `(void)`.
5. No plain `int` in a public type; no ternary; constants on the left.
6. No VLA, no 4 KB local array, no secret in NVS.
7. Worker jobs touch no flash/NVS.
8. `KLOG_*` with a `TAG`; no `printf`.
9. `sdkconfig.defaults` has only app settings.
10. `idf.py build` clean; `test component=mem` on the board.


---

# Archivo: references/codex.md

# Kode Dot en Codex / Kode Dot in Codex

[Español](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/README.es.md) · [English](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/README.md) · [Codex skills](https://developers.openai.com/codex/skills/)

## Español

1. Elige la instalación personal o por proyecto del [README](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/README.es.md).
   En Codex Cloud, instala la skill en el entorno que ejecuta la tarea. Para
   compartirla mediante Git, extrae la carpeta `kode-dot` del ZIP o tar.gz en
   `.agents/skills/` del proyecto y añade sus archivos al repositorio.
   Un clon anidado conserva su propio historial y Git no incluye automáticamente su contenido.
2. Comprueba que `kode-dot/SKILL.md` cuelga directamente del directorio de
   skills y que incluye las carpetas hermanas agents, assets, references y scripts.
   El Markdown único no contiene las plantillas. Abre Codex en el proyecto,
   escribe `$` y elige Kode Dot. Si no aparece, reinicia Codex y revisa que
   la skill esté habilitada y que no haya otra copia en un directorio superior.
3. Prueba sin modificar archivos con «$kode-dot ¿Qué versión del SDK usa mi app?
   Revisa main/idf_component.yml y explica cómo compilar». Codex también puede
   elegir la skill por la descripción de la tarea. Para crear una app basta
   Python 3.8+. Para compilar consulta la [guía de ESP-IDF](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/project-setup.md).
   La primera compilación descarga dependencias. Para probar en la placa
   necesitas acceso al dispositivo desde el entorno de ejecución.
4. Si mantienes esta skill, abre el repositorio fuente y pide a Codex que lea
   SKILL.md. Puedes probar tus cambios locales mediante el enlace simbólico
   de abajo. Usa una carpeta de proyecto distinta del repositorio fuente.

## English

1. Choose the personal or project installation in the [README](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/README.md).
   In Codex Cloud, install the skill in the task environment. To share it
   through Git, extract the ZIP or tar.gz into the project's `.agents/skills/`
   and track the extracted kode-dot folder. A nested clone has its own Git
   history and the parent repository does not automatically track its contents.
2. Check for `kode-dot/SKILL.md` immediately under the skills directory with
   agents, assets, references and scripts alongside SKILL.md. The standalone
   Markdown lacks templates. Open Codex in the project, type `$` and select
   Kode Dot. If missing, restart Codex, check that the skill is enabled and
   look for duplicate installations in parent directories.
3. Try “$kode-dot Read main/idf_component.yml and explain which SDK this app
   uses and how to build it. Make no changes.” Codex can also select the skill
   from the task description. Generation requires Python 3.8+. Follow the
   [ESP-IDF guide](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/project-setup.md) for builds. The first build downloads
   dependencies. Hardware tests require device access from the running environment.
4. To maintain the skill, open the source repository and ask Codex to read
   SKILL.md. Test local edits with the symlink below from a separate project.

## Comandos / Commands

Actualizar un clon limpio desde la raíz del proyecto / Update a clean clone from the project root.
For a personal install use `~/.agents/skills/kode-dot` instead.
Para la instalación personal usa `~/.agents/skills/kode-dot`.

```bash
git -C .agents/skills/kode-dot pull --ff-only
```

Enlace opcional en Linux o macOS para un proyecto sin la skill instalada.
Optional Linux or macOS link for a project without the skill installed.
Replace the example path with the absolute checkout path / Sustituye la ruta por la ruta absoluta del clon.

```bash
mkdir -p .agents/skills
ln -s /path/to/kode-dot-skill .agents/skills/kode-dot
```

Prueba manual desde la raíz del proyecto con instalación local y destino nuevo.
Manual test from the project root with a project installation and a fresh destination.

```bash
SKILL_DIR="$PWD/.agents/skills/kode-dot"
python3 "$SKILL_DIR/scripts/new-app.py" contador --template minimal_c --title "Contador" --description "Cuenta pulsaciones."
```

El generador copia una plantilla. Pide a Codex que implemente el comportamiento y lo pruebe.
The generator copies a template. Ask Codex to implement and test the behavior.

## Otros agentes / Other agents

| Agent | Personal | Project |
|---|---|---|
| OpenCode | `~/.config/opencode/skills/kode-dot/` | `.opencode/skills/kode-dot/` |
| Claude Code | `~/.claude/skills/kode-dot/` | `.claude/skills/kode-dot/` |


---

# Archivo: references/console.md

# The kodeOS console and bench clients

Source: [internals/command-set](https://docs.kode.diy/internals/command-set), [internals/console-protocol](https://docs.kode.diy/internals/console-protocol),
[internals/variables-and-functions](https://docs.kode.diy/internals/variables-and-functions), [internals/bench-tools](https://docs.kode.diy/internals/bench-tools).

## The protocol in one screen

```text
kode> ping
>|pong
>ok

kode> config key="bright" value=50
>|config key="bright" value=50 stored=yes
>ok
```

- One command per line: `verb key=value key="text"`.
- A string is **always quoted**; a number, bool, enum or rgb is **bare**.
- Records start with `>|`; the last line is `>ok` or
  `>err code=N msg=word`.
- Log lines start with `!` and were not asked for.
- Longest line 239 bytes; at most 8 tokens; one command in flight; 5 s
  watchdog (some verbs have longer deadlines).
- Error codes: 1 unknown verb, 2 missing key, 3 bad value, 4 busy/not built,
  5 owner refused, 6 timeout.

## Verbs worth knowing

### System

| Verb | Use |
|---|---|
| `help` | every verb and its keys |
| `ping` | liveness |
| `info` | serial, MAC, slots, fw versions, coredump, NVS, C5 |
| `ps` | AOs, tasks, stacks, heap, dropped counters |
| `tasks` | live tasks and stack free |
| `restart` | warm reset into kodeOS (cable only) |
| `boot_info` | running slot, otadata, reset reason |
| `i2c_scan` | addresses 0x08–0x77 that answer |

### Light, display and input

```text
led_rgb rgb=0,0,200
led_blink period=500
led_off
config key="bright" value=50
tap x=205 y=250
touch x=205 y=250 state=down
btn id=top state=press
btn id=top state=release
screenshot dst=file name=shot.bmp
```

`screenshot dst=console` is refused over the channel; `dst=http` streams JPEG
with a token.

### Files

```text
ls path="/"
pwd
cd path="/sdcard"
stat path="log.txt"
cat path="log.txt" max=4096
mkdir path="notes"
rm path="notes/a.txt"
mv src="a.txt" dst="b.txt"
cp src="a.txt" dst="/storage/a.txt"
write path="notes/a.txt" text="hello\n"
```

The console has its own `/` with `sdcard` and `storage`; paths are not the
app's `sd/…` / `flash/…` form.

### Apps and install

```text
app_list
app_run name="my_app"
app_erase name="my_app"
install src="sd:my_app.bin" dst=app run=on
install src="pending" dst=app
install src="terminal" dst=os size=N crc32=C
install_info
```

`dst`: `os`, `app`, `c5`, `pending`. `run=on` only with `dst=app`.
`app_run`, `install dst=os` and `hcf` reset the board.

### Settings

```text
config
config key="log" value=w
config key="vol" value=70
config key="charge_ma" value=512
config key="wifi" value=on
```

Frequent keys: `bright`, `log` (`d/i/n/w/e/off`), `vol`, `mic_db`, `mute`,
`charge`, `charge_ma`, `wifi`, `ble`, `ble_hid`, `wifi_join`, `wifi_ps`,
`chan`, `sleep_after`, `off_after`, `zone`, `haptic`, `mag_cal`.
Strings are quoted; bools are `on`/`off`; enums are bare.

### Power and rest

```text
bat_info
sleep
power_off
ship_mode
boost state=on
rest parts=3 touch=on
rest_end
lowpower_info
```

`sleep`/`power_off` need `CONFIG_KODE_LOWPOWER`; `ship_mode` is the only door
to ship mode and is cable-only.

### Radio, NFC, RFID, IR

```text
radio_up
radio_info
wifi_scan
wifi_join ssid="MyWiFi" pass="secret"
ble_scan ms=5000
nfc_read ms=1500
nfc_write text="hello"
nfc_emulate uid="04:A2:3B:91" text="hello"
rfid_read ms=2000
rfid_write id="01:02:03:04:05"
ir_send proto=nec addr=0x1234 cmd=0x0001
ir_rx ms=5000
```

NFC/RFID/IR have their own refusals; `help` lists the keys.

### Expansion header

```text
exp
exp pos=1 mode=out level=1
exp pos=8 mode=adc
exp pos=5 mode=pwm hz=1000 duty=500
exp_power state=on
```

`exp` uses **positions 1–14** in the connector order, independent of the app's
`kode_pin_*` numbering. The first write claims J3 for the console for the boot.

### Cron

```text
cron
cron name="riego" when="0 7 * * *" cmd="ping"
cron name="riego" when=off
```

`when` is quoted unless it is the bare word `off`; the line must start with a
verb of the build and cannot be `cron`.

### NVS

```text
nvs_set key="greeting" value="hello"
nvs_get key="greeting"
nvs_del key="greeting"
nvs_list
```

Keys ≤15 bytes, values ≤191; the apps' share is 16 KiB; anyone with the board
can read it. Never store secrets.

## Variables and functions an app adds

Register `static const` tables after `kode_init()`:

```c
KODE_VARIABLES_ADD(vars);
KODE_FUNCTIONS_ADD(fns);
```

- Variables: read with `variable name="row"` or followed with `watch=ms`.
- Functions: run with `function name="row" arg=…`.
- Names `[a-z0-9_]`, 1–15 chars; callbacks run on AO_Console's task and must
  not block.
- Up to 32 variables, 64 functions and 32 settings.

## `kcli.py` and `kble.py`

```bash
python3 tools/kcli.py -p PORT ping
python3 tools/kcli.py -p PORT cmd "app_list"
python3 tools/kcli.py -p PORT --settle 5 install build/app.bin --dst app
python3 tools/kcli.py -p PORT --steal --settle 5 screenshot -o shot.png
python3 tools/kcli.py -p PORT appdata put <project> ./appdata
python3 tools/kble.py term
python3 tools/kble.py cmd "app_list"
python3 tools/kble.py install build/app.bin --dst app
```

- `kcli.py` uses the USB-C cable or the charging base; `kble.py` uses BLE.
- Opening the cable port **resets the board**; batch commands in one session.
- An app from the mailbox holds a sticky request; hold BOT + LEFT ~1 s to
  return to kodeOS first.
- `kmirror.py` shows the glass live in a browser tab.

## BLE console

The Bluetooth console serves the same verbs as the cable. Pairing uses LE
Secure Connections and a six-digit code on the glass. An app's BLE service
uses the same pairing; a new pairing is refused in an app unless it serves
HID and opens `kode_ble_pair_open()`.


---

# Archivo: references/emulator-and-modules.md

# Emulator and module SDKs

Source: <https://github.com/kodediy/kode-emu>, the module SDK repositories, and
<https://github.com/kodediy/kode-apps/blob/develop/RULES.md>. Reviewed
2026-12-17.

## kode-emu — run the Dot without the board

[kode-emu](https://github.com/kodediy/kode-emu) boots the real firmware
(kodeOS or any kode-sdk app) in Espressif's ESP32-P4 emulator and opens the Dot
in a window. **A binary built for the board runs unchanged**; there is one
build.

- [v0.5.0](https://github.com/kodediy/kode-emu/releases/tag/v0.5.0)
  (2026-12-16) uses esp-emu 1.6.0. Running a project boots the official
  KodeOS release and installs the app. A reset returns to the launcher.
  The emulator accepts J3 IO names and supports changing virtual parts and
  microSD while running. See the [versioned guide](https://github.com/kodediy/kode-emu/blob/v0.5.0/docs/GUIDE.md).
- Install ESP-IDF v6.1 in `~/.espressif` and stable Rust. First launch installs
  esp-emu and builds `kode_slave_c5`. Chrome or Edge provides a dedicated
  window. The default browser works as a fallback. Linux also needs `mtools`.
- Platform: made for **macOS on Apple silicon**. Host suites run on Linux, but
  building/running firmware there has not been tried. It runs each emulator on
  one core, so a small machine is slow.
- Needs no Kode Dot, no USB cable, no account.

Commands:

```bash
kode-emu run <project>                  # build, boot, open the window
kode-emu run --no-open <project>        # no window; serves the page
kode-emu install <project>              # build and install into a running kodeOS
kode-emu build <project>                # build only; prints out/<app>.bin
kode-emu review <app>.bin --kodeos <KodeOS> --out review/
kode-emu run --sdk <kode-sdk> <example> # an SDK example against a local SDK
```

`kode-emu review` is the headless path for CI: it boots kodeOS from a fresh
flash, installs the app, runs a JSON scenario (buttons, taps, console lines,
screenshots), checks that kodeOS returns and that no crash/forbidden log line
appeared, and writes `verdict.json` + PNGs. Exit 0 = pass.

What it models (v0.5.0): P4 + 32 MB flash/PSRAM, screen 410×502, touch, six
buttons, LED, haptics, charger/gauge, speaker + mic, IMU/magnetometer, microSD,
Wi-Fi (`kode-emu` open network), BLE (virtual phone), NFC Type 2, 125 kHz RFID,
IR, USB-OTG, and some J3 virtual parts. The 32 kHz crystal
and light sleep are not modeled. Verify timing and sensor accuracy on hardware.

Use it when:

- There is no board on the desk, or the board is on another machine.
- You iterate on UI/touch without flashing every time.
- You want a repeatable review of a `.bin` before publishing.

Do not use it as the only validation. Final checks need a real Dot: radio
timing, power, audio, NFC antenna placement, J3 modules, and the feel of the
screen.

## Module SDKs

The modules plug into J3 and have their own SDKs. Each sits **next to**
kode-sdk: an app pins `kodediy/kode` once, plus one module component. The
module SDKs reviewed here work with kode **v0.1.6** (the app's pin, not the
module's).

| Module | Repository | Components | Latest tag | State |
|---|---|---|---|---|
| Camera | `kodediy/kode-camera-sdk` | `camera`, `camera_sys` | **v0.1.2** | lends J3 by IO on kode v0.1.6; some examples/video/audio offset not yet run on a module |
| Mesh | `kodediy/kode-mesh-sdk` | `mesh`, `mesh_sys` | **v0.1.1** | lends J3 by IO on kode v0.1.6; listen ends with its packet; RX + GNSS run, **TX not yet** |
| Robotics | `kodediy/kode-robotics-sdk` | `robotics`, `robotics_sys` | **v0.1.1** | lends J3 by IO on kode v0.1.6; builds and host-tests; **not run on a module yet** |
| F\*CK | `kodediy/kode-fck-sdk` | `fck`, `fck_sys` | **v0.2.3** | v0.2.3 sends each band through the leg the schematic labels; also J3-by-IO under kode v0.1.6 |
| Maker | — | — | — | no SDK: it is the J3 GPIOs, use `kode_pin_*` with IO8–IO21 (v0.1.6) |

The two components per module are the same split as kode-sdk:

- `camera.h` / `mesh.h` / `robotics.h` / `fck.h`: **blocking** calls for
  `app_main()` and tasks.
- `camera_sys.h` / ...: **non-blocking** commands and requests for an app's own
  Active Object.
- The module belongs to one SDK Active Object (e.g. `AO_Camera`). Never touch
  its chips or pins directly.

### Dependency snippet

```yaml
# main/idf_component.yml
dependencies:
  kodediy/kode:
    git: https://github.com/kodediy/kode-sdk.git
    path: components/kode
    version: v0.1.6
  kodediy/camera:                    # or camera_sys for the AO layer
    git: https://github.com/kodediy/kode-camera-sdk.git
    path: components/camera
    version: v0.1.2
```

```cmake
# main/CMakeLists.txt
idf_component_register(SRCS "app_main.c" INCLUDE_DIRS "."
                       REQUIRES kode camera)
```

Module apps need `CONFIG_KODEOS_RADIO=y` (the C5 switches J3's supply and the
SD card), plus the module's own Kconfig lines from its README. Copy a complete
template from `assets/app_camera/`, `assets/app_mesh/`, `assets/app_robotics/`
or `assets/app_fck/`, or copy `CMakeLists.txt` and `sdkconfig.defaults` from
the module SDK's example.

### Minimal shape

These snippets only show the common start/end shape. Full task-layer and AO
recipes are in `references/module-recipes.md`; complete templates are
`assets/app_camera/`, `assets/app_mesh/`, `assets/app_robotics/` and
`assets/app_fck/`.

```c
#include "kode.h"
#include "camera.h"          /* or mesh.h, robotics.h, fck.h */

KODE_APP_MANIFEST("My module app", "tools");

void app_main(void)
{
    kode_init();
    camera_begin();                       /* takes J3, looks for the module */
    if (camera_wait_present(3000)) {
        camera_photo_save("/sdcard/photo.jpg", 90);
    } else {
        kode_print("no camera: %s", camera_error());
    }
    camera_end();
    kode_exit();
}
```

Naming per module: `mesh_begin/wait_present/status/error`,
`robotics_begin/wait_present/motor_drive/stepper_move/servo_angle`,
`fck_begin/wait_present/firmware/wifi_scan/subghz_spectrum/gnss_read`.

## Catalog treatment

Catalog rule **B1** allows a module SDK as the one exception to the
`kode-sdk`-only rule: its dependencies come from its own repository, with the
same `path` form, no `override_path`, all at one published tag. The list is
`tools/module_sdks.txt` in `kode-apps`.

## Practical advice

1. Build the app first with `kode-emu` if you have a Mac; use the real board
   for the final pass.
2. Pin module SDKs exactly; do not mix a module's develop branch with a
   released kode-sdk.
3. Robotics is the least validated (not run on hardware yet): test with nothing
   attached that could be damaged, especially the stepper, the four outputs and
   the fault latch.
4. Mesh transmits only when the app asks, and 868 MHz is a European band:
   check local rules before transmitting.
5. Camera module apps need the OV5640 Kconfig lines and the radio on.


---

# Archivo: references/hardware.md

# Hardware reference

Source: <https://docs.kode.diy/device/overview>, [device/*](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/official.md), [modules/overview](https://docs.kode.diy/modules/overview),
[hardware/overview](https://docs.kode.diy/hardware/overview).

## The board

| Part | Value |
|---|---|
| Main SoC | **ESP32-P4NRW32X**, 2× RISC-V @ 400 MHz, 32 MB PSRAM in package, 32 MB NOR flash |
| Radio | **ESP32-C5-MINI-1**: Wi-Fi 2.4/5 GHz + BLE (LE only), linked over SDIO |
| Display | 2.06" AMOLED **410 × 502**, CO5300, MIPI-DSI 360 Mbps, RGB565 |
| Touch | CST820 capacitive, one finger, I2C 0x15 |
| IMU | QMI8658A, I2C 0x6A, ±8 g, ±512 °/s, 896.8 Hz |
| Compass | QMC5883P, I2C 0x2C |
| Audio | ES8311 codec, I2C 0x18, I2S; mic ZTS6211E, speaker 8 Ω 1 W, amp NS4150B |
| Charger | BQ25896, I2C 0x6B, 1000 mAh cell |
| Gauge | CW2217, I2C 0x64 |
| LED | KTD2026, I2C 0x30, RGB |
| Haptic | AW86233, I2C 0x5A, 235 Hz LRA |
| Expander | TCA6408A, I2C 0x20: buttons, touch signal, panel power |
| NFC | ST25R3916B, SPI2, 13.56 MHz |
| RFID | 125 kHz EM4100 front end on four GPIO |
| IR | 2× SFH4045N emitters + TSOP75338 receiver, **driven by the C5** |
| Storage | microSD over SDIO, FAT32; 2 MB internal FAT |
| Expansion | J3: 14 GPIOs, 3.3 V, 5 V, I2C/SPI/UART, 20 contacts |

## Component documentation / Documentación por componente

| Componente | Dispositivo · ES | KAOS | Driver |
|---|---|---|
| Procesador | [soc](https://docs.kode.diy/es/device/soc) | — | [clocks](https://docs.kode.diy/sdk/kdrv/clocks) |
| Radio | [soc](https://docs.kode.diy/es/device/soc) | [radio](https://docs.kode.diy/sdk/kaos/radio) · [net](https://docs.kode.diy/sdk/kaos/net) | [c5](https://docs.kode.diy/sdk/kdrv/c5) · [radio](https://docs.kode.diy/sdk/kdrv/radio) |
| Pantalla | [display](https://docs.kode.diy/es/device/display) | [display](https://docs.kode.diy/sdk/kaos/display) | [co5300](https://docs.kode.diy/sdk/kdrv/co5300) |
| Táctil | [display](https://docs.kode.diy/es/device/display) | [touch](https://docs.kode.diy/sdk/kaos/touch) | [cst820](https://docs.kode.diy/sdk/kdrv/cst820) |
| Botones | [input](https://docs.kode.diy/es/device/input) | [buttons](https://docs.kode.diy/sdk/kaos/buttons) | [buttons](https://docs.kode.diy/sdk/kdrv/buttons) |
| Expansor | [input](https://docs.kode.diy/es/device/input) | [ioexp](https://docs.kode.diy/sdk/kaos/ioexp) | [tca6408a](https://docs.kode.diy/sdk/kdrv/tca6408a) |
| Movimiento | [imu](https://docs.kode.diy/es/device/imu) | [imu](https://docs.kode.diy/sdk/kaos/imu) | [qmi8658a](https://docs.kode.diy/sdk/kdrv/qmi8658a) |
| Brújula | [magnetometer](https://docs.kode.diy/es/device/magnetometer) | [imu](https://docs.kode.diy/sdk/kaos/imu) | [qmc5883p](https://docs.kode.diy/sdk/kdrv/qmc5883p) |
| Audio | [microphone](https://docs.kode.diy/es/device/microphone) · [speaker](https://docs.kode.diy/es/device/speaker) | [audio](https://docs.kode.diy/sdk/kaos/audio) | [es8311](https://docs.kode.diy/sdk/kdrv/es8311) |
| Batería | [power](https://docs.kode.diy/es/device/power) | [power](https://docs.kode.diy/sdk/kaos/power) · [lowpower](https://docs.kode.diy/sdk/kaos/lowpower) | [bq25896](https://docs.kode.diy/sdk/kdrv/bq25896) · [cw2217](https://docs.kode.diy/sdk/kdrv/cw2217) |
| LED | [led](https://docs.kode.diy/es/device/led) | [led](https://docs.kode.diy/sdk/kaos/led) | [ktd2026](https://docs.kode.diy/sdk/kdrv/ktd2026) |
| Vibración | [haptic](https://docs.kode.diy/es/device/haptic) | [haptic](https://docs.kode.diy/sdk/kaos/haptic) | [aw86233](https://docs.kode.diy/sdk/kdrv/aw86233) |
| NFC | [nfc](https://docs.kode.diy/es/device/nfc) | [nfc](https://docs.kode.diy/sdk/kaos/nfc) | [st25r3916](https://docs.kode.diy/sdk/kdrv/st25r3916) |
| RFID | [rfid](https://docs.kode.diy/es/device/rfid) | [rfid](https://docs.kode.diy/sdk/kaos/rfid) | [rfid](https://docs.kode.diy/sdk/kdrv/rfid) |
| Infrarrojos | [infrared](https://docs.kode.diy/es/device/infrared) | [ir](https://docs.kode.diy/sdk/kaos/ir) | [ir](https://docs.kode.diy/sdk/kdrv/ir) |
| Almacenamiento | [storage](https://docs.kode.diy/es/device/storage) | [storage](https://docs.kode.diy/sdk/kaos/storage) | [storage](https://docs.kode.diy/sdk/kdrv/storage) |
| J3 | [expansion](https://docs.kode.diy/es/device/expansion) | — | — |

## Modules / Módulos

| Módulo | Guía · ES | Esquema · ES | SDK |
|---|---|---|
| Camera | [Guía](https://docs.kode.diy/es/modules/camera) | [Esquema](https://docs.kode.diy/es/hardware/camera) | [kode-camera-sdk](https://github.com/kodediy/kode-camera-sdk) |
| Maker | [Guía](https://docs.kode.diy/es/modules/maker) | [Esquema](https://docs.kode.diy/es/hardware/maker) | [J3](https://docs.kode.diy/es/device/expansion) |
| Mesh | [Guía](https://docs.kode.diy/es/modules/mesh) | [Esquema](https://docs.kode.diy/es/hardware/mesh) | [kode-mesh-sdk](https://github.com/kodediy/kode-mesh-sdk) |
| Robotics | [Guía](https://docs.kode.diy/es/modules/robotics) | [Esquema](https://docs.kode.diy/es/hardware/robotics) | [kode-robotics-sdk](https://github.com/kodediy/kode-robotics-sdk) |
| Fck | [Guía](https://docs.kode.diy/es/modules/fck) | [Esquema](https://docs.kode.diy/es/hardware/fck) | [kode-fck-sdk](https://github.com/kodediy/kode-fck-sdk) |

## Shared I2C bus

Most chips sit on **GPIO4 (SDA) / GPIO5 (SCL)**. Their addresses:

| Address | Chip | Function |
|---|---|---|
| `0x6B` | BQ25896 | charger |
| `0x64` | CW2217 | battery gauge |
| `0x30` | KTD2026 | RGB LED |
| `0x20` | TCA6408A | IO expander |
| `0x15` | CST820 | touch |
| `0x18` | ES8311 | audio codec |
| `0x6A` | QMI8658A | IMU |
| `0x2C` | QMC5883P | magnetometer |
| `0x5A` | AW86233 | haptic |

The SDK owns all of these. An app asks through `kode.h`; it must not open the
bus and drive them itself. J3 is different: it is the app's.

## Display and buttons wiring

- MIPI-DSI on the P4's DSI pins; `GPIO7` low resets panel + touch.
- TCA6408A pin **P7** powers the panel (3.3 V); pin **P6** takes the touch
  signal.
- Buttons through TCA6408A: **P0** Back (`bottom`), **P1** Up, **P2** Left,
  **P3** Down, **P4** Right. Action (`top`) goes directly to **GPIO35**.
- Pressing pulls the line to 0 V. KodeOS debounces at 30 ms.
- Back also goes to the charger, which is how it powers the board on.

## J3 expansion header

20 contacts, two rows of 10, 2.54 mm. Front row odd contacts, back row even.
With the screen facing you, contact 1 is the leftmost in the front row.

**v0.1.6 uses the IO number printed on the case** (`IO8` … `IO21`), which is the
P4 GPIO behind the pin. **v0.1.5 and the current docs use 1–14 in connector
order.** The table gives both.

| Contact | IO / GPIO | v0.1.5 `kode_pin_*` | Notes |
|---|---|---|---|
| 3 | IO8 | 1 | digital |
| 4 | IO9 | 2 | digital |
| 5 | IO10 | 3 | digital |
| 6 | IO11 | 4 | digital |
| 7 | IO12 | 5 | digital |
| 8 | IO13 | 6 | digital |
| 9 | IO14 | 7 | digital |
| 12 | IO21 | 8 | **analog** |
| 13 | IO19 | 9 | **analog** |
| 14 | IO20 | 10 | **analog** |
| 15 | IO17 | 11 | **analog** |
| 16 | IO18 | 12 | **analog** |
| 17 | IO15 | 13 | digital |
| 18 | IO16 | 14 | **analog** |

Other contacts: 1 = 5 V, 2 = 3.3 V, 19 = 3.3 V, 20 = 5 V, 10 = GND, 11 = GND.
Always look at the silkscreen; the GPIO order jumps after contact 12.

Electrical:

- 68 Ω series + ESD clamp on each GPIO (ESD only, not current limiting).
- 3.3 V rail: TPS62824, up to 1 A, switched by the **C5's GPIO5**. State at app
  start is unknown; call `kode_pin_power_3v3(true)` and wait.
- 5 V: USB-C, dock, or cell through `kode_pin_power_5v(true)`; 2 A resettable
  fuse (~1.5 A at 60 °C). The board can cut it and publish `pin_power_5v_cut`.
- One I2C (10–400 kHz), one SPI (0.1–10 MHz, ≤64 B/transfer), one UART
  (1200–921600 baud) on any pins.
- PWM 1 Hz–40 kHz, up to 8 outputs / 4 frequencies.
- Analog input in millivolts on **IO16–IO21**.
- `pin_<n>_changed` reports edges that settle for ≥30 ms; **n is 8–21** in
  v0.1.6 (1–14 in v0.1.5).
- `kode_sys_exp_*` takes **IO8–IO21** in v0.1.6 (positions 1–14 in v0.1.5).
- A pin lent to a module/bus or listened to refuses other uses until released.
- The **first J3 call claims the header for the whole boot**.

Undriven facts: 3.3 V and 5 V are not promised at app start. Modules may already
hold pins.

## microSD

- SDIO on **GPIO39–GPIO44** (D0, D1, D2, D3, CLK, CMD), 40 MHz, 4-bit.
- Card power switch on **GPIO22** (low = 3.3 V).
- Card detect goes to the **C5 GPIO6**.
- FAT32 only. A >32 GB card comes as exFAT and will not mount. Max file 4 GiB.
- KodeOS mounts the card at boot and when returning to the apps list, not while
  an app is open. Insert before opening the app.
- `sd/` = card, `flash/` = 2 MB internal FAT.
- The card is briefly unavailable when Wi-Fi/BT switches.

## NFC

- ST25R3916B on **SPI2**: GPIO28 (SCK), GPIO30 (MOSI), GPIO31 (MISO),
  GPIO32 (CS); alert on **GPIO29**.
- 13.56 MHz, NFC-A; UID + model, NTAG Type 2 / Type 4 data. **v0.1.6**: text or
  link up to 255 B, a whole NDEF message up to 491 B; emulate a Type 2 tag with
  a 4- or 7-byte UID. v0.1.5's write limit was 95 B.
- Field draws ~109 mA; stop scanning when done.
- Antenna is a 3-turn loop in the top half of the back; tags read best near the
  top edge, not the centre.
- With `CONFIG_KODEOS_NFC=n`, the chip and SPI2 are free for the app.

## RFID (125 kHz)

- EM4100 reader/writer, four GPIO driven by the P4.
- IDs are 5 hex bytes. T5577 tags can be written/cloned; the carrier draws
  ~17 mA.
- Cannot read while emulating, and vice versa.

## Infrared

- Emitters on the C5's **GPIO24** through a MOSFET; receiver on **GPIO23**.
- 950 nm, 38 kHz carrier, NEC encode/decode; raw timings for everything else.
- Peak 147 mA per pulse, ~12 mA averaged over a frame.
- Wired to the C5: `CONFIG_KODEOS_RADIO=y` is required, or `kode_ir_*` fails
  "this firmware has no infrared".
- The receiver ignores its own echo for 120 ms after a send.

## Audio

- ES8311 at I2C `0x18`; I2S on **GPIO33/34/36/37/38**.
- 48 kHz, 16-bit, mono, no resampler.
- Speaker amp NS4150B is switched by the **C5's GPIO4**; it needs the radio
  built/running. With `CONFIG_KODEOS_RADIO=n` the C5 is reset at boot and left
  running for the amp, but the first sound waits ~1.5 s.
- Speaker 8 Ω, 1 W, resonant ~1.3 kHz, little output below 400 Hz.
- Mic always powered; gain 0–42 dB in 6 dB steps.
- Speaker and mic share the codec: never at once.
- Volume 0–100, mute 0/1, not stored.

## Power

- 1000 mAh LiPo, USB-C input (~0.6 A limit), BQ25896 charger.
- Fast charge default 512 mA (0.5 C); settable 64–896 mA in 64 mA steps.
  Charging stops outside 10–45 °C.
- Fuel gauge percentage is estimated from voltage, moves ≤2 points per reading.
- `battery_low` event below 15 %, re-arms 5 points higher.
- Cut-off around 3.3 V on battery; then plug USB-C to charge.
- BOT powers on; a fully drained board also starts when USB-C is plugged.
- `kode_power_off()` = deep sleep; only BOT held ~1 s wakes. Refused while USB
  is in. Needs `CONFIG_KODE_LOWPOWER=y`.
- 5 V boost on J3: up to 0.5 A, refused on USB or cell below 3.6 V, stops if the
  cell falls below 3.3 V **only while awake**.

Measured currents (no C5 unless noted):

| Load | Current |
|---|---|
| NFC field | ~109 mA |
| Display white, full brightness | ~76 mA |
| Both cores at 100 % | ~46 mA |
| RFID carrier | ~17 mA |
| Status LED, all channels 5 mA | ~15 mA |
| Status LED, all channels 24 mA (v0.1.6 max) | ~72 mA |
| IR averaged over a frame | ~12 mA |
| Display at 25 % | ~3 mA |

Brightness is the cheapest saving: 76 mA → 3 mA.

## Modules (J3)

Five boards plug into J3 one at a time: **Maker** (breadboard with the 14
GPIOs), **Robotics** (2 DC motors, servo, I2C, sensor pins), **Camera** (5 MP
OV5640), **Mesh** (LoRa + GNSS) and **F\*CK** (four radios up to Wi-Fi 6).

Their SDKs, versions and maturity are in `emulator-and-modules.md`; the
electrical details are in [the official module directory](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/official.md). A module's firmware takes the
J3 pins with `kode_sys_exp_lend()` and every other call on them is refused.

## Things that bite

1. **Board facts are not app facts.** Flash, PSRAM, cache and SDIO wiring live
   in `kbsp/sdkconfig.board`; copying them into `sdkconfig.defaults` can hang
   the boot with no message.
2. **The radio is off by default in the template.** Wi-Fi, BLE, IR, the speaker
   amp and J3's 3.3 V all need `CONFIG_KODEOS_RADIO=y`; and Kconfig cannot
   deselect `ESP_HOSTED_ENABLED`, so a no-radio app must say `n` explicitly.
3. **One owner per chip.** Do not include ESP-IDF drivers for owned devices.
4. **XTAL-clocked LEDC faults** on this P4 revision with ESP-IDF 6.1. Use the
   PLL clock for timers (`LEDC_USE_PLL_DIV_CLK`); `kode_pin_write_pwm()` already
   does.
5. **USB-C and the magnetic dock at once**: the cable feeds the dock. Use one.
6. **The 3.3 V rail may take a long time** if the C5 is scanning Wi-Fi (~40–90 s,
   plus saved-network joins). `kode_pin_power_3v3()` waits up to 300 s.


---

# Archivo: references/kode-sys.md

# kode_sys — complete request, command and answer map

Source: `components/kode_sys/include/kode_sys.h` at **kode-sdk v0.1.6** and
`components/kqp/include/kqp_signals.h` for answer payloads. Reviewed
2026-12-15. This covers every public `kode_sys_*` call: 47 requests, 43
commands and 48 immediate calls.

For the AO model, priorities, workers and queue rules in prose, read
`references/active-objects.md`. For the equivalent blocking task calls, read
`references/standard-api.md`. Include `kode_sys.h` in an AO file, never
`kode.h`.

## Three kinds of call

| Kind | Shape | What the return means |
|---|---|---|
| **Command** | no caller, no answer | `KODE_OK` = owner's queue accepted it, not that the work finished. Outcome appears in a log line, status read or published event. |
| **Request** | takes `QActive *me` | `KODE_OK` = posted; exactly one answer event is later **posted** to `me` on the named signal. Refusals by the owner arrive in the answer's `rc`. |
| **Immediate** | reads a copy/flag/pin, or subscribes/acts on a driver | Returns the result at once; posts nothing and does not wait, except `kode_sys_nvs_get()` may wait on the store lock. |

A request event has no timeout field on the AO side: once accepted, the owner
answers it. The `ms` argument in some calls (NFC, IR capture, scan, etc.) is
the device window inside the request.

## Rules that decide whether the code works

- **Doors.** One request of each kind per AO at a time. A second before the
  answer returns `KODE_DENIED`. The door opens just before the answer is
  posted, so asking the next request from the answer's handler is valid.
- **Answers are posted, never published.** Do not subscribe to an answer
  signal: the console and kodeOS screens also use them and you would receive
  somebody else's answer.
- **Lent buffers.** Anything marked LENT must stay valid and untouched from
  the call until the answer arrives. The owner may write it in place just
  before posting.
- **Queue depth.** The queue must hold one slot per open door, own events and
  subscribed events, plus listing space. A listing leaves
  `KODE_SYS_LIST_FREE_SLOTS` (8) slots free, so an AO below `AO_Storage`
  that lists needs at least `KODE_SYS_FILE_LIST_MAX` (24) + 8 = 32 slots for
  the listing alone, plus all its other pending events. `KQP_AO_QUEUE_LEN`
  (16) is enough for a simple AO above `AO_Storage`, or one that does not
  list while busy.
- **Paths.** Extended-layer paths are absolute virtual paths:
  `"/sdcard/..."` and `"/storage/..."` (`"/sdcard"`/`"/storage"` for a volume
  root). `kode.h` names the same media `"sd/..."` and `"flash/..."`. v0.1.6
  has no `data/`; that is only unreleased upstream `develop`.
- **Build switches.** Without `CONFIG_KODEOS_WIFI`, `_BLE`, `_NET` or
  `_RADIO`, the owner refuses the related calls (`KODE_DENIED`); IR can
  answer `KODE_IO_ERROR` with no IR block.
- **Answers and the standard layer.** Most answer types alias a
  `kode_sys_*_answer_t`; the actual C struct is from `kqp_signals.h` (named in
  the third column below).

## Requests (47)

### AO_Ir — infrared (3)

| Call | Answer signal | Answer type and fields |
|---|---|---|
| `kode_sys_ir_send_raw(me, sym, n, carrier_hz)` | `IR_SEND_RAW_RSP_SIG` | `kode_sys_ir_send_answer_t` = `StatusRspEvt { rc }`. LENT `sym`; 1–256 symbols, 20 kHz–2 MHz, mark/space ≤32767 µs, frame ≤1500 ms. |
| `kode_sys_ir_capture(me, out, cap, ms)` | `IR_CAPTURE_RSP_SIG` | `kode_sys_ir_capture_answer_t` = `IrCaptureRspEvt { rc, n }`. LENT `out`; up to 256 symbols written; `KODE_TIMEOUT` on silence. |
| `kode_sys_ir_last(me)` | `IR_LAST_RSP_SIG` | `kode_sys_ir_last_answer_t` = `IrLastRspEvt { rc, have, frame }`; `frame` is `IrFrame { addr, cmd, symbols, nec }`, zero unless `have`. |

### AO_Audio — audio (8)

All audio is 48 kHz, 16-bit mono (`KODE_SYS_AUDIO_RATE_HZ`). The extended
whole-buffer recorder and file recorder are capped at
`KODE_SYS_AUDIO_BUF_SECONDS` (30 s), unlike task-layer recording (up to 2 h).

| Call | Answer signal | Answer type and fields |
|---|---|---|
| `kode_sys_audio_info_read(me)` | `AUDIO_INFO_RSP_SIG` | `kode_sys_audio_info_answer_t` = `AudioInfoRspEvt { rc, info }`; `AudioInfo { rate, present, open, busy, bits, volume, mic_db, mute }`. |
| `kode_sys_audio_play(me, frames, n)` | `AUDIO_DONE_SIG` | `kode_sys_audio_answer_t` = `AudioDoneEvt { rc, frames }`. LENT `frames`; 1–`KODE_SYS_AUDIO_MAX_FRAMES` (30 s). |
| `kode_sys_audio_record(me, buf, cap, ms)` | `AUDIO_REC_RSP_SIG` | `kode_sys_audio_answer_t` = `AudioDoneEvt { rc, frames }`; `frames` = frames written. LENT `buf`; `ms` capped by `cap` and 30 s. |
| `kode_sys_audio_record_file(me, path, ms)` | `AUDIO_FILE_RSP_SIG` | `kode_sys_audio_file_answer_t` = `AudioFileRspEvt { rc, path, bytes, ms }`; path <96 bytes incl. NUL; `ms` capped at 30 s. |
| `kode_sys_audio_stream_open(me)` | `AUDIO_STREAM_OPEN_RSP_SIG` | `AudioDoneEvt { rc, frames }`. Opens the speaker stream; only `me` writes and closes it. AO_Audio closes it after 10 s without a write that put frames in (counted from open if none yet); `frames` unused. |
| `kode_sys_audio_stream_close(me)` | `AUDIO_STREAM_CLOSE_RSP_SIG` | `AudioDoneEvt { rc, frames }`; answered once the ring drains (or refused if another AO owns it). |
| `kode_sys_audio_mic_open(me)` | `AUDIO_MIC_OPEN_RSP_SIG` | `AudioDoneEvt { rc, frames }`. Opens the microphone reader; only `me` reads and closes it. |
| `kode_sys_audio_mic_close(me)` | `AUDIO_MIC_CLOSE_RSP_SIG` | `AudioDoneEvt { rc, frames }`; unread frames are lost. |

Use the immediate `kode_sys_audio_stream_write()` and
`kode_sys_audio_mic_read()` below while open. A microphone reader that falls
`KODE_SYS_AUDIO_MIC_FRAMES` (240000 frames, 5 s) behind ends, and the next
read returns `KODE_NO_RESOURCES`.

### AO_Imu — motion (5)

| Call | Answer signal | Answer type and fields |
|---|---|---|
| `kode_sys_imu_read(me)` | `IMU_SAMPLE_RSP_SIG` | `kode_sys_imu_answer_t` = `ImuSampleRspEvt { rc, sample }`; `sample` is `ImuSample { a_mg[3] (mg), w_mdps[3], temp_dc (tenths °C) }`. |
| `kode_sys_mag_read(me)` | `MAG_SAMPLE_RSP_SIG` | `kode_sys_mag_answer_t` = `MagSampleRspEvt { rc, mg[3] }`; raw milligauss on chip axes. `KODE_ERROR` = no conversion ready, ask again. |
| `kode_sys_mag_cal_get(me)` | `MAG_CAL_RSP_SIG` | `kode_sys_mag_cal_answer_t` = `MagCalRspEvt { rc, op, present, corr }`; `op = KODE_SYS_MAG_CAL_GET`. |
| `kode_sys_mag_cal_set(me, corr)` | `MAG_CAL_RSP_SIG` | `MagCalRspEvt`; `op = KODE_SYS_MAG_CAL_SET`, `corr` copied. `corr` is `MagCorr { offset_mg[3], scale_milli[3] }`; out-of-limits set answers `KODE_DENIED`. |
| `kode_sys_mag_cal_clear(me)` | `MAG_CAL_RSP_SIG` | `MagCalRspEvt`; `op = KODE_SYS_MAG_CAL_CLEAR`. |

### AO_Nfc — NFC (7)

Text and single-record NDEF capacity is 255 characters (256 with NUL);
whole-message capacity is 491 bytes. A request holds the reader/field only
for its window.

| Call | Answer signal | Answer type and fields |
|---|---|---|
| `kode_sys_nfc_read_tag(me, ms)` | `NFC_READ_RSP_SIG` | `kode_sys_nfc_read_answer_t` = `NfcReadRspEvt { rc, tag }`; `tag` is `NfcTag { uid[10], uid_len, atqa, sak, type }`. |
| `kode_sys_nfc_ndef_read(me, ms)` | `NFC_NDEF_RSP_SIG` | `kode_sys_nfc_ndef_answer_t` = `NfcNdefRspEvt { rc, have_tag, uid, uid_len, atqa, sak, type, uri, len, text[256] }`; one URI or Text record as text. |
| `kode_sys_nfc_ndef_read_message(me, buf, cap, ms)` | `NFC_NDEF_RSP_SIG` | `NfcNdefRspEvt`; LENT `buf` receives the raw message, `len` gives its bytes; `KODE_SYS_NFC_NDEF_TOO_LONG` if it does not fit. |
| `kode_sys_nfc_ndef_write_uri(me, uri, ms)` | `NFC_NDEF_RSP_SIG` | `NfcNdefRspEvt`; tag identity and `rc`; text empty on a write. `uri` copied, <256 bytes. |
| `kode_sys_nfc_ndef_write_text(me, text, ms)` | `NFC_NDEF_RSP_SIG` | `NfcNdefRspEvt`; tag identity and `rc`; text empty on a write. `text` copied, <256 bytes. |
| `kode_sys_nfc_emulate_start(me, card)` | `NFC_EMU_RSP_SIG` | `kode_sys_nfc_emu_answer_t` = `NfcEmuRspEvt { rc, reads }`; `card` copied (`kode_sys_nfc_card_t` = `uid`, `uid_len` 0/4/7, `atqa`, `sak`, `uri`, `ndef`, `raw_len`, `raw`). |
| `kode_sys_nfc_emulate_stop(me)` | `NFC_EMU_RSP_SIG` | `NfcEmuRspEvt { rc, reads }`; only the AO that started it may stop it; `reads` is total READs served. |

NDEF read failures with `have_tag` true: `KODE_SYS_NFC_NDEF_NO_MESSAGE`
(`KODE_ERROR`), `_LOCKED` (`KODE_DENIED`), `_TOO_LONG`
(`KODE_NO_RESOURCES`), `_LOST` (`KODE_TIMEOUT`). With `have_tag` false,
`KODE_TIMEOUT` means no tag in the window, `KODE_DENIED` reader busy,
`KODE_IO_ERROR` no reader fitted. Parse a raw message with the immediate
`kode_sys_nfc_record()` below.

### AO_Rfid — 125 kHz RFID (4)

IDs are 5 bytes (`KODE_SYS_RFID_ID_BYTES`), most-significant nibble first.

| Call | Answer signal | Answer type and fields |
|---|---|---|
| `kode_sys_rfid_read(me, ms)` | `RFID_OP_RSP_SIG` | `kode_sys_rfid_answer_t` = `RfidOpRspEvt { write=false, rc, id[5], rf_div }`. |
| `kode_sys_rfid_write(me, id, ms)` | `RFID_OP_RSP_SIG` | `RfidOpRspEvt { write=true, rc, id[5], rf_div }`; clones to T5577 and reads back; boosts VO4 during write. |
| `kode_sys_rfid_emulate_start(me, id)` | `RFID_EMU_RSP_SIG` | `kode_sys_rfid_emu_answer_t` = `RfidEmuRspEvt { rc, stop=false }`; `id` copied. |
| `kode_sys_rfid_emulate_stop(me)` | `RFID_EMU_RSP_SIG` | `RfidEmuRspEvt { rc, stop=true }`; only the AO that started it may stop it. |

A missing LF front end cannot be sensed; a read simply times out.

### AO_Storage — files (8)

Path limit is `< KODE_SYS_FILE_PATH_MAX` (96 bytes incl. NUL). One call moves
at most `KODE_SYS_FILE_READ_MAX` (32768) bytes.

| Call | Answer signal | Answer type and fields |
|---|---|---|
| `kode_sys_file_status(me, path)` | `FILE_STATUS_RSP_SIG` | `kode_sys_file_answer_t` = `FileRspEvt { rc, more, count, got, stat or space }`; `stat` is `FileStat { exists, is_dir, size }`. Missing path is `KODE_OK` with `exists=false`. |
| `kode_sys_file_space(me, volume)` | `FILE_SPACE_RSP_SIG` | `FileRspEvt`; `space` is `FileSpace { total_kb, free_kb }`; `volume` must be `"/sdcard"` or `"/storage"`. |
| `kode_sys_file_list(me, path, skip)` | `STORAGE_ENTRY_SIG` (0–24 entries), then `FILE_LIST_END_SIG` | Each entry is `kode_sys_file_entry_t` = `StorageEntryEvt { name[96], size, from_sd, is_dir, pos, name_cut }`. End is `FileRspEvt { rc, count, more }`; page from `skip + count`. |
| `kode_sys_file_create_folder(me, path)` | `FILE_FOLDER_RSP_SIG` | `FileRspEvt`; parent must exist; `rc` only. |
| `kode_sys_file_delete(me, path)` | `FILE_DELETE_RSP_SIG` | `FileRspEvt`; file or empty directory; `rc` only. |
| `kode_sys_file_rename(me, from, to)` | `FILE_RENAME_RSP_SIG` | `FileRspEvt`; same volume only; `rc` only. |
| `kode_sys_file_read(me, path, offset, buf, cap)` | `FILE_READ_RSP_SIG` | `FileRspEvt`; LENT `buf`, `got` bytes written; `got < cap` = EOF. |
| `kode_sys_file_write(me, path, data, len, append)` | `FILE_WRITE_RSP_SIG` | `FileRspEvt`; LENT `data`; `append=true` keeps existing bytes, `false` truncates. `rc` only. |

`FileRspEvt` contains a union (`stat` or `space`), not both; `more`, `count`
and `got` only apply to the listed calls. `rc` is `KODE_DENIED` for a bad
path or a transfer in flight, `KODE_ERROR` for an unmounted volume or failed
call.

### AO_Net — network (8)

Requires Wi-Fi joined and `CONFIG_KODEOS_NET`. Extended-layer limits differ
from `kode.h`: host <64, URL <80, Content-Type <48 bytes incl. NUL; ping
count 1–10. Names and URLs are copied, never cut.

| Call | Answer signal | Answer type and fields |
|---|---|---|
| `kode_sys_net_lookup(me, host)` | `NET_LOOKUP_RSP_SIG` | `kode_sys_net_answer_t` = `NetHostRspEvt { rc, stats }`; `stats.ip4` holds the address, network byte order. `NetPingStats` also has `tx, rx, min_ms, avg_ms, max_ms`. |
| `kode_sys_net_ping(me, host, count)` | `NET_PING_RSP_SIG` | `NetHostRspEvt { rc, stats }`; one echo per second; `rc=KODE_OK` even when `rx=0`. |
| `kode_sys_http_get(me, url, buf, cap, headers)` | `NET_HTTP_RSP_SIG` | `kode_sys_http_answer_t` = `NetHttpRspEvt { rc, post=false, result }`; `NetHttpResult { status, content_length, body_len, kept, truncated, range_total }`. LENT `headers` and `buf`. |
| `kode_sys_http_get_range(me, url, offset, buf, cap, headers)` | `NET_HTTP_RSP_SIG` | `NetHttpRspEvt`; status `206` = bytes from `offset`; `200` = server ignored range (only kept when `offset=0`); `416` = offset past end. LENT `headers`/`buf`. |
| `kode_sys_http_post(me, url, body, len, ctype, buf, cap, headers)` | `NET_HTTP_RSP_SIG` | `NetHttpRspEvt { rc, post=true, result }`; LENT `body`, `headers`, `buf`; `ctype` <48 bytes. |
| `kode_sys_http_get_file(me, url, path)` | `HTTP_FILE_PROGRESS_SIG` per chunk, then `HTTP_FILE_RSP_SIG` | `kode_sys_http_file_answer_t` = `HttpFileEvt { rc, stopped, status, written, size, total }`; URL <256; resumable from existing file length; one download board-wide; no rest while it runs. |
| `kode_sys_http_file_stop(me)` | `HTTP_FILE_RSP_SIG` | Same `HttpFileEvt`, with `stopped=true` and bytes kept; only the AO that started the download. |
| `kode_sys_udp_send(me, host, port, data, len)` | `NET_UDP_RSP_SIG` | `kode_sys_udp_answer_t` = `NetUdpDoneEvt { rc, sent }`; LENT `data`. |

`headers` is a NULL-name-terminated `kode_http_header_t` array, written as
given. Header refusal is immediate `KODE_DENIED`. `rc` meanings: `KODE_IO_ERROR`
no network, `KODE_DENIED` AO_Net worker busy, `KODE_ERROR` lookup/refusal,
`KODE_TIMEOUT` guard expired.

### AO_Radio — radio listings and streams (4)

| Call | Answer signal | Answer type and fields |
|---|---|---|
| `kode_sys_wifi_scan(me)` | `WIFI_SCAN_ENTRY_SIG` per network (≤24), then `WIFI_SCAN_RSP_SIG` | Entry `kode_sys_wifi_scan_entry_t` = `WifiScanEntryEvt { ssid[33], rssi, channel, authmode, bssid[6], gen }`. Answer `kode_sys_wifi_scan_answer_t` = `ScanRspEvt { rc, seen, more, rest }`. |
| `kode_sys_wifi_frames(me, on, channel)` | `WIFI_FRAMES_STATE_SIG`; while on also `WIFI_FRAMES_TICK_SIG` and `WIFI_FRAME_SIG` | State `WifiFramesStateEvt { on, channel, joined, why }`; tick `WifiFramesTickEvt { channel, joined, rssi_max, heard, mgmt, data, dropped }`; frame `WifiFrameEvt { channel, rssi, fc, addr1, addr2, addr3, len, head_len, head }`. Receive-only. |
| `kode_sys_ble_scan(me, ms)` | `BLE_SCAN_ENTRY_SIG` per device (≤24), then `BLE_SCAN_RSP_SIG` | Entry `BleScanEvt { addr[6], rssi, name, addr_type, mfg_len, mfg, svc_n, svc16, gen }`. Answer `kode_sys_ble_scan_answer_t` = `ScanRspEvt { rc, seen, more, rest }`; `ms` 500–30000. |
| `kode_sys_ble_heard(me, on)` | `BLE_HEARD_STATE_SIG`; while on also `BLE_HEARD_SIG` | State `BleHeardStateEvt { on, why, heard, dropped }`; record `BleHeardEvt { addr, addr_type, rssi, pdu, len, data, dropped }`. Passive continuous advertisements; one AO at a time. |

Both scans share one radio slot; a newer Wi-Fi/Bluetooth request cancels an
older one with `KODE_CANCELLED`. Do not immediately retry after cancellation.
`WIFI_SCAN_*` uses `KODE_SYS_LIST_FREE_SLOTS` margin in the asker's queue,
just like file listings. `wifi_frames` and `ble_heard` also need queue room
for posted ticks/frames/records; size queues from the header's margin notes.

## Commands (43)

Commands post and return; `KODE_OK` does not mean done. `KODE_NO_RESOURCES`
means the queue margin was full or the event pool dry: try later. A command
with a void return (`audio_record_stop`, `haptic_stop`) accepts at most one
pending stop; calling again adds nothing.

| Owner | Commands |
|---|---|
| `AO_LedMgr` | `kode_sys_led_set(on)`, `kode_sys_led_toggle()`, `kode_sys_led_set_rgb(r,g,b)`, `kode_sys_led_set_max_current(ma)` — 1–24 mA per colour at 255. |
| `AO_Display` | `kode_sys_screen_brightness(pct)` — 0 or 5–100, lasts for the app only; `kode_sys_screen_sleep(sleep)` — sleeps/wakes, publishes `DISPLAY_SLEEP_SIG`; `kode_sys_screen_parked(seq)` — answer `DISPLAY_PARK_SIG` from an app renderer (kscreen does it itself). |
| `AO_Ir` | `kode_sys_ir_send_nec(addr, cmd)` — NEC frame; raw send is a request. |
| `AO_Audio` | `kode_sys_audio_tone(hz 400–3400, ms, amp_pct 1–100)`, `kode_sys_audio_volume(pct 0–100)`, `kode_sys_audio_mic_gain(db 0–42, 6 dB steps)`, `kode_sys_audio_mute(on)`, `kode_sys_audio_record_stop()` — ends an in-memory/mic-reader recording; ignored for a file recording. |
| `AO_Haptic` | `kode_sys_haptic_play_buzz(ms 1–2000, gain 0–100)`, `kode_sys_haptic_play_pattern(seg_ms, n 1–16, gain)`, `kode_sys_haptic_hold(gain)`, `kode_sys_haptic_stop()`. |
| `AO_AppMgr` | `kode_sys_flash(src, dst, run)` — `src` `"fs:<file>"`, `"sd:<file>"`, bare name or http(s) URL ≤256; `dst` `"os"` or `"app"`; `run` ignored for `"os"`. |
| `AO_Net` | `kode_sys_mqtt_connect(uri, user, pass)`, `kode_sys_mqtt_disconnect()`, `kode_sys_mqtt_publish(topic, data, len)`, `kode_sys_mqtt_subscribe(topic)`, `kode_sys_mqtt_unsubscribe(topic)` — needs Wi-Fi and `CONFIG_KODEOS_NET`; `MQTT_MSG_SIG` carries inbound messages to subscribers. |
| `AO_Radio` | `kode_sys_wifi_connect(ssid, pass)` (`ssid=NULL` joins a remembered one; remembered after success), `kode_sys_wifi_disconnect()` (credentials kept); `kode_sys_ble_set_name(name)`, `kode_sys_ble_set_data(data, len)`, `kode_sys_ble_set_value(chr, data, len)`, `kode_sys_ble_notify(chr, data, len)`, `kode_sys_ble_queue_push(chr, data, len)`, `kode_sys_ble_queue_clear(chr)` — app GATT service values/notifications. |
| `AO_LowPower` | `kode_sys_power_sleep()` — ASLEEP, light sleep; `kode_sys_power_off()` — deep sleep, BOT wakes; `kode_sys_rest(parts, wake)` — named parts (`KODE_SYS_REST_*`) plus optional CPU wake sources (`kode_sys_rest_wake_t`); `kode_sys_rest_end()`. Requires `CONFIG_KODE_LOWPOWER`; outcome via `LOWPOWER_STATE_SIG`, `LOWPOWER_PART_SIG`, `LOWPOWER_REFUSED_SIG`. |
| `AO_Power` | `kode_sys_power_boost(on)` — 5 V on J3 from battery (0.5 A, refused on USB/low cell); `kode_sys_power_charge(on)`; `kode_sys_power_charge_limit(ma 64–896, 64 mA steps)`. Outcome in `POWER_CTRL_SIG` / `POWER_EVT_SIG`; boost cut in `POWER_BOOST_CUT_SIG`. |
| `AO_Radio` (J3 supply) | `kode_sys_exp_power(on)` — switches J3's +3.3 V rail through the C5; publishes `EXP_POWER_SIG` (`kode_sys_exp_power_done_t { on, rc }`). |
| `AO_Boot` | `kode_sys_exit_to_os()`, `kode_sys_home_defer()` (ask for grace after `HOME_SIG`), `kode_sys_home_now()` (reset now), `kode_sys_nvs_set(key, value)` — key ≤15 chars, value ≤191 chars; `kode_sys_nvs_get()` reads it. NVS is plain flash, not a vault. |

## Immediate calls (48)

Safe from an AO or task except where noted. They post nothing.

### Time, device, buttons

| Call | Returns / notes |
|---|---|
| `kode_sys_time_ms()` | Milliseconds since boot, wraps ~49 days. |
| `kode_sys_device_id()` | Board serial string (`"KODE78YR5EEV0XS"` style), safe in topic/filename/URL; `""` if unreadable. |
| `kode_sys_clock_read(&unix_s)` | `KODE_OK` with UTC Unix seconds; `KODE_ERROR` if clock unknown. |
| `kode_sys_clock_local(&time)` | `kode_sys_time_t { year, month, day, hour, minute, second, weekday }` in system zone. |
| `kode_sys_button_read_mask()` | Bitmask `1U << KODE_SYS_BUTTON_{UP,DOWN,LEFT,RIGHT,TOP,BOT}`; find edges by comparing polls. |
| `kode_sys_button_read_presses(id)` | Presses since boot for that button; misses no tap between polls. |

### Audio, NFC, RFID, screen state

| Call | Returns / notes |
|---|---|
| `kode_sys_audio_stream_write(me, frames, n, channels, &taken)` | Pushes into the stream `me` opened. `channels` `KODE_SYS_AUDIO_CHANNELS_MONO` or `_STEREO`. `KODE_OK` all fit, `KODE_TIMEOUT` partial (`taken`), `KODE_DENIED` wrong AO/bad arg. Only one writer thread at a time. |
| `kode_sys_audio_mic_read(me, frames, n, &got)` | Takes frames the reader `me` opened; never waits. `KODE_TIMEOUT` fewer so far; `KODE_NO_RESOURCES` 5 s behind; `KODE_IO_ERROR` codec failed; `KODE_DENIED` stopped/no reader. |
| `kode_sys_haptic_is_holding()` | Whether a hold is active, whoever started it. |
| `kode_sys_nfc_is_emulating()` | Whether NFC card emulation is active. |
| `kode_sys_rfid_is_emulating()` | Whether RFID tag emulation is active. |
| `kode_sys_screen_is_asleep()` | Whether display is asleep (requested or board rest). |
| `kode_sys_nfc_record(msg, len, &pos, &rec)` | Iterate raw NDEF records: `pos=0` first, then each `KODE_OK`; fills `kode_sys_nfc_record_t { tnf, kind, type, type_len, prefix, data, len }`. `KODE_ERROR` no more/bad record, `KODE_DENIED` NULL. |
| `kode_sys_console_congested()` | True while console output is backed up; pace producers. |

### Console, store, Wi-Fi/MQTT/BLE status and service

| Call | Returns / notes |
|---|---|
| `kode_sys_nvs_get(key, out, cap)` | Reads string stored by `kode_sys_nvs_set`; `KODE_DENIED` when absent/unusable; waits on store lock, so not from a `kode_worker` job. |
| `kode_sys_wifi_status(out)` | `kode_sys_wifi_status_t { state, ip4, ssid }`; states `KODE_SYS_WIFI_STATE_{IDLE,CONNECTING,GOT_IP,DISCONNECTED}`. |
| `kode_sys_wifi_left()` | True when leave is done and no network asked since. |
| `kode_sys_wifi_none_remembered()` | True once C5 reports no remembered network. |
| `kode_sys_mqtt_is_connected()` | Current MQTT connection state. |
| `kode_sys_mqtt_status(out)` | `kode_sys_mqtt_status_t { state, err, answers, uri, channel }`; states/errors in `KODE_SYS_MQTT_*`. |
| `kode_sys_ble_enabled()` | User's Bluetooth switch in Settings. |
| `kode_sys_ble_service_select(svc)` | Choose a named service (`KODE_SYS_BLE_SERVICE_NAMED`) or NULL; must run before Bluetooth registers GATT at first start in the boot. |
| `kode_sys_ble_service_fault(why, cap)` | True if declared app service was rejected; writes reason. |
| `kode_sys_ble_queue_room(chr, &room)` | Free slots in a `KODE_SYS_BLE_QUEUED` characteristic (0–8). |
| `kode_sys_ble_subscribe(me)` | Subscribe `me` to app GATT `BLE_APP_WRITE_SIG` (`kode_sys_ble_written_t`), `BLE_APP_LINK_SIG` (`kode_sys_ble_link_t`), `BLE_APP_TAKEN_SIG` (`kode_sys_ble_taken_t`) and link `AO_Radio`. |
| `kode_sys_ble_hid_select(kinds)` | Choose `KODE_SYS_BLE_HID_MOUSE`/`_KEYBOARD`/both/0 before GATT registration; needs console pairing config. |
| `kode_sys_ble_hid_ready()` | A host is subscribed to every served HID report kind. |
| `kode_sys_ble_hid_mouse(buttons, dx, dy, wheel)` | Queue one mouse report (`buttons` bit0 left, bit1 right, bit2 middle); `KODE_NO_RESOURCES` ring full (16 slots). |
| `kode_sys_ble_hid_click(buttons)` | Press+release mouse buttons; both queued or neither. |
| `kode_sys_ble_hid_keys(modifiers, keys)` | Keyboard report of currently held keys (≤6 usage IDs, `NULL` = none). |
| `kode_sys_ble_hid_tap(modifiers, key)` | Press+release one key; both queued or neither. |
| `kode_sys_ble_pair_open()` | Open 5-minute pairing window while HID served; code arrives on `BLE_PAIR_SIG`. |
| `kode_sys_ble_pair_subscribe(me)` | Subscribe to `BLE_PAIR_SIG` (`kode_sys_ble_pair_t { phase, passkey, outcome }`) and link `AO_Radio`. |
| `kode_sys_battery_read(out)` | `kode_sys_battery_t { vbat_mv, soc_pct, charging, vbus, gauge_ok }`; charging `KODE_SYS_CHARGE_*`. |
| `kode_sys_touch_subscribe(me)` | Subscribe to and link `TOUCH_EVT_SIG` (`TouchEvt { x, y, pressed, t_ms, stale, remote }`). A bare `QActive_subscribe` links nothing. |

### J3 expansion header (IO8–IO21)

| Call | Returns / notes |
|---|---|
| `kode_sys_exp_input(io, bias)` | Make input with `KODE_SYS_GPIO_PULL_{NONE,UP,DOWN}`; first call on J3 claims header. |
| `kode_sys_exp_output(io, level)` | Make output and drive level. |
| `kode_sys_exp_write(io, level)` | Drive an existing output. |
| `kode_sys_exp_level(io)` | Read level of input/output. |
| `kode_sys_exp_adc(io, &raw, &mv, &calibrated)` | 12-bit count and millivolts; pins with ADC only. |
| `kode_sys_exp_pwm(io, hz 1–40000, duty_x10 0–1000)` | Configure/retune PWM (duty in tenths of a percent). |
| `kode_sys_exp_irq(io, kind, cb, arg)` | Attach IRQ to an input: `KODE_SYS_GPIO_IRQ_{LOW_LEVEL,ANY_EDGE,HIGH_LEVEL}`; callback runs in ISR context, may only post a static event or give semaphore. |
| `kode_sys_exp_irq_enable(io)` | Re-enable pin IRQ after serving. |
| `kode_sys_exp_release(io)` | Return pin to free high-Z. |
| `kode_sys_exp_info(io, &info)` | `kode_sys_exp_info_t { gpio, adc, lp, mode, tag }`; `mode` `KODE_SYS_EXP_{FREE,IN,OUT,ADC,PWM,LENT}`. |
| `kode_sys_exp_lend(io, n, tag, gpio)` | Lend pins to an app-driven ESP-IDF peripheral; tag must outlive loan. |
| `kode_sys_exp_return(tag)` | Give back all pins/controllers under tag. |
| `kode_sys_exp_ctrl(bus, tag, &id)` | Book an I2C/SPI/UART controller (`KODE_SYS_EXP_{I2C,SPI,UART}`) under tag; install the IDF driver yourself from one task. |

## Published events worth subscribing to

Do not confuse these with answer signals (never subscribe to an answer).

| Signal | Event type / meaning |
|---|---|
| `BUTTON_EVT_SIG` | `ButtonEvt { id, pressed, t_ms, remote }` — edge events. |
| `TOUCH_EVT_SIG` | `TouchEvt` — requires `kode_sys_touch_subscribe(me)`. |
| `DISPLAY_STATE_SIG`, `DISPLAY_REPAINT_SIG`, `DISPLAY_PARK_SIG`, `DISPLAY_SLEEP_SIG` | Panel state, repaint request, park request (answer with `screen_parked`), sleep outcome. |
| `POWER_EVT_SIG`, `POWER_CTRL_SIG`, `POWER_BOOST_CUT_SIG`, `POWER_CRITICAL_SIG` | Battery/power state; critical is `POWER_CRITICAL_SIG` with `kode_sys_battery_critical_t { critical }`. |
| `HOME_SIG` | User held BOT for the home hold; save then `kode_sys_home_defer()`/`kode_sys_home_now()`. |
| `LOWPOWER_STATE_SIG`, `LOWPOWER_PART_SIG`, `LOWPOWER_REFUSED_SIG` | Board rest state and part outcomes. |
| `EXP_POWER_SIG` | `kode_sys_exp_power_done_t { on, rc }` — J3 supply switch done. |
| `MQTT_MSG_SIG`, `MQTT_STATE_SIG` | Inbound MQTT message / client state. |
| `BLE_APP_WRITE_SIG`, `BLE_APP_LINK_SIG`, `BLE_APP_TAKEN_SIG`, `BLE_PAIR_SIG` | App GATT writes/link/queue reads and pairing (needs the matching `kode_sys_ble_*subscribe`). |

## Minimal request shape inside an AO

```c
#include "kode_sys.h"

enum { REQUEST_DONE_SIG = MAX_SIG + 1 };   /* app's own range starts at MAX_SIG */

static QState App_running(AppAo * const me, QEvt const * const e)
{
    switch (e->sig) {
    case Q_ENTRY_SIG:
        (void)kode_sys_imu_read(&me->super);   /* answer: IMU_SAMPLE_RSP_SIG */
        return Q_HANDLED();
    case IMU_SAMPLE_RSP_SIG: {
        ImuSampleRspEvt const *a = Q_EVT_CAST(ImuSampleRspEvt);
        if (KODE_OK == (kode_status_t)a->rc) {
            /* use a->sample.a_mg / w_mdps / temp_dc */
        }
        return Q_HANDLED();
    }
    default:
        return Q_SUPER(&QHsm_top);
    }
}
```

First verify a received answer is for this AO's request: the door rule and
signal come only to `me` because `me` named itself in the request. Never
subscribe to `IMU_SAMPLE_RSP_SIG`; handle it in the AO's switch only after
requesting it.


---

# Archivo: references/kody-and-assets.md

# Kody, Lottie and Kody's pack

Source: <https://docs.kode.diy/sdk/kui>,
<https://docs.kode.diy/internals/gui/kody-pack>,
<https://docs.kode.diy/sdk/design-rules>,
<https://github.com/kodediy/kode-sdk/blob/v0.1.6/components/kui/kody/include/kui_kody.h>,
<https://github.com/kodediy/kode-sdk/blob/v0.1.6/components/kui/kody/include/kui_kody_anchor.h>,
<https://github.com/kodediy/kode-sdk/blob/v0.1.6/components/kui/kody/include/kui_kody_anims.h>,
<https://github.com/kodediy/kode-sdk/blob/v0.1.6/components/kui/pack/include/kui_pack.h>,
`components/kui/CMakeLists.txt`, `components/kui/tools/kodygen.py`,
`components/kui/kody/pack/kode.json` at **kode-sdk v0.1.6**; and
<https://github.com/kodediy/KodeOS/blob/v0.1.6/components/kgui/kgui_assets.c>,
`components/kgui/kgui_assets.h`, root `CMakeLists.txt`, `tools/kcli.py`,
`tools/kpayload.py` at **KodeOS v0.1.6**. Reviewed 2026-12-15.

For the rest of `kui` (components, styles, fonts, tokens, glass) and the LVGL
lifecycle, read `references/ui-and-display.md` and
`references/lvgl-cookbook.md`.

## What Kody is

**Kody** is the Kode Dot's character. Its animations are **Lottie** files drawn
by `lv_lottie` over **ThorVG** on LVGL's thread. `kui` provides:

- the player (`kui_kody.h`, `kui_kody.c`);
- anchor arithmetic (`kui_kody_anchor.h`);
- a generated built-in clock scene (`kui_kody_anims.h`);
- the pack reader and validator (`kui_pack.h`, `kui_pack.c`);
- the official pack (`kody/pack/kode.json` and 70 `.json.z` files).

`kui_pack` is a **C library**, not a CLI: it parses `kode.json`, enforces the
manifest and Lottie limits, and answers lookups. It does not read files, choose
a medium, inflate files or install anything. KodeOS's `components/kgui/kgui_assets.c`
does that orchestration; an app that wants its own animations uses the player
directly (or calls `kui_pack` itself).

## Kody player (`kui_kody.h`)

The player and its built-in scenes exist only when **all three** LVGL options
are on (see [Kconfig and CMake](#kconfig-and-cmake)). Without them
`kui_kody.c` compiles to nothing and a call fails at link time.

```c
typedef struct {
    const uint8_t *zlib;     /* zlib stream, or plain JSON when deflated=false */
    uint32_t       zlib_len; /* bytes in zlib */
    uint32_t       json_len; /* bytes the JSON has / inflates to */
    uint16_t       w, h;     /* canvas, px; must equal the player's */
    uint16_t       frames;   /* op - ip */
    uint8_t        fps;      /* design rate, normally 30; 1..60 for a pack */
    uint8_t        anchor;   /* frames between anchor poses; 0 = none */
    bool           deflated; /* true: zlib is a zlib stream; false: raw JSON */
} kui_kody_anim_t;
```

| Call | Semantics |
|---|---|
| `lv_obj_t *kui_kody_create(lv_obj_t *parent, uint16_t w, uint16_t h)` | Create a player for one canvas size, named `kody_#`, transparent and non-clickable/non-scrollable. No draw buffer is taken until the first play. Returns `NULL` when a size is 0 or state allocation fails. |
| `bool kui_kody_play(lv_obj_t *k, const kui_kody_anim_t *a, bool loop)` | Play from frame 0, dropping whatever played, queued or stopped. Inflates, parses and rasterises frame 0 before returning. A one-shot holds its last frame. `false` for a different canvas, allocation failure, bad data, or NULL; a failed start leaves the player empty. |
| `void kui_kody_then(lv_obj_t *k, const kui_kody_anim_t *next, bool loop)` | Queue `next` for the end of the current pass (a one-shot hands over instead of holding; a loop hands over at its last frame). With nothing playing or a one-shot holding, starts at once. A second call replaces the first. A pending reaction plays first. |
| `bool kui_kody_react(lv_obj_t *k, const kui_kody_anim_t *r)` | Play one reaction at the loop's next anchor, then resume the loop there. Needs a loop playing, one reaction at a time. On an anchor it starts at once; it also wakes a paused/frozen player. False for NULL, wrong canvas, no loop playing, a reaction already waiting/playing, or allocation/inflate failure. |
| `void kui_kody_freeze(lv_obj_t *k)` | Stop on the loop's next anchor; at once when on one or when the loop has no anchors. A waiting reaction plays first. |
| `void kui_kody_pause(lv_obj_t *k)` | Stop now, on the frame on the glass. Queue/reaction stay. |
| `void kui_kody_resume(lv_obj_t *k)` | Continue from where it stopped; lifts pause/freeze. A held one-shot stays held. |
| `void kui_kody_stop(lv_obj_t *k)` | Drop current, queued, waiting reaction and return loop, delete the internal Lottie child. The `kody_#` player and its draw buffer remain until the player object is deleted; play again with `kui_kody_play()`. After this the caller may free animation data. NULL is safe. |
| `bool kui_kody_is_still(lv_obj_t *k)` | True when frozen, paused, holding a one-shot end, or empty (nothing rasterises). A hidden/off-screen player is not still. |
| `bool kui_kody_is_reacting(lv_obj_t *k)` | True while a reaction waits for its anchor or plays. |
| `bool kui_kody_reaction_plays(lv_obj_t *k)` | True only once the reaction has begun to play (past its anchor wait). |
| `uint16_t kui_kody_next_anchor(uint16_t frame, uint16_t anchor, uint16_t frames)` | First anchor strictly after `frame`, wrapping to 0 past the last; with `anchor=0` returns `frames-1`; with `frames=0` returns 0. |
| `bool kui_kody_crossed(uint16_t prev, uint16_t now, uint16_t target, uint16_t frames)` | Whether a playhead step `prev -> now` passed or landed on `target`, wrapping across the end of the pass. |

Player rules that matter:

- A player accepts only animations with its own `w x h`; make one player per
  canvas size (scene `410 x 334`, empty `410 x 369`, cards `410 x 160`,
  loading `264 x 264`).
- Switches happen only on an anchor or the last frame of a pass. **Anchors**
  are frames with the same pose as frame 0, spaced every `anchor` frames; a
  reaction starts and ends on one.
- The first play, a hand-over, a reaction and a return to a loop inflate and
  parse in the LVGL thread's step (the first play also rasterises frame 0
  before returning). The JSON block is temporary; no inflated JSON stays in
  memory while the animation plays.
- Descriptors must stay valid until `kui_kody_stop()` (or the player is
  deleted); a descriptor points to its `zlib`/JSON bytes, and the player keeps
  pointers to descriptors it was given. KodeOS's `kgui_assets` keeps loaded file
  blocks in PSRAM and stops players before retiring a pack.
- A player that is hidden, off its screen or scrolled out of view stands on the
  last frame it drew and resumes when visible.
- A plain `.json` is passed with `deflated=false` and
  `zlib_len == json_len == byte count`. A `.json.z` is a zlib stream (RFC 1950,
  as Python `zlib.compress()` writes) passed with `deflated=true`,
  `zlib_len` = stored bytes, `json_len` = inflated bytes.

### Built-in animations

`kui_kody_anims.h` declares these descriptors (all `410 x 334`, 30 fps):

| Descriptor | Frames | Anchor | JSON inflated | Compiled in v0.1.6 `kui` `SRCS` |
|---|---:|---:|---:|---|
| `kody_reloj` | 540 | 45 | 30,623 B | yes |
| `kody_despierta_reloj` | 57 | none | 25,480 B | yes |
| `kody_reloj_te_mira` | 45 | none | 25,509 B | yes |
| `kody_reloj_mira_hora` | 45 | none | 25,069 B | no (generated and declared) |
| `kody_reloj_lee_aviso` | 90 | none | 29,007 B | no (generated and declared) |
| `kody_reloj_enchufado` | 90 | none | 29,318 B | no (generated and declared) |

The v0.1.6 `components/kui/CMakeLists.txt` adds only `kody_reloj.c`,
`kody_despierta_reloj.c` and `kody_reloj_te_mira.c` to `kody_srcs` when
`CONFIG_LV_USE_LOTTIE` is on (the fallback clock scene); the other three `.c`
files exist and are declared in the header, but referencing them without adding
their sources fails to link. The docs page describes six built-ins; the v0.1.6
checkout compiles three. The official pack is the normal source of scenes and
reactions.

### Minimal player example

Called from the LVGL thread (a `kscreen` owner or another LVGL owner after
`kscreen_open()` returned `KODE_OK`), with
`kodediy/kscreen` (which brings `kui` and LVGL) at v0.1.6:

```c
#include "kui.h"
#include "kui_kody.h"
#include "kui_kody_anims.h"

/* Build the fallback clock scene on a parent object. */
lv_obj_t *make_kody(lv_obj_t *parent)
{
    lv_obj_t *k = kui_kody_create(parent, 410U, 334U);
    if (NULL == k) {
        return NULL;
    }
    lv_obj_align(k, LV_ALIGN_BOTTOM_MID, 0, 0);

    if (!kui_kody_play(k, &kody_reloj, true)) {
        kui_kody_stop(k);
        return k;
    }
    /* Optional reaction; react() needs a loop already playing. */
    (void)kui_kody_react(k, &kody_reloj_te_mira);
    return k;
}
```

For a cold-start wake-up followed by the loop, replace the play line with
`kui_kody_play(k, &kody_despierta_reloj, false)` then
`kui_kody_then(k, &kody_reloj, true)`; wait until the loop is playing before
calling `kui_kody_react()`.

## Pack API (`kui_pack.h`)

`kui_pack.c` is the only file in the SDK that includes `cJSON.h`; it parses on
PSRAM (`khal_alloc_psram`) and checksums with `khal_crc32`. Parser arrays live
in PSRAM; free with `kui_pack_free()`.

### Constants and errors

| Constant | Value |
|---|---|
| `KUI_PACK_FORMAT` | `1` (the only manifest format accepted) |
| `KUI_PACK_MANIFEST_MAX` | 256 KiB |
| `KUI_PACK_FILE_MAX` | 64 KiB (one file as stored) |
| `KUI_PACK_JSON_MAX` | 96 KiB (one Lottie JSON inflated) |
| `KUI_PACK_MAX_DEPTH` | 32 JSON nesting levels |
| `KUI_PACK_MAX_PRECOMP` | 2 precomp levels |
| `KUI_PACK_NAME_MAX` / `KUI_PACK_FILE_NAME_MAX` / `KUI_PACK_TEXT_MAX` | 15 / 40 / 31 chars |
| `KUI_PACK_FRAMES_MAX` / `KUI_PACK_FPS_MAX` | 1800 / 60 |
| `KUI_PACK_SCENES_MAX` / `KUI_PACK_REACT_MAX` | 32 / 128 |
| `KUI_PACK_SHA256_LEN` / `KUI_PACK_ANCHOR_MAX` | 32 bytes / 255 |
| `KUI_PACK_NONE` | `0xFFFF` (no scene/file/role index) |
| `KUI_PACK_SCENE_W` x `KUI_PACK_SCENE_H` | 410 x 334 |
| `KUI_PACK_EMPTY_W` x `KUI_PACK_EMPTY_H` | 410 x 369 |
| `KUI_PACK_CARD_W` x `KUI_PACK_CARD_H` | 410 x 160 |
| `KUI_PACK_LOADING_SIDE` | 264 x 264 |
| `KUI_PACK_HOUR_LAST` / `KUI_PACK_HOUR_END` | 23 / 24 |
| `KUI_PACK_LOG_TEXT_MAX` | 40 characters of a manifest string quoted in a log line |

`kui_pack_err_t`: `KUI_PACK_OK`, `KUI_PACK_E_SIZE`, `_DEPTH`, `_JSON`, `_FORMAT`,
`_SCHEMA`, `_NAME`, `_FILE`, `_HASH`, `_CANVAS`, `_FRAMES`, `_FPS`, `_PRECOMP`,
`_MEMORY`. `kui_pack_err_word(e)` returns the word used in logs and console
records: `"ok"`, `"size"`, `"depth"`, `"json"`, `"format"`, `"schema"`, `"name"`,
`"file"`, `"hash"`, `"canvas"`, `"frames"`, `"fps"`, `"precomp"`, `"memory"`;
`"error"` for an unknown value.

### Calls

| Call | Semantics |
|---|---|
| `kui_pack_err_t kui_pack_parse(const char *text, size_t len, kui_pack_t *out)` | Parse and validate `kode.json`. Rejects empty/over-256 KiB with `size`; checks depth without recursion before cJSON; unknown keys are ignored and logged at debug; fills `out` (including `crc` CRC-32 of the manifest bytes) on success. On failure `out` owns no arrays and is safe to free. |
| `void kui_pack_free(kui_pack_t *p)` | Free arrays and zero `p`, restoring `role[] = KUI_PACK_NONE`. NULL-safe and idempotent. |
| `uint16_t kui_pack_scene_find(const kui_pack_t *p, const char *name)` | Scene index, or `KUI_PACK_NONE`. |
| `uint16_t kui_pack_file_find(const kui_pack_t *p, const char *name)` | File index, or `KUI_PACK_NONE`. |
| `uint16_t kui_pack_scene_for_hour(const kui_pack_t *p, int8_t hour)` | First `face.hours` window with `from <= hour < to`; otherwise `default_scene`. A negative hour (clock unknown) returns the default. |
| `bool kui_pack_hashed(const kui_pack_t *p)` | True only when the pack has files and **every** named file has a digest. This is the installer's precondition. |
| `void kui_pack_role_canvas(kui_pack_role_t role, uint16_t *w, uint16_t *h)` | Canvas for a role (`EMPTY` 410x369, `WRITING`/`GOODBYE`/`FAULT` 410x160, `LOADING` 264x264); 0, 0 for an out-of-range role. |
| `bool kui_pack_file_canvas(const kui_pack_t *p, uint16_t file, uint16_t *w, uint16_t *h, uint16_t *anchor)` | Canvas/anchor a file plays with (a loop uses the scene anchor; wake, reaction and role files use 0). False if the file serves two different canvases/anchors, is used by nothing, or the index is invalid. |
| `kui_pack_err_t kui_pack_check_anim(const char *json, size_t len, uint16_t w, uint16_t h, uint16_t anchor, kui_pack_anim_t *out)` | Check **plain** JSON against a role canvas/anchor in this order: `size` (empty or >96 KiB), `depth`, `json`, `canvas` (`w`/`h` must match exactly), `fps` (whole 1..60), `frames` (`op - ip` whole, 1..1800, divisible by non-zero `anchor`), `precomp` (chain >2 or cycle). It also requires `layers` to be an array. Fills `w`, `h`, `frames`, `fps`, `depth`, `precomp` as far as it got. A `.json.z` must be inflated by the caller first. |
| `uint16_t kui_pack_json_depth(const char *text, size_t len)` | Non-recursive bracket/brace depth outside strings; NULL is 0; does not validate JSON. |
| `bool kui_pack_file_name_ok(const char *name)` | True for 1..40 chars of `[A-Za-z0-9_.-]`, not starting with `.`, ending `.json` or `.json.z`; false for NULL. |

Important structs (`kui_pack.h`):

- `kui_pack_file_t { char name[41]; uint8_t sha256[32]; bool hashed; }`
- `kui_pack_scene_t { char name[16]; uint16_t wake, loop, anchor;
  uint16_t on_first[KUI_PACK_TRIGGER_COUNT]; uint16_t on_count[...]; }`
- `kui_pack_window_t { uint8_t from, to; uint16_t scene; }`
- `kui_pack_t { name[32], version[32], files*, n_files, scenes*, n_scenes,
  react*, n_react, windows*, n_windows, default_scene, role[5], crc }`
- `kui_pack_anim_t { uint16_t w, h, frames; uint8_t fps; uint16_t depth, precomp; }`

`kui_pack_role_t`: `KUI_PACK_ROLE_EMPTY=0`, `_WRITING`, `_GOODBYE`, `_LOADING`,
`_FAULT`, `_COUNT`. `kui_pack_trigger_t`: `KUI_PACK_TRIGGER_LOOK=0`, `_HOUR`,
`_NOTICE`, `_PLUG`, `_JOKE`, `_COUNT`. `kui_pack_src_t`: `KUI_PACK_SRC_BUILTIN=0`,
`_SD` (`/sdcard/kode/`), `_FS` (`/storage/kode/`) — source selection itself lives
in KodeOS's `kgui_assets.c`, not in `kui_pack`.

### Minimal pack example

```c
#include <string.h>
#include "kode.h"
#include "kui_pack.h"

static void inspect_manifest(const char *path) /* e.g. "sd/kode/kode.json" */
{
    const char *text = kode_file_read(path); /* copied by the parser below */
    if (NULL == text) {
        kode_print("read: %s", kode_error());
        return;
    }

    kui_pack_t pack;
    kui_pack_err_t err = kui_pack_parse(text, strlen(text), &pack);
    if (KUI_PACK_OK != err) {
        kode_print("manifest refused: %s", kui_pack_err_word(err));
        return;
    }

    uint16_t scene = kui_pack_scene_for_hour(&pack, -1); /* default when time unknown */
    uint16_t w = 0U;
    uint16_t h = 0U;
    kui_pack_role_canvas(KUI_PACK_ROLE_EMPTY, &w, &h);
    kode_print("pack %s %s: %u scenes, empty %ux%u, scene %s",
               pack.name, pack.version, (unsigned)pack.n_scenes,
               (unsigned)w, (unsigned)h, pack.scenes[scene].name);
    kui_pack_free(&pack);
}

static bool check_plain_lottie(const char *path) /* .json, not .json.z */
{
    uint32_t len = 0U;
    const uint8_t *json = kode_file_read_bytes(path, &len);
    if (NULL == json) {
        return false;
    }
    kui_pack_anim_t info;
    kui_pack_err_t err = kui_pack_check_anim((const char *)json, len,
                                              KUI_PACK_SCENE_W, KUI_PACK_SCENE_H,
                                              45U, &info);
    return KUI_PACK_OK == err;
}
```

For a `.json.z`, inflate it first with `khal_zlib_decompress()` into at most
`KUI_PACK_JSON_MAX` bytes and pass the plain JSON to `kui_pack_check_anim()`.
The `kui_kody_anim_t` descriptor can point directly at the zlib stream with
`deflated = true` and `json_len` set to the inflated size.

## Pack layout and `kode.json`

A pack is **one flat folder named `kode`** at a medium's root, with no
subfolders:

```text
/sdcard/kode/              (microSD; wins when mounted and valid)
/storage/kode/             (internal FAT; KodeOS ships the official pack here)
  kode.json
  <name>.json or <name>.json.z
  ...
```

KodeOS looks at `/sdcard/kode/kode.json` first, then `/storage/kode/kode.json`,
then falls back to the built-in `reloj` scene. It never mixes files from two
sources; a valid card pack hides the whole FAT pack. A bad manifest on the card
is logged and the FAT pack plays.

The official pack in `components/kui/kody/pack/` at v0.1.6 has 10 scenes
(`tren`, `parque`, `camping`, `azotea`, `madrugada`, `desayuno`, `taller`,
`lluvia`, `playa`, `reloj`), 70 `.json.z` files plus `kode.json` (71 files),
197,633 bytes of streams + 11,638 bytes manifest = 209,271 bytes. Its version is
`2026.11.26.1`; `face.default` is `tren`, no hour windows. The five roles are
`empty=duda`, `writing=portatil`, `goodbye=despide`, `loading=cargando`,
`fault=error_banda`. (The docs `sdk/kui` page says 69 `.json.z`; the v0.1.6 tree
and `sha256` map have 70.)

### Manifest schema

| Top-level key | Required | Meaning |
|---|---|---|
| `format` | yes | Number `1`; anything else is `format` (missing too). |
| `name`, `version` | no | Strings ≤31 chars, shown by `assets_info`; empty if absent. |
| `canvas` | no | `{"w":410,"h":334}` for scenes. If present, any other size refuses the whole pack (`canvas`) before reading a file. |
| `scenes` | yes | Array of 1..32 scene objects. |
| `face` | no | `{"default":"<scene>","hours":[{"from":0..23,"to":1..24,"scene":"<scene>"}]}`. Windows must have `from < to` (no midnight wrap; use `"to":24`). First matching window wins. Unknown scene in `default` falls back to scene 0; unknown scene in a window drops that window (both with warnings). |
| `empty`, `writing`, `goodbye`, `loading`, `fault` | no | One filename per role. |
| `sha256` | no | Object mapping filename to 64 **lower-case** hex digits. Reading a pack ignores missing digests; installing to the FAT requires every file to have one (`kui_pack_hashed()`). |

Each scene object:

| Scene key | Required | Meaning |
|---|---|---|
| `name` | yes | 1..15 chars of `a-z`, `0-9`, `_`; unique. |
| `wake` | yes | Filename played once when Kody wakes (its last frame is the loop's frame 0). |
| `loop` | yes | Filename repeated while awake. |
| `anchor` | no | 0..255 frames between anchors; 0/absent = none. A scene with no anchors has no reactions even if `on` lists files. |
| `on` | no | Object mapping trigger names to arrays of filenames. Triggers: `look`, `hour`, `notice`, `plug`, `joke`. Max 128 reactions across all scenes. With several files KodeOS picks one at random. |

Unknown keys, roles and triggers are ignored and logged at debug level, so a
newer pack still reads on v0.1.6. One file may serve two places only if both use
the same canvas and anchor (`kui_pack_file_canvas()` enforces it).

### Role canvases

| Role | Canvas | Where KodeOS plays it |
|---|---|---|
| `wake`, `loop`, `on.*` | 410 x 334 | Face (the lock screen scene) |
| `empty` | 410 x 369 | Empty launcher |
| `writing` | 410 x 160 | Format role; no v0.1.6 screen plays it |
| `goodbye` | 410 x 160 | Format role; no v0.1.6 screen plays it |
| `loading` | 264 x 264 | Loading screen |
| `fault` | 410 x 160 | Fault notice band (drawn at 13/10 scale) |

Leaving out a role changes the screen rather than refusing the pack: no `empty`
means the QR alone, no `loading` means the line alone, no `fault` means a red X
instead of Kody. `writing` and `goodbye` are named in the manifest format but
are not loaded by v0.1.6 `kgui_assets`.

### Limits and Lottie checks

| What | Limit |
|---|---|
| `kode.json` | ≤256 KiB (`KUI_PACK_MANIFEST_MAX`) |
| One file as stored | ≤64 KiB (`KUI_PACK_FILE_MAX`) |
| One Lottie's inflated JSON | ≤96 KiB (`KUI_PACK_JSON_MAX`) |
| JSON nesting | ≤32 (`KUI_PACK_MAX_DEPTH`) |
| Precomp chain | ≤2 levels; cycles refused (`KUI_PACK_MAX_PRECOMP`) |
| Frames per pass (`op - ip`) | 1..1800; if loop has non-zero `anchor`, must be a multiple |
| Frame rate (`fr`) | Whole number 1..60 |
| Scene name | 1..15 `[a-z0-9_]`, unique |
| File name | 1..40 `[A-Za-z0-9_.-]`, not starting `.`, ending `.json` or `.json.z` |
| Pack `name`/`version` | ≤31 chars |
| Scenes / reactions | ≤32 / ≤128 |
| Canvas | Exactly the role's `w x h` from the Lottie's own `w`/`h` |
| `anchor` | 0..255 (`KUI_PACK_ANCHOR_MAX`) |

`kui_pack_check_anim()` checks form only; a file that passes can still trip
ThorVG at draw time because the checks do not prove the renderer survives.
`kodygen.py --lint` additionally rejects features the board's ThorVG ignores:
pucker & bloat (`pb`), zig-zag (`zz`), any layer effect other than Gaussian
blur (`ty` 29), expressions (`x`), image layers (`ty` 2), text layers (`ty` 5)
and 3D (`ddd` 1). `kodygen.py --lint` also prints per-animation shape, keyframe
and JSON-depth costs without writing anything.

### Minimal manifest

```json
{
  "format": 1,
  "name": "My pack",
  "version": "1.0",
  "canvas": {"w": 410, "h": 334},
  "scenes": [
    {
      "name": "reloj",
      "wake": "wake.json.z",
      "loop": "loop.json.z",
      "anchor": 45,
      "on": {
        "look": ["look.json"],
        "hour": ["hour.json.z"]
      }
    }
  ],
  "face": {
    "default": "reloj",
    "hours": [
      {"from": 6, "to": 10, "scene": "reloj"}
    ]
  },
  "empty": "empty.json.z",
  "loading": "loading.json.z",
  "fault": "fault.json.z"
}
```

This manifest is readable as-is (including from a card). Installing it to the
internal FAT requires a `sha256` entry for every file it names; `kcli.py
assets-install` and `kble.py assets-install` compute missing digests before
sending.

## Installing, checking and generating

**There is no standalone `kui_pack` CLI or separate pack-tool repository.**
Verified v0.1.6 workflow:

- **Card:** copy the flat folder's files to `/kode/` on the microSD card. No
  digest is required to read a pack. The card pack wins over the FAT pack and
  built-in scene.
- **USB or BLE:** from a **KodeOS v0.1.6** checkout, with the board running
  kodeOS:
  ```bash
  python3 tools/kcli.py -p PORT assets-install DIR
  python3 tools/kble.py assets-install DIR
  ```
  `kcli.py`/`kble.py` share `kpayload.py:assets_plan()`: it reads
  `DIR/kode.json`, checks filenames and file presence/≤64 KiB, verifies any
  supplied digests, adds missing `sha256` entries, then sends `kode.json`
  first and each named file via `file_put` to `/storage/kode.new/`, wrapped in
  `assets_begin arg=<total>` and `assets_commit`. The board validates the
  manifest and every file, digest and limit, writes `.ok`, removes old named
  files from `/storage/kode/`, moves the new files in (manifest last), removes
  `.ok`, and re-resolves the source. A power failure mid-move is finished at the
  next boot from `.ok`. A failed check leaves `/storage/kode/` unchanged.
- **KodeOS console functions** (records `>|assets`, end `>ok`/`>err`):
  `assets_info`, `assets_check arg=sd|fat`, `assets_reload`,
  `assets_begin arg=<bytes>`, `assets_commit`, `assets_update [URL]`, and
  `assets_try arg="<file>"`. `assets_update` fetches the official manifest from
  `CONFIG_KGUI_ASSETS_URL` (default
  `https://assets.kode.diy/kody/v1/kode.json`) and its files from the same
  folder, stages and commits to the FAT (never the card); it needs Wi-Fi with an
  address and no image write in flight.
- **Official pack generation:** `components/kui/tools/kodygen.py` in kode-sdk
  reads `components/kui/kody/assets/kody.json` and its `kody_*.json` sources
  (schema with `animations` entries: `name`, `source`, `w`, `h`, `anchor`,
  `recolour`, `scale`, `dx`, `dy`, `builtin`, `help`; plus the `pack` block).
  It reframes/recolours/minifies, deflates to `.json.z`, drops `meta`/`mn`/`nm`
  keys, writes `kody/pack/kode.json` with digests, and regenerates built-in
  `.c`/`kui_kody_anims.h`. Modes: default writes, `--check` reports drift,
  `--lint` refuses unsupported Lottie features and prints costs without writing.
  It is the official pack generator, not a generic folder packer.
- KodeOS's root `CMakeLists.txt` copies `sdk/components/kui/kody/pack/` into
  the `storage` FAT image's `kode/` directory. `idf.py storage-flash` writes that
  partition (about 2,016 KB; a plain `idf.py flash` does not touch it). The
  `storage` partition is user-owned apart from `/storage/kode/` and
  `/storage/.kode/`; flashing it replaces all apps/settings stored there.

## Runtime, performance and memory

- **Source choice:** card `/sdcard/kode/` (checked after the card mounts, ~1 s
  or more, then re-resolved if valid) wins over FAT `/storage/kode/` (manifest
  read without waiting for the card, ~60 ms at boot), then built-in `reloj`.
  KodeOS waits up to `CONFIG_KGUI_ASSETS_WAIT_MS` (default 3000 ms) for the pack
  at boot before waking Kody in the built-in scene.
- **What is loaded:** the manifest arrays are PSRAM. At source activation
  `kgui_assets` reads the `empty`, `loading` and `fault` role files and keeps
  them. A scene's `wake` and `loop` are read when Kody is about to play them;
  reactions are read when their trigger fires; `writing`/`goodbye` are not read.
  Each file is checked once when it arrives (deflated files are inflated into a
  scratch PSRAM block for checks and freed); the player inflates it again at
  each play. Files over 64 KiB or JSON over 96 KiB are refused.
- **Dead scenes:** a refused wake/loop makes the scene dead (skipped); a refused
  reaction is dropped from its list; a refused role renders nothing. If two
  different scenes' wake-ups are refused for `canvas`, the pack is treated as
  drawn for another face and all scene files become dead while role files stay.
  A card pack whose manifest passes can still have dead files; KodeOS logs each
  refusal with its word and depth.
- **Player cost (measured/documented for Kode Dot):**
  - PSRAM: one draw buffer per player, `w * h * 4` (410x334 ARGB8888
    premultiplied = **547,760 B**), allocated on the first play and kept until
    the player object is deleted. `kui_kody_stop()` frees only the active Lottie
    child/model, not the buffer.
  - Per start: ~11 KiB inflater state for a deflated file plus a PSRAM block of
    `json_len` (≤96 KiB), both freed before the start returns. Largest built-in
    inflate measured at 1.9 ms on a Dot.
  - ThorVG model: 22–34 KiB of small `new` allocations per live model, kept to
    one model per player; board `malloc()` takes PSRAM, so no `operator new` is
    needed. The rasteriser's `rleRender` uses about 18 KiB of stack on the LVGL
    task plus LVGL's own stack.
  - Flash: ThorVG + `lv_lottie` + player + built-in streams named by the app;
    pack animations take no flash (stored in FAT/SD). The six built-in streams'
    stored sizes are 5,200; 4,334; 4,354; 4,309; 4,573; 4,777 bytes in the
    header/docs order (`kody_reloj`, `kody_despierta_reloj`,
    `kody_reloj_te_mira`, `kody_reloj_mira_hora`, `kody_reloj_lee_aviso`,
    `kody_reloj_enchufado`); only the first three are compiled by v0.1.6 CMake.
  - `kui_pack` checks depth with a non-recursive scan before cJSON (which
    recurses on the stack), so a deeply nested file cannot overflow the stack
    before being refused; precomp traversal is iterative over PSRAM flags.
- **Coordinate/placement convention:** scene canvases are 410x334 and sit on
  the glass's bottom edge; `empty` 410x369 is the launcher, cards are 410x160,
  `loading` is 264x264 centred. KodeOS draws the scene at the bottom of the
  410x502 glass.

## Kconfig and CMake

An app that draws or plays Kody needs `kui` and LVGL on the glass. Easiest is to
pin `kodediy/kscreen`, which pulls `kui`, LVGL 9.6 and cJSON:

```yaml
# main/idf_component.yml
dependencies:
  kodediy/kode:
    git: https://github.com/kodediy/kode-sdk.git
    path: components/kode
    version: v0.1.6
  kodediy/kscreen:
    git: https://github.com/kodediy/kode-sdk.git
    path: components/kscreen
    version: v0.1.6
```

```cmake
# main/CMakeLists.txt
idf_component_register(SRCS "app_main.c" "app_ao.c" INCLUDE_DIRS "."
                       REQUIRES kode
                       PRIV_REQUIRES kscreen)
```

If you use `kui_kody_*`/`kui_pack_*` headers directly in app code, `kscreen` is
still the normal component that supplies `kui`, LVGL and the display owner
(`kscreen_open()` calls `kui_init()`). `kodediy/kui` can be named directly if
you already own LVGL setup, but it still brings LVGL and cJSON; there is no
pack-only component. `kui_pack` itself has no extra CMake requirement beyond
the `kui` component.

`sdkconfig.defaults` (app config only; board settings come from
`components/kbsp/sdkconfig.board` via the template):

```ini
CONFIG_LV_USE_THORVG=y
CONFIG_LV_USE_THORVG_INTERNAL=y
CONFIG_LV_USE_LOTTIE=y
```

Without these three lines `kui_kody.c` and the built-in animations compile to
nothing and linking fails naming `kui_kody_create` (the docs `sdk/kui` warning).
KodeOS's own `sdkconfig.defaults` sets `CONFIG_LV_USE_THORVG=y` and
`CONFIG_LV_USE_LOTTIE=y`; the docs page's third line selects the internal
ThorVG implementation, so set all three in an app to be explicit. The board
file already configures PSRAM and LVGL's custom PSRAM allocator; do not copy
board settings into the app's defaults. `components/kui/CMakeLists.txt` forces
LVGL to `-O2`, moves LVGL draw thread stacks to PSRAM, and builds ThorVG
without its SVG loader or threads.
KodeOS's `kgui_assets.c` is controlled by `CONFIG_KODEOS_GUI`, with
`CONFIG_KGUI_ASSETS_URL` for the official pack URL; apps do not run
`kgui_assets` unless they build KodeOS.


---

# Archivo: references/lvgl-cookbook.md

# LVGL and kui cookbook

Source: [sdk/kscreen](https://docs.kode.diy/sdk/kscreen), [sdk/kui](https://docs.kode.diy/sdk/kui), [device/display](https://docs.kode.diy/device/display), kui and kscreen v0.1.6,
LVGL 9.6.

This is the "how to build a screen" companion to `references/ui-and-display.md`
(the API). It assumes C and the AO model. For Kody/Lottie animation players and
Kody packs (`kui_pack`), read `references/kody-and-assets.md`.

## 1. Choose the stack first

| Need | Use | Why |
|---|---|---|
| A value, a few buttons, a text line | `kode_screen` | 32 widgets, no LVGL in your code |
| A full-glass drawing or game | `kode_screen` + canvas | direct draw calls, simple loop |
| A list, sheet, settings, keyboard, animation | `kscreen` + LVGL + `kui` | real widgets, scroll, focus, themes |
| A game that draws whole frames | `kscreen_present()` | bypasses LVGL for one scaled flip |

Do not mix the two stacks in one app. `kode_screen` is blocking and runs in a
task; `kscreen` runs in one AO at `KODE_PRIO_USER_GUI`.

## 2. `kode_screen` recipes

### Widgets

```c
(void)kode_screen_new("Settings");
kode_widget_t value = kode_screen_add_value("21.5", "C");
kode_widget_t button = kode_screen_add_button("Start");
(void)kode_screen_add_text("Action starts. Back leaves.");
(void)kode_widget_set_text(value, "%.1f", temperature);
(void)kode_widget_set_color(value, KODE_YELLOW);
```

- Widgets stack top-to-bottom, centred; no coordinates.
- Up to 32 widgets; 4 canvases; 4 images.
- `add_value` number ≤9 chars, unit ≤15.
- Adding a widget checks limits and copies the string.
- A button's label cannot be changed; only text/value widgets.
- `kode_widget_was_pressed()` reports a tap since the last ask.

### Canvas

```c
kode_canvas_t c = kode_screen_add_canvas(KODE_CANVAS_WIDTH_MAX,
                                         KODE_CANVAS_HEIGHT_MAX);
(void)kode_canvas_fill(c, KODE_BLACK);
(void)kode_fill_circle(c, 205, 251, 40, KODE_BLUE);
(void)kode_draw_text(c, 205, 450, "tap to move", KODE_GREY, KODE_ALIGN_CENTER);
```

- Full glass 410 x 502, or body 346 x 264 (with title) / 346 x 422 (bare).
- A full-glass canvas covers the header.
- Draw over the old frame; clearing the whole canvas each frame flickers.
- `kode_draw_text()` returns after drawing, so later shapes land on top.
- Text supports ASCII, `·`, `°` and `\n`.
- `kode_draw_png()` decodes in the caller's task and waits.
- v0.1.6: `kode_draw_pixels()` copies RGB565 pixels you hold; `kode_jpeg_*`
  encodes/decodes with `CONFIG_KODE_JPEG=y`.

### Touch loop

```c
int16_t x, y;
if (kode_touch_read(&x, &y)) {
    /* a finger is down at x, y */
}
kode_delay(30);
```

The first call starts the touch controller. Poll in a loop; a drag leaves a
trail if you connect the points.

## 3. `kscreen` lifecycle

```c
QActive_ctor(&s_ao.super, Q_STATE_CAST(&App_initial));
kscreen_ctor(&s_ao.screen, &s_ao.super, APP_TICK_SIG);
QActive_setAttr(&s_ao.super, TASK_NAME_ATTR, "app_ao");
QACTIVE_START(&s_ao.super, KODE_PRIO_USER_GUI, s_queue, Q_DIM(s_queue),
              s_stack, sizeof(s_stack), (void *)0);
```

- `APP_TICK_SIG` must be `>= MAX_SIG`.
- `kscreen_start()` subscribes to the display, touch and power signals, then
  asks AO_Display for the panel.
- Build the UI **only** in the `DISPLAY_STATE_SIG` handler when
  `kscreen_open()` returns `KODE_OK`.
- Route `APP_TICK_SIG` to `kscreen_tick()`; a state that forgets it stops the
  screen for good.
- Route `TOUCH_EVT_SIG` to `kscreen_touch()`.
- Route `DISPLAY_REPAINT_SIG` to `kscreen_repaint()`.
- Route `DISPLAY_PARK_SIG` to `kscreen_park(&s, ((DisplayParkEvt *)e)->seq)`.
- Route `POWER_CRITICAL_SIG` to `kscreen_critical()`.
- One `kscreen` per image: `KODE_PRIO_USER_GUI` holds one AO.

## 4. Layout and the glass

The glass is 410 x 502 with **114 px corners**. Keep content inside:

- side margin `KUI_SCREEN_SIDE` = 32 px;
- first row at `KUI_SCREEN_TOP` = 40 px;
- last row ends at `KUI_SCREEN_BOTTOM` = 40 px;
- full-width rows between y 53 and y 448, 18 px sides.

Check a screen with:

```c
kui_panel_check(kui_glass_kode_dot(), root, on_corner, user);
```

A surface that bleeds off an edge is allowed only if its name starts `bleed_`;
the words on it still may not.

### Flex

```c
lv_obj_t *page = kui_flex_create(screen, LV_FLEX_FLOW_COLUMN, KUI_SPACE_LG, 1U,
                                 LV_FLEX_ALIGN_START, LV_FLEX_ALIGN_CENTER,
                                 LV_FLEX_ALIGN_CENTER);
lv_obj_set_size(page, LV_PCT(100), LV_PCT(100));
lv_obj_set_style_pad_all(page, KUI_SCREEN_SIDE, 0);
lv_obj_set_style_pad_top(page, KUI_SCREEN_TOP, 0);
lv_obj_set_style_pad_bottom(page, KUI_SCREEN_BOTTOM, 0);
```

- `LV_PCT(100)` for full width/height; `LV_SIZE_CONTENT` for content size.
- A flex row with `LV_FLEX_ALIGN_SPACE_BETWEEN` separates a label and a value.
- Leave 8 px around a focus-ringed object.

## 5. `kui` components

| Call | Use |
|---|---|
| `kui_flex_create()` | every layout container |
| `kui_pill_create(parent, title, sub)` | a full-width row, 346 x 80 |
| `kui_cat_pill_create()` | a category tab |
| `kui_sheet_create(parent)` | a full-glass card with header, body and answer |
| `kui_level_create(parent, colour)` | a 0–100 slider |
| `kui_swatch_create(parent, colour)` | a round colour to tap |
| `kui_lamp_create(parent, diameter)` | a disc with a glow |

### The sheet's children

`kui_sheet_create()` builds `root -> card` and these children of `card`:

```text
handle
hdr_disc -> hdr_img, hdr_text
hdr_title, hdr_sub
body
line1, line2, line3
note
code, code_l1, code_l2
actions -> btn -> btn_text
```

- The header is visible; the rest starts hidden.
- `body` is a flex container, not a label. Add your own label or widgets.
- `actions` holds the answer button; show it to offer one action.
- Look children up by path (requires `LV_USE_OBJ_NAME`, which the board sets):

```c
lv_obj_t *title   = lv_obj_get_child_by_name(sheet, "card/hdr_title");
lv_obj_t *body    = lv_obj_get_child_by_name(sheet, "card/body");
lv_obj_t *actions = lv_obj_get_child_by_name(sheet, "card/actions");
lv_obj_t *btn     = lv_obj_get_child_by_name(sheet, "card/actions/btn");
lv_obj_t *btn_txt = lv_obj_get_child_by_name(sheet, "card/actions/btn/btn_text");
```

- Hide the whole sheet with `lv_obj_set_hidden(sheet, true)`; show it with
  `false` and `lv_obj_move_to_index(sheet, -1)` on open.
- A sheet carries one answer button. Use `kui_style_action` for the fill;
  for a destructive action set `KUI_COLOR_DANGER` and ask first.

### Focus and states

- `kui_style_ring` is the cursor: 4 px outline, 4 px outside, Bold Yellow.
- `LV_STATE_CHECKED` rings a pill or swatch.
- `LV_STATE_USER_1` wears `kui_style_pill_off`.
- Pressed states come from the kit; do not hand-roll them.

## 6. Events

```c
static void on_pill(lv_event_t *e)
{
    if (LV_EVENT_CLICKED != lv_event_get_code(e)) { return; }
    uintptr_t index = (uintptr_t)lv_event_get_user_data(e);
    lv_obj_t *pill = (lv_obj_t *)lv_event_get_target(e);
    /* ... */
}

lv_obj_add_event_cb(pill, on_pill, LV_EVENT_CLICKED, (void *)(uintptr_t)i);
```

- `LV_EVENT_CLICKED` for taps; `LV_EVENT_VALUE_CHANGED` for sliders,
  switches and dropdowns; `LV_EVENT_READY` / `LV_EVENT_CANCEL` for keyboards.
- Only a tap acts: a press that travels more than **10 px** must not trigger.
  `kui_gesture` uses a 12 px claim and a 16 px tap radius.
- Do not delete an object inside its own event; use `lv_obj_delete_async()`.
- LVGL runs on the AO thread. A task sends an event to the AO; it never calls
  `lv_*` directly.

## 7. Fonts

- Words: `kui_font_caption`, `body`, `button`, `name`, `title`, `heading`,
  `display_40`, `title_60`.
- Numbers: `kui_font_digits_22/26/28/34/40/60`, `clock` 104, `code` 64,
  `code_80`, `hero_160`.
- **Digits-only faces draw blanks for letters.** `clock`, `code`, `code_80`,
  `hero_160` and `digits_*` are for digits and punctuation only.
- Outfit faces fall back to DM Sans for digits, so a mixed string is fine.
- To add Montserrat, set `CONFIG_LV_FONT_MONTSERRAT_<size>=y` and rebuild.
- Compressed fonts: the board sets two draw units; an app with compressed
  fonts sets `CONFIG_LV_DRAW_SW_DRAW_UNIT_CNT=1` (a board exception) or the
  large letters come out broken.
- Text length: use `LV_LABEL_LONG_MODE_WRAP` or `DOTS`; a long label without
  a long mode overflows.

## 8. Images

- PNGs load with `kode_draw_png()` (simple screen) or `lv_image_set_src()`
  with an `lv_image_dsc_t`.
- The kit's 13 glyphs are 40 x 40 ARGB8888; the 48 line glyphs are A8 and are
  recoloured:

```c
lv_obj_t *icon = lv_image_create(parent);
lv_image_set_src(icon, &kui_glyph_wifi_40);
lv_obj_set_style_image_recolor(icon, KUI_COLOR_TEXT_ON_BG, 0);
lv_obj_set_style_image_recolor_opa(icon, LV_OPA_COVER, 0);
```

- A picture shown by `kscreen_frame_create()` must stay alive while the object
  exists; delete the object before the picture.
- The LVGL image cache lives in PSRAM; large PNGs cost both flash and PSRAM.

## 9. Animations

- `lv_anim_t` for a property animation; `lv_anim_start()`.
- `lv_timer_create()` for periodic work; keep the callback short.
- Kody/Lottie: `kui_kody_create/play/then/react`; requires
  `CONFIG_LV_USE_THORVG`, `_THORVG_INTERNAL` and `_LOTTIE`.
- One player per canvas size; a player refuses an animation for another size.
- No allocation per frame. Build the screen once; update labels and values.
- A one-shot animation hold its last frame; `kui_kody_is_still()` tells you.

## 10. Performance

| Thing | Value |
|---|---|
| Panel refresh | 16.8 ms, 59.4 Hz |
| Direct mode | LVGL draws into the back framebuffer, one flush per frame |
| Partial mode | two 41 KB buffers in PSRAM, one flush per band |
| Turned glass | ~20 fps for a full redraw, faster for smaller changes |
| Draw threads | 2, 32 KB stacks in PSRAM, priority 3 |
| Render tick | at most every `KODE_GUI_TICK_MS` (10 ms) |

- Build compute-heavy apps with `CONFIG_COMPILER_OPTIMIZATION_PERF=y`.
- Avoid `lv_obj_invalidate()` on the whole screen; invalidate the label or
  area that changed.
- A full-screen redraw is expensive; a turned screen is more expensive.
- For a game, draw into a `kscreen_pic_t` and present it with
  `kscreen_present()`; end the present before building a menu.
- Keep the AO step short: no file, network or audio calls in an LVGL event.

## 11. Memory

- LVGL's heap is PSRAM (`kui_mem.c`); it never falls back to internal RAM.
- Delete screens you no longer need with `lv_obj_delete()` (or
  `lv_obj_delete_async()` from an event); `lv_obj_clean()` keeps the object.
- Delete a screen's objects before its images/pictures.
- A widget tree that does not fit returns `NULL`; check it.
- The `ram_budget.txt` line for LVGL is `lv_global lv_init.c 17408`.
- `kscreen` framebuffers and partial buffers are PSRAM; internal RAM is for
  stacks and DMA.

## 12. Common bugs

| Symptom | Cause | Fix |
|---|---|---|
| Screen freezes after one frame | tick handler does not call `kscreen_tick()` | call it, or `Q_SUPER()` to the state that does |
| Nothing appears | built before `kscreen_open()` succeeded | build in the `DISPLAY_STATE_SIG` handler |
| Text blanks | digits-only face used for words | use an Outfit face |
| Sheet is invisible | root left hidden, or `actions` not shown | `lv_obj_set_hidden(root, false)` and `lv_obj_set_hidden(actions, false)` |
| Sheet body empty | `body` is a container, not a label | add a label inside `body` |
| Tap does nothing | object not clickable or covered by a transparent layer | check `LV_OBJ_FLAG_CLICKABLE`, foreground order |
| Crash deleting a screen | deleted inside its own event | `lv_obj_delete_async()` |
| Sheared screen | `lv_display_set_rotation()` used | `kscreen_set_rotation()` |
| Full-screen animation stutters | full invalidate + -Og | invalidate areas, `CONFIG_COMPILER_OPTIMIZATION_PERF=y` |
| Corners clipped | content in the 114 px corner | `kui_glass_inset()` / safe margins |
| Two renderers assert | a second AO at `KODE_PRIO_USER_GUI` | one `kscreen` per image |

## 13. Recipes

### Settings list + sheet

Copy `assets/app_lvgl_ui/`. It has:

- a heading, three pills and a level;
- a hidden `kui_sheet_create()` on the top layer;
- child lookups by path;
- a Close button;
- the critical-battery route.

### Confirm before a destructive action

1. Open a sheet with the question in `hdr_title` / `body`.
2. Set the answer button's text to "Delete".
3. Paint the button `KUI_COLOR_DANGER` and its text `KUI_COLOR_ON_ACCENT`.
4. Only on `LV_EVENT_CLICKED` of that button do the action.
5. Provide a second way out (a "Cancel" pill or Back) that changes nothing.

### Phone keypad

`kui_multitap_*` holds the text rules, not the drawing:

- `kui_multitap_init(&m, KUI_MULTITAP_SSID_MAX)`;
- `kui_multitap_press(&m, key, now_ms)`;
- `kui_multitap_tick(&m, now_ms)`;
- `kui_multitap_text()`, `_len()`, `_pending()`;
- show the pending character plain and the rest as dots;
- `kui_multitap_clear()` zeroes the buffer.

### Game loop

```c
kscreen_pic_t *pic = kscreen_pic_create(272, 332);
/* draw the frame into pic with kscreen_pic_fill/scale/blend or your own code */
kscreen_present(&s, pic, 24, KODE_BLACK);   /* 1.5x, centred */
/* ... next frame ... */
kscreen_present_end(&s);                    /* before a menu or a sheet */
```

- `kscreen_present` takes the glass from LVGL; LVGL shows nothing new until
  `kscreen_present_end()`.
- `sixteenths` is 16 = 1:1; 24 = 1.5x.
- Touch still arrives at the AO; use it for game input.

## 14. UI rules

1. Build with kui; do not invent a second look.
2. Nothing in the R114 corners; rows within y 53–448 and 18 px sides.
3. Only a tap acts; >10 px is a drag.
4. Destructive actions ask, then confirm.
5. Holding BOT always returns to KodeOS.
6. One accent: yellow for action/focus, Kody Blue for connections/selected.
7. Leave 8 px around a ringed object.
8. Text uses a face that holds its characters.


---

# Archivo: references/maintenance.md

# Mantenimiento de la skill / Skill maintenance

[Índice local](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/index.md) · [Directorio oficial](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/official.md) · [Compatibilidad](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/versions.md) · [Historial](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/CHANGELOG.md)

## Codex

[Uso y pruebas / Usage and tests](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/codex.md) · [Configuración / Configuration](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/agents/openai.yaml)

Al cambiar la integración, comprueba la detección de `$kode-dot` desde una
copia extraída del ZIP y valida los dos README. Conserva `agents/openai.yaml`
en ambos archivos de distribución. El Markdown único sirve como consulta.

When updating Codex integration, test discovery of `$kode-dot` from an
extracted ZIP and check both READMEs. Include `agents/openai.yaml` in both
archives. The standalone Markdown is for reference.

## Qué actualizar

| Si cambia… | Revisa primero |
|---|---|
| Pantalla, sensores, alimentación o J3 | [Hardware](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/hardware.md), [API](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/standard-api.md), [pantalla](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/ui-and-display.md) y [recetas](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/recipes.md) |
| SDK, eventos o llamadas asíncronas | [Versiones](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/versions.md), [AO](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/active-objects.md), [kode_sys](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/kode-sys.md) y [C](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/c-for-kode.md) |
| Interfaz o animaciones | [LVGL](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/lvgl-cookbook.md) y [Kody](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/kody-and-assets.md) |
| Módulos externos | [Recetas de módulos](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/module-recipes.md), [SDK de módulos](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/emulator-and-modules.md) y [plantillas](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/assets/README.md) |
| Entorno, consola o emulador | [Instalación](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/project-setup.md), [Arduino](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/arduino.md), [consola](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/console.md), [pruebas](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/testing-and-tools.md) y [diagnóstico](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/troubleshooting.md) |
| Catálogo o tratamiento de datos | [Publicación](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/publishing.md) y [seguridad](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/power-and-security.md) |

## 1. Comprobar sin modificar

Desde la raíz, ejecuta `bash scripts/check-upstream.sh`. El comando compara las versiones
publicadas y el pin de la plantilla con [LAST_VERIFIED](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/LAST_VERIFIED). El comando incluye el
análisis del mapa web. Devuelve 0 si las comprobaciones pasan, 1 si hay
diferencias o fallos de páginas y 2 si no se completa una consulta de versiones
o una comprobación general. Revisa manualmente el texto de B1. Para revisar solo la documentación usa
`bash scripts/check-docs.sh`. Si una fuente aparece como “unavailable”, vuelve
a consultarla antes de marcarla como verificada. Un error 429 requiere esperar.

## 2. Revisar y regenerar

Busca el nombre de la página con `git grep -n 'device/display' -- references`.
Compara el contenido con la etiqueta del SDK que usa el proyecto. Corrige las
guías afectadas antes de aceptar cambios en el registro. Si desaparece una URL,
localiza su sustituta en el mapa y actualiza también los enlaces directos.

Solo cuando cambie la documentación oficial y hayas revisado las diferencias:

```bash
bash scripts/check-docs.sh --update
git diff -- scripts/docs-manifest.tsv
python3 scripts/docs-index.py
git diff -- references/official.md
```

El directorio se genera desde el registro. Los enlaces a repositorios y los
nombres de sección se mantienen en `scripts/docs-index.py`. Las traducciones
se emparejan por ruta. Si falta una página Markdown, comprueba la página HTML
antes de aceptar la pérdida de una huella. Revisa por separado los anclajes.

## 3. Validar y publicar

Actualiza [VERSION](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/VERSION), [CHANGELOG](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/CHANGELOG.md) y los datos
verificados. Para validar necesitas Python 3.8+, PyYAML y Bash.

```bash
bash scripts/validate.sh
bash scripts/package.sh
(cd dist && sha256sum -c SHA256SUMS)
```

Si cambian plantillas o dependencias, ejecuta `bash scripts/ci-build.sh` con
ESP-IDF. El empaquetado reemplaza el directorio dist. Publica desde un commit
limpio con la etiqueta v seguida del contenido de VERSION. Adjunta ZIP, tar.gz,
Markdown y SHA256SUMS. Verifica las descargas y comunica las pruebas pendientes.

## English quick reference

Run `bash scripts/check-upstream.sh` to compare releases and the template pin with
LAST_VERIFIED. Exit 1 flags drift or failed pages. Exit 2 flags incomplete
upstream checks. Review the printed B1 rule manually.
Review changed pages and update the linked guides before accepting a new
baseline. Run the commands in sections 2 and 3 in order. Skip section 2 when
the sitemap and hashes are unchanged. Keep release tags aligned with VERSION.


---

# Archivo: references/module-recipes.md

# Module recipes — Camera, Mesh, Robotics, F\*CK

Source: the module SDK repositories at their published tags —
**kode-camera-sdk v0.1.2**, **kode-mesh-sdk v0.1.1**,
**kode-robotics-sdk v0.1.1**, **kode-fck-sdk v0.2.3** — their public headers,
READMEs and examples. Reviewed 2026-12-15. For install choices, version table,
emulator notes and catalog rule B1, read `references/emulator-and-modules.md`.
Complete projects to copy are `assets/app_camera/`, `assets/app_mesh/`,
`assets/app_robotics/` and `assets/app_fck/`; they use the task layer and
keep all actions behind an explicit button press (receive/passive or
watchdog-guarded demos). The recipes below cover both task and AO layers.

## Shared setup

An app pins `kodediy/kode` at **v0.1.6** once in `main/idf_component.yml`, then
adds one module component. The module components do not pin kode-sdk
themselves. Pick the task or AO layer, pin it at one published tag, add its
component name to `REQUIRES`, and use no `override_path` in your app
manifest.

| Module | Task layer (`*.h`) | AO layer (`*_sys.h`) | Tag |
|---|---|---|---|
| Camera | `kodediy/camera` — `path: components/camera` | `kodediy/camera_sys` — `path: components/camera_sys` | v0.1.2 |
| Mesh | `kodediy/mesh` — `path: components/mesh` | `mesh_sys.h` comes with `kodediy/mesh` | v0.1.1 |
| Robotics | `kodediy/robotics` — `path: components/robotics` | `kodediy/robotics_sys` — `path: components/robotics_sys` | v0.1.1 |
| F\*CK | `kodediy/fck` — `path: components/fck` | `kodediy/fck_sys` — `path: components/fck_sys` | v0.2.3 |

```yaml
# main/idf_component.yml — example: Camera task layer
dependencies:
  kodediy/kode:
    git: https://github.com/kodediy/kode-sdk.git
    path: components/kode
    version: v0.1.6
  kodediy/camera:
    git: https://github.com/kodediy/kode-camera-sdk.git
    path: components/camera
    version: v0.1.2
```

```cmake
# main/CMakeLists.txt
idf_component_register(SRCS "app_main.c" INCLUDE_DIRS "."
                       REQUIRES kode camera)   # camera_sys, mesh, robotics, or fck
```

Copy the module example's top-level `CMakeLists.txt` (it fetches `kbsp`'s
board settings) and its `sdkconfig.defaults`. At minimum the app needs
`CONFIG_KODEOS_RADIO=y` because the Dot's C5 switches J3's 3.3 V supply and
the microSD's supply. The examples also disable Wi-Fi/net when unused because
a Wi-Fi scan can hold the C5 link for tens of seconds; Mesh and F\*CK add
`CONFIG_UART_ISR_IN_IRAM=y` so lent UART pins do not lose bytes during flash
writes.

- **Two layers, one owner.** The task layer blocks and returns `bool` plus
  `*_error()`. The AO layer returns `KODE_OK` for "taken" and delivers an
  answer on a `*_RSP_SIG`; commands have no answer. Never mix a blocking call
  into an AO handler.
- **Subscribe before relying on news.** News signals are posted to AOs that
  called `*_sys_subscribe(me)`; request answers are posted to the asker only
  and are never published. Each SDK reserves its own signal range above
  `MAX_SIG`; the app's own signals start at `MAX_SIG`.
- **No autonomous action.** Finding a module never starts a motor, takes a
  photo or keys a radio; an explicit call (normally after a user action) does.
- **Power/radio links.** The module's 3.3 V comes through the C5. Without
  `CONFIG_KODEOS_RADIO=y` the SDK cannot switch that supply (an image with no
  radio leaves J3 powered).

## Camera — OV5640 on J3

Camera paths are absolute virtual paths (`"/sdcard/photo.jpg"`). `kode.h`'s
file calls name the same card `"sd/..."` (`kode_file_create_folder("sd/photos")`
creates the folder that camera calls see as `"/sdcard/photos"`). A path holds
at most `CAMERA_PATH_MAX` bytes including its NUL terminator (90 characters
plus the terminator). Add the five OV5640
Kconfig lines from `kode-camera-sdk/README.md` (`CONFIG_CAMERA_OV5640=y` and
its DVP/RGB565 format selections), plus `CONFIG_KODEOS_RADIO=y`.

### Task layer: save a photo

```c
#include "kode.h"
#include "camera.h"

KODE_APP_MANIFEST("Camera photo", "tools");

void app_main(void)
{
    kode_init();
    if (!camera_begin())
    {
        kode_print("camera start: %s", camera_error());
        return;
    }
    /* Keep the 5 MP block while PSRAM is still whole. */
    (void)camera_big_photo_memory_reserve();

    if (!camera_wait_present(5000U))
    {
        kode_print("no camera: %s", camera_error());
    }
    else
    {
        /* Mend a save cut by power loss, then take an upright 5 MP JPEG. */
        (void)camera_photo_recover("/sdcard/photo.jpg");
        camera_photo_options_t shot = {
            .resolution = CAMERA_RESOLUTION_5MP,
            .quality = 90U,
            .focus = true,          /* run a focus pass before the shutter */
        };
        if (!camera_photo_save_with_options("/sdcard/photo.jpg", &shot))
        {
            kode_print("photo: %s", camera_error());
        }
    }

    (void)camera_end();
    kode_exit();
}
```

For a JPEG in RAM instead of a file:

```c
camera_photo_t photo;
if (camera_photo_with_options(&shot, &photo))
{
    /* photo.jpeg / photo.length; photo.width, height, quality_applied,
       zoom_applied, degraded say what was actually produced. */
    camera_photo_free(&photo);       /* frees the JPEG and zeroes the struct */
}
```

`camera_photo_options_t` keys: `resolution` `PREVIEW` (800×600), `2MP`
(1616×1208) or `5MP` (2592×1944); optional `width`/`height` crop (both or
neither, never above the resolution's pixels); `fill` (`CAMERA_COVER`,
`CONTAIN`, `STRETCH`); `mirror`; `zoom_x16` (16 = 1×, 256 = 16×, crop only);
`pan_x`/`pan_y` in thousandths; `quality` 1–100 (0 = 90); `focus`; `no_exif`;
`gps` pointer for EXIF. A big photo pauses the preview for a few seconds.
A JPEG that does not fit the 3.1 MB block is re-encoded at lower quality and
reported with `quality_applied`/`degraded`.

### Task layer: video with sound

```c
uint32_t mended = 0U;
(void)camera_video_repair("/sdcard", &mended);   /* close clips cut by power loss */

camera_video_options_t opts = {
    .quality = 70U,
    .audio = true,
    .max_ms = 30000U,          /* 0 = 60 s default; KODE_FOREVER for no limit */
    .audio_delay_ms = 0,       /* measure with the clap test */
    .fps = 0U,                 /* 0 = lowest grid losing no sensor frame: 15 */
};
if (camera_video_start("/sdcard/clip.mov", &opts))
{
    kode_delay(1000U);
    camera_video_info_t info;
    camera_video_info(&info);          /* recording, frames, dropped, bytes, ... */
    (void)camera_video_zoom(32U);      /* 32 = 2x; apply to next frame */
    (void)camera_video_stop();         /* waits up to 10 s for the last write */
}
```

The movie is QuickTime/MJPEG plus PCM audio. `fps` must be 1–30 and a
divisor of 48000 (1, 2, 3, 4, 5, 6, 8, 10, 12, 15, 16, 20, 24, 25, 30);
the sensor gives 14.3 distinct frames/s, so 15 repeats about one slot in
twenty and a lower value skips frames. Sound is recorded in 0.5 s pieces;
gaps are filled with silence and counted in `silence_ms`. `camera_video_stop`
and `camera_end` take time to close the file. The folder must exist.

### Task layer: autofocus and touch-to-focus

```c
/* Default is CAMERA_FOCUS_AUTO: one sweep at start and on scene changes. */
(void)camera_focus_mode(CAMERA_FOCUS_MANUAL);
if (!camera_focus_at(200U)) {          /* lens 0 far .. 1023 near, rest 21 */
    kode_print("focus: %s", camera_error());
}
bool focused = camera_focus(1500U);    /* pass on the current window */
/* Or one point in the upright 800 x 600 frame: */
bool point_focused = camera_focus_point(400U, 300U, 1500U);
camera_focus_info_t fi;
camera_focus_info(&fi);                /* mode, engine, searching, focused, lens, why */

/* For a touch on a fitted preview, map glass to frame first. */
camera_fit_options_t fit = { .width = 410U, .height = 502U, .fill = CAMERA_COVER };
uint16_t fx = 0U, fy = 0U;
if (camera_fit_point(&fit, touch_x, touch_y, &fx, &fy))
{
    (void)camera_focus_point(fx, fy, 1500U);
}
```

`camera_focus()`/`camera_focus_point()` return `true` when the pass ended,
but the result is in `camera_focus_info_t.focused`. A flat scene may find no
focus. The optional OV5640 focus microcontroller firmware (4077 bytes,
separate licence) is not required; the default contrast autofocus is in the
SDK. `CAMERA_FOCUS_CENTRE` is the centre sentinel for `camera_focus_point`.

### AO layer: camera without blocking

Start in `app_main`:

```c
kode_init();
if (KODE_OK != camera_sys_begin())
{
    KLOG_E(TAG, "camera did not start");
}
/* Then construct and start the app AO. */
```

In the AO initial transition subscribe to the news
(`camera_sys_subscribe(&me->super)`), subscribe to buttons if needed, and
size the queue for the doors you use: `CAMERA_SYS_DOORS` is 13, plus room for
news and own events (the photo example uses `CAMERA_SYS_DOORS + news + own`).
Then handle requests and answers:

```c
case CAMERA_MODULE_FOUND_SIG:
    /* news: value 1 upright, 2 turned; camera_sys_is_present() is true */
    break;

case BUTTON_EVT_SIG: {
    ButtonEvt const *be = (ButtonEvt const *)e;
    if (be->pressed && (KODE_SYS_BUTTON_TOP == (uint32_t)be->id) && camera_sys_is_present())
    {
        /* Door "recover" is released before its answer is posted, so the
           answer handler may immediately open door "save". */
        (void)camera_sys_photo_recover(&me->super, "/sdcard/photo.jpg");
    }
    break;
}

case CAMERA_PHOTO_RECOVER_RSP_SIG: {
    camera_sys_answer_t const *a = Q_EVT_CAST(camera_sys_answer_t);
    if (KODE_OK == a->rc)
    {
        static camera_photo_options_t const shot = {
            .resolution = CAMERA_RESOLUTION_5MP, .quality = 90U, .focus = true,
        };
        (void)camera_sys_photo_save(&me->super, "/sdcard/photo.jpg", &shot);
    }
    else
    {
        KLOG_W(TAG, "recover: %s", a->why);
    }
    break;
}

case CAMERA_PHOTO_SAVE_RSP_SIG: {
    camera_sys_answer_t const *a = Q_EVT_CAST(camera_sys_answer_t);
    if (KODE_OK == a->rc) { KLOG_I(TAG, "photo saved"); }
    else { KLOG_W(TAG, "save: %s", a->why); }
    break;
}

case CAMERA_PHOTO_RSP_SIG: {
    /* In-memory photo: answer is camera_sys_photo_answer_t. */
    camera_sys_photo_answer_t const *a = Q_EVT_CAST(camera_sys_photo_answer_t);
    if (KODE_OK == a->rc)
    {
        /* use a->photo.jpeg / a->photo.length, then: */
        camera_photo_t copy = a->photo;
        camera_sys_photo_free(&copy);
    }
    break;
}

case CAMERA_VIDEO_START_RSP_SIG: {
    camera_sys_answer_t const *a = Q_EVT_CAST(camera_sys_answer_t);
    if (KODE_OK == a->rc) { KLOG_I(TAG, "recording"); }
    break;
}
case CAMERA_VIDEO_ENDED_SIG:
    /* news: value 0 stopped or reached length, else a kode_status_t;
       read camera_sys_video_info() for final numbers */
    break;

case CAMERA_FOCUS_RSP_SIG: {
    /* answer to camera_sys_focus() / _focus_point(): */
    camera_sys_focus_answer_t const *a = Q_EVT_CAST(camera_sys_focus_answer_t);
    KLOG_I(TAG, "focus rc=%d focused=%d", (int)a->rc, (int)a->focused);
    break;
}
```

AO-layer summary for Camera:

| Kind | Calls |
|---|---|
| Requests | `camera_sys_photo` (`CAMERA_PHOTO_RSP_SIG`, `camera_sys_photo_answer_t`), `_photo_save` (`CAMERA_PHOTO_SAVE_RSP_SIG`, `camera_sys_answer_t`), `_photo_recover` (`CAMERA_PHOTO_RECOVER_RSP_SIG`), `_get` (`CAMERA_GET_RSP_SIG`, `camera_sys_value_answer_t`), `_sensor_info` (`CAMERA_SENSOR_RSP_SIG`, `camera_sys_sensor_answer_t`), `_register_read` (`CAMERA_REGISTER_RSP_SIG`, value), `_focus`/`_focus_point` (`CAMERA_FOCUS_RSP_SIG`, `camera_sys_focus_answer_t`), `_video_start` (`CAMERA_VIDEO_START_RSP_SIG`), `_video_stop` (`CAMERA_VIDEO_STOP_RSP_SIG`), `_video_repair` (`CAMERA_VIDEO_REPAIR_RSP_SIG`, value = count), `_big_photo_memory` (`CAMERA_MEMORY_RSP_SIG`), focus firmware/lab requests. All answers carry `rc` and `why` (`const char *`); free any JPEG with `camera_sys_photo_free()`. |
| Commands | `camera_sys_standby(on)`, `_set(s, value)`, `_settings_reset()`, `_focus_mode(mode)`, `_focus_at(lens)`, `_video_zoom(zoom_x16)`. |
| Immediates | `camera_sys_is_present()`, `_status_read(&st)`, `_focus_info(&fi)`, `_video_info(&vi)`, `_setting_info(s, &si)`, `_status_text(rc)`, `_state_name(state)`, `_frame_take(&f)` + `_frame_give(&f)`, `_fit`/`_fit_with_options`/`_fit_point`/`_pixel`. `camera_sys_frame_take` never waits: use it in a render timer, fit to the LVGL canvas, then give the frame back. |
| News | `CAMERA_MODULE_FOUND_SIG`, `_MODULE_LOST_SIG`, `_WRONG_MODULE_SIG`, `_FOCUS_DONE_SIG`, `_VIDEO_ENDED_SIG`, `_MEMORY_EXHAUSTED_SIG`, `_AUDIO_LOST_SIG`, `_SETTING_LOST_SIG`, `_SETTING_RESTORED_SIG`, `_PHOTO_TAKEN_SIG` (`camera_sys_news_t { value }`). |

Settings: `camera_set/get/setting_info` expose 23 `camera_setting_t` values
(use `CAMERA_SETTING_COUNT` and `camera_setting_info()` for a menu's name,
range and default). Defaults include `CAMERA_VIVID=1` and white balance
`NEUTRAL`. Settings survive `camera_end`/re-`begin` until
`camera_settings_reset()`. Turning off `CAMERA_LENS_CORRECTION`,
`CAMERA_PIXEL_CORRECTION` and `CAMERA_GAMMA` together may restart the
camera; the SDK restores kept settings when it returns.

Camera validation note for v0.1.2: `module`, `photo` and `settings` have run
on a module; `viewer`, `video` and `console_actions`, a v1.1 module, plus the
movie audio offset against picture, had not run on a module with this version
when reviewed.

## Mesh — LR2021 LoRa (868 MHz / 2.4 GHz) + GNSS

Add `CONFIG_KODEOS_RADIO=y` and `CONFIG_UART_ISR_IN_IRAM=y`. Use an antenna
or 50 Ω load on the SMA of every band used for transmitting: sub-GHz is J501
(868 MHz), 2.4 GHz is J502. The SDK enforces the 868 MHz 1 % duty budget and
caps power to the region's limit; asking beyond it is held down, not
exceeded. Until the app calls `mesh_radio_antennas_confirm(true)` every
transmit is held to the safe power; the app should give that confirmation
only after the person confirms the antenna/load. Transmitting is the app's
legal responsibility: 868 MHz is a European band and local rules vary.
`mesh.h` task layer and `mesh_sys.h` AO layer share one owner, `AO_Mesh`.

### Task layer: receive LoRa packets (no transmit)

```c
#include "kode.h"
#include "mesh.h"

KODE_APP_MANIFEST("Mesh receive", "tools");

void app_main(void)
{
    kode_init();
    if (!mesh_begin())
    {
        kode_print("mesh start: %s", mesh_error());
        return;
    }
    while (!mesh_wait_present(5000U))
    {
        kode_print("no Mesh on J3 yet: %s", mesh_error());
    }

    /* 868.3 MHz, SF9, region power cap; receiver stays off until asked. */
    if (!mesh_radio_begin(MESH_BAND_SUB_GHZ, 9U, MESH_REGION_SUB_GHZ_DBM_X10))
    {
        kode_print("radio: %s", mesh_error());
    }
    else if (!mesh_radio_receive(true))
    {
        kode_print("receive: %s", mesh_error());
    }
    else
    {
        for (;;)
        {
            mesh_packet_t rx;
            if (mesh_radio_read(&rx))
            {
                kode_print("packet %u B  RSSI %.0f  SNR %.1f  CRC %s",
                           (unsigned)rx.length, (double)rx.rssi_dbm,
                           (double)rx.snr_db, rx.crc_valid ? "ok" : "bad/none");
            }
            kode_delay(20U);
        }
    }

    (void)mesh_end();
    kode_exit();
}
```

`mesh_radio_read()` copies the oldest queued packet; the `packet_received`
event (or `MESH_PACKET_RECEIVED_SIG` in an AO) only announces that one is
waiting. `MESH_PAYLOAD_MAX` is 255 bytes. `mesh_radio_begin()` blocks under a
second to calibrate; `mesh_radio_receive(true)` turns on continuous receive.
For whole custom LoRa settings: `mesh_radio_config_default(band, &cfg)`,
edit `frequency_hz`, `bandwidth_hz`, `spreading_factor` (5–12; 7–12 unless
`CONFIG_MESH_LAB`), `coding_rate`, `preamble`, `sync_word`, `power_dbm_x10`,
then `mesh_radio_configure(&cfg)`; `mesh_radio_calibrate(freqs, count)` keeps
up to `MESH_CALIBRATIONS_MAX` (3) frequencies and `mesh_radio_retune(&cfg)`
retunes among them quickly. `mesh_radio_standby()` stops activity but keeps
the setting; `mesh_radio_end()` sleeps the chip and forgets the setting.
`mesh_radio_channel_busy(&busy)` and `mesh_radio_cad(symbols, fast,
&detected)` / `mesh_radio_cad_receive(...)` inspect the channel before
talking. `mesh_radio_test()` is lab-build only (`CONFIG_MESH_LAB`).

### Task layer: transmit one packet (only on a user action)

```c
/* Call only after the person confirms an antenna or 50 ohm load is on J501,
   and only from a task (never an AO step). */
if (!mesh_radio_antennas_confirm(true))
{
    kode_print("antennas: %s", mesh_error());
}
else
{
    uint32_t wait_ms = mesh_radio_send_wait_ms();
    if (wait_ms > 0U)
    {
        kode_print("duty budget busy for %lu ms more", (unsigned long)wait_ms);
    }
    else
    {
        static uint8_t const payload[] = "hello from Kode";
        bool ok = mesh_radio_send(payload, (uint8_t)(sizeof(payload) - 1U));
        kode_print("send: %s", ok ? "gone" : mesh_error());
    }
}
```

`mesh_radio_send()` blocks until the packet is gone (up to ~10 s on the
longest setting). A second send while one is on air is refused. `send_wait_ms`
is 0 when the 868 MHz duty budget has room, and always 0 on
`MESH_BAND_2_4_GHZ`. Do not transmit on a duty refusal; wait the reported
time and ask again. `mesh_radio_send_preamble()` sends with a custom preamble;
`mesh_radio_listen(ms)` (1–1000 ms) listens for one packet without
continuous receive.

### Task layer: GNSS fix

```c
if (!mesh_gnss_begin())
{
    kode_print("gnss: %s", mesh_error());
}
else
{
    for (;;)
    {
        mesh_status_t st;
        mesh_gnss_fix_t fix;
        if (mesh_status(&st))
        {
            kode_print("gnss: %s, %lu sentences, %lu baud, %u sats",
                       st.gnss_talking ? "talking" : "silent",
                       (unsigned long)st.gnss_sentences,
                       (unsigned long)st.gnss_baud,
                       (unsigned)st.fix.satellites_in_view);
            /* st.fix.valid, latitude_deg, longitude_deg, altitude_m,
               horizontal_dilution, speed_knots, age_ms. */
        }
        if (mesh_gnss_fix(&fix))
        {
            /* Valid fix: use fix.latitude_deg / longitude_deg; do not log
               a person's position unnecessarily. */
        }
        kode_delay(2000U);
    }
}
```

`mesh_gnss_fix(&fix)` returns `true` only for a valid fix and `false` when
the receiver is off, none yet, or argument NULL; `mesh_status()` exposes the
latest fix regardless (`st.fix.valid`, `st.gnss_on`, `st.gnss_talking`,
`st.gnss_baud`, `st.pps_high`). `mesh_gnss_end()` sends the receiver's sleep
command and forgets the fix; `mesh_gnss_reset()` restarts it (losing the fix
until a new one); `mesh_gnss_pps()` reads the 1PPS line. The receiver draws
about 17.5 mA while on. The I2C pair can be lent to the app with
`mesh_i2c_lend(&scl_gpio, &sda_gpio)` and returned with `mesh_i2c_return()`;
the stock GNSS firmware drives SDA push-pull, so sharing that bus deliberately
is risky.

### AO layer: non-blocking Mesh

Use `mesh_sys.h` (include `kode_sys.h` indirectly). Subscribe before or right
after `mesh_sys_begin()`; queue 16 slots is enough for one request in flight
plus a timer, buttons and news (as in the SDK examples). Requests and answers:

| Request | Answer signal | Answer type / fields |
|---|---|---|
| `mesh_sys_radio_begin(me, band, sf, power_x10)` | `MESH_RADIO_BEGIN_RSP_SIG` | `mesh_sys_answer_t { rc, why }` |
| `mesh_sys_radio_configure(me, &cfg)` / `_retune` / `_calibrate` / `_end` | `MESH_RADIO_*_RSP_SIG` | `mesh_sys_answer_t { rc, why }` |
| `mesh_sys_radio_send(me, data, len)` / `_send_preamble` | `MESH_RADIO_SEND_RSP_SIG` / `_SEND_PREAMBLE_RSP_SIG` | `mesh_sys_send_answer_t { rc, why, airtime_ms, wait_ms }` |
| `mesh_sys_radio_cad(me, symbols, fast)` / `_cad_receive` | `MESH_RADIO_CAD_RSP_SIG` / `_CAD_RECEIVE_RSP_SIG` | `mesh_sys_cad_answer_t { rc, why, detected }` |
| `mesh_sys_radio_test(me, mode, ms)` | `MESH_RADIO_TEST_RSP_SIG` | `mesh_sys_answer_t`; lab builds only |
| `mesh_sys_gnss_begin/end/reset(me)` | `MESH_GNSS_*_RSP_SIG` | `mesh_sys_answer_t { rc, why }` |
| `mesh_sys_i2c_lend(me)` | `MESH_I2C_LEND_RSP_SIG` | `mesh_sys_i2c_answer_t { rc, why, scl_gpio, sda_gpio }` |
| `mesh_sys_i2c_return(me)` | `MESH_I2C_RETURN_RSP_SIG` | `mesh_sys_answer_t` |

Commands: `mesh_sys_radio_receive(on)`, `mesh_sys_radio_listen(ms)`,
`mesh_sys_radio_standby()`, `mesh_sys_stop()`, `mesh_sys_radio_antennas_confirm(fitted)`.
Immediates: `mesh_sys_is_present()`, `mesh_sys_status_read(&st)`,
`mesh_sys_radio_read(&pkt)`, `mesh_sys_radio_rssi(&dbm)`,
`mesh_sys_radio_channel_busy(&busy)`, `mesh_sys_radio_send_wait_ms()`,
`mesh_sys_radio_config_default(band, &cfg)`, `mesh_sys_gnss_fix(&fix)`,
`mesh_sys_gnss_pps()`, `mesh_sys_why_text(why)`. News signals:
`MESH_MODULE_FOUND_SIG`, `_MODULE_LOST_SIG`, `_WRONG_MODULE_SIG`,
`_SETTING_LOST_SIG`, `_SETTING_RESTORED_SIG`, `_PACKET_RECEIVED_SIG`,
`_LISTEN_ENDED_SIG`, `_RADIO_FAILED_SIG`, `_TEST_ENDED_SIG`,
`_PREAMBLE_DETECTED_SIG`, `_HEADER_RECEIVED_SIG`, `_HEADER_FAILED_SIG`
(`mesh_sys_news_t { value }`).

```c
/* Inside the AO state switch */
case MESH_MODULE_FOUND_SIG:
    (void)mesh_sys_radio_begin(&me->super, MESH_BAND_SUB_GHZ, 9U,
                               MESH_REGION_SUB_GHZ_DBM_X10);
    return Q_TRAN(&App_setting_up);

case MESH_RADIO_BEGIN_RSP_SIG: {
    mesh_sys_answer_t const *a = Q_EVT_CAST(mesh_sys_answer_t);
    if (KODE_OK == a->rc)
    {
        (void)mesh_sys_radio_receive(true);     /* command, no answer */
    }
    else
    {
        KLOG_W(TAG, "radio: %s", mesh_sys_why_text(a->why));
    }
    return Q_HANDLED();
}

case MESH_PACKET_RECEIVED_SIG:
    while (KODE_OK == mesh_sys_radio_read(&me->packet))
    {
        /* me->packet.length, data, crc_valid, rssi_dbm, snr_db */
    }
    return Q_HANDLED();

case MESH_RADIO_SEND_RSP_SIG: {
    mesh_sys_send_answer_t const *a = Q_EVT_CAST(mesh_sys_send_answer_t);
    if (MESH_WHY_DUTY == a->why)
    {
        /* retry after a->wait_ms; do not send immediately */
    }
    else if (KODE_OK == a->rc)
    {
        KLOG_I(TAG, "airtime %lu ms", (unsigned long)a->airtime_ms);
    }
    return Q_HANDLED();
}
```

`mesh_sys_radio_send()` copies the payload before returning; its answer
arrives when the packet is gone, so a send occupies its door for the airtime.
A 2.4 GHz band uses `MESH_BAND_2_4_GHZ` and J502; the 868 MHz duty wait is 0
there. `mesh_sys_stop()` drops pending setup/send work;
`mesh_sys_radio_standby()` is also a command and has no answer, so use a
send's answer or poll `mesh_sys_status_read().sending/arriving/cad_running/testing`
to confirm silence. In the AO layer `mesh_sys_radio_receive()` is a command;
do not call the blocking task-layer `mesh_radio_receive()` from an AO.

Mesh validation note for v0.1.1: the module was found, radio begun, both
bands received and GNSS NMEA streamed on a module; **transmitting has not
been run on a module with this version**.

## Robotics — AT8833 motors, stepper, servo, outputs, I2C

Add `CONFIG_KODEOS_RADIO=y`; copy the example's sdkconfig (and optionally
`CONFIG_KODEOS_SCREENSHOT=n` for a headless app). The SDK never turns on the
battery's 5 V boost (0.5 A): run moving loads from a USB-C charger (5 V, 3 A).
One micro servo may sit on J402 (SG90 class); its first commanded angle is a
jump because a servo starts limp. The two bridges give two DC motors, or a
bipolar stepper (one coil per bridge), or four switched/PWM outputs; the
outputs share each bridge's ~400 mA limit. Use only the module's own +5 V for
output loads. Nothing moves until the app asks, and every app that can move
something should set a watchdog.

### Task layer: motors and watchdog

```c
#include "kode.h"
#include "robotics.h"

KODE_APP_MANIFEST("Robotics motors", "tools");

void app_main(void)
{
    /* robotics_begin() calls kode_init() itself; makes the owner and J3 supply. */
    if (!robotics_begin())
    {
        kode_print("robotics: %s", robotics_error());
        return;
    }
    (void)robotics_watchdog_set(5000U);      /* all off after 5 s of silence */
    while (!robotics_wait_present(5000U))
    {
        kode_print("no Robotics on J3 yet: %s", robotics_error());
    }

    /* Wait for an explicit user action; nothing moves before this. */
    (void)kode_button_was_pressed("top");
    while (!kode_button_was_pressed("top"))
    {
        (void)robotics_watchdog_set(5000U);
        kode_delay(50U);
    }

    if (robotics_motor_drive(ROBOTICS_MOTOR_A, 60))
    {
        /* A long delay needs feeding: kode_delay alone does not feed it. */
        for (uint32_t t = 0U; t < 3000U; t += 200U)
        {
            (void)robotics_watchdog_set(5000U);
            kode_delay(200U);
        }
        (void)robotics_motor_brake(ROBOTICS_MOTOR_A);
    }
    else
    {
        kode_print("motor: %s", robotics_error());
    }

    (void)robotics_stop();          /* coast motors, coils off, servo limp, watchdog rests */
    (void)robotics_end();
    kode_exit();
}
```

Motor calls return once the owner has taken the request (usually a short
wait for the verdict), not when the ramp finishes. `robotics_motor_drive()`
takes `-100..100`; changing direction ramps down, pauses braked and ramps up
again. `robotics_motor_brake()` stops immediately, `robotics_motor_coast()`
ramps to 0. `robotics_motor_tone(motor, hz, ms)` plays a tone on a winding
while both motors are still (100–10000 Hz, ≤10 s); a drive/brake/stop ends
it. Ramp default 500 ms (`robotics_motor_set_ramp`), decay fast/slow
(`_set_decay`), speed ceiling 1–100 % (`_set_limit`), start kick
(`_set_kick`). `robotics_stop()` is the safety call that stops everything and
puts the watchdog to rest; `robotics_fault_clear()` clears a latched fault
(if the short remains, the next drive trips it again). Faults arrive as
`ROBOTICS_EVENT_FAULT_TRIPPED` / `ROBOTICS_FAULT_TRIPPED_SIG`.

### Task layer: stepper, servo, outputs

```c
/* Stepper: coils on MOTOR A/B; half-step default = 400 half-steps/turn
   for a 1.8-degree motor, max 4000 steps/s. */
static const robotics_stepper_config_t step_cfg = ROBOTICS_STEPPER_DEFAULT;
if (robotics_stepper_begin(&step_cfg))
{
    (void)robotics_stepper_move(400, 1000U);      /* taken; returns before end */
    (void)robotics_stepper_wait(5000U);            /* block until still */
    if (robotics_stepper_run(1200))
    {
        kode_delay(500U);                          /* feed watchdog as needed */
        (void)robotics_stepper_stop();             /* ramp stop */
        (void)robotics_stepper_wait(2000U);
    }
    (void)robotics_stepper_reset_position();
    (void)robotics_stepper_release();              /* coils off, free shaft */
    (void)robotics_stepper_end();                  /* bridge back to motors */
}

/* Servo on J402 (ROBOTICS_SERVO_1): 0..180 degrees or 300..2700 us. */
(void)robotics_servo_set_speed(ROBOTICS_SERVO_1, 90U);
(void)robotics_servo_angle(ROBOTICS_SERVO_1, 90U);
(void)robotics_servo_pulse(ROBOTICS_SERVO_1, 1500U);
(void)robotics_servo_release(ROBOTICS_SERVO_1);   /* limp */

/* Four outputs (ROBOTICS_OUTPUT_1..4): take the bridge from the motors first. */
if (robotics_outputs_begin())
{
    (void)robotics_output_set(ROBOTICS_OUTPUT_1, 50U);
    (void)robotics_output_set(ROBOTICS_OUTPUT_2, 0U);
    (void)robotics_outputs_end();                   /* all off, bridge back */
}
```

While a motor is driven or braked the bridge is not available for the
stepper or outputs; coast/stop first. `robotics_stepper_move(steps, speed)`
and `_move_to(position, speed)` return when taken; wait with
`robotics_stepper_wait(ms)` or the `stepper_done` event/`ROBOTICS_STEPPER_DONE_SIG`.
`_halt()` stops on the step without a ramp; `_release()` turns coils off;
`_get_position()` returns the current step count. The stepper's settings
include `mode` (`ROBOTICS_STEP_HALF`, `_FULL`, `_MICRO`), acceleration, start
speed, `hold_ms` (`ROBOTICS_HOLD_FOREVER` keeps coils on after stop) and
`micro_pct`. `robotics_servo_set_range(servo, us_at_0, us_at_180)` changes
endpoints (300–2700 µs, not equal); `robotics_servo_release()` makes it limp.
Calling `robotics_stop()` also clears the stepper/outputs mode when the
module returns.

### I2C pair and holes on J3

`robotics_i2c_scan()` returns the 7-bit addresses found on the module's pair.
`robotics_i2c_lend(&scl_gpio, &sda_gpio)` makes the pair the app's for a bus
on `robotics_status_t.i2c_port` (booked controller); create the ESP-IDF bus
on that port, delete it before `robotics_i2c_return()`. The module's free
holes are `ROBOTICS_BSP_POSITION_J403_2` and `J404_2..5`; on kode-sdk
v0.1.6 `robotics_header_position(position)` returns the printed IO number
for `kode_pin_*`/`kode_sys_exp_*`.

### AO layer: Robotics without blocking

Use `robotics_sys.h` after `kode_init()`. In the AO initial transition call
`robotics_sys_begin()` (owner starts, supply asked on) and
`robotics_sys_subscribe(&me->super)` to receive the `ROBOTICS_*_SIG` news;
queue `KQP_AO_QUEUE_LEN` (16) is enough for the commands plus a request in
flight, a timer and news. Commands (`robotics_sys_motor_drive`, `_brake`,
`_coast`, `_motor_tone`, `_servo_angle`, `_servo_pulse`, `_servo_release`,
`_output_set`, `_stepper_run/move/move_to/stop/halt/release`,
`_watchdog_set`, `_stop`, `_fault_clear`) return `KODE_OK` when posted;
`KODE_DENIED` means bad argument, no module, wrong bridge, fault, or begin
not run. Requests need an answer:

| Request (`me` first) | Answer signal | Answer type / fields |
|---|---|---|
| `robotics_sys_stepper_begin(me, &cfg or NULL)` | `ROBOTICS_STEPPER_BEGIN_RSP_SIG` | `robotics_sys_answer_t { rc, why }` |
| `robotics_sys_stepper_end(me)` | `ROBOTICS_STEPPER_END_RSP_SIG` | `robotics_sys_answer_t` |
| `robotics_sys_stepper_reset_position(me)` | `ROBOTICS_STEPPER_RESET_POSITION_RSP_SIG` | `robotics_sys_answer_t` |
| `robotics_sys_outputs_begin(me)` / `_outputs_end(me)` | `ROBOTICS_OUTPUTS_BEGIN_RSP_SIG` / `_END_RSP_SIG` | `robotics_sys_answer_t` |
| `robotics_sys_i2c_lend(me)` | `ROBOTICS_I2C_LEND_RSP_SIG` | `robotics_sys_lend_answer_t { rc, why, scl_gpio, sda_gpio }` |
| `robotics_sys_i2c_scan(me)` | `ROBOTICS_I2C_SCAN_RSP_SIG` | `robotics_sys_scan_answer_t { rc, why, count, found[4] }`; helpers `robotics_sys_scan_has/list` |
| `robotics_sys_i2c_return(me)` | `ROBOTICS_I2C_RETURN_RSP_SIG` | `robotics_sys_answer_t` |

Immediates: `robotics_sys_is_present()`, `_status_read(&st)`,
`_stepper_get_position(&pos)`, `_header_position(pos)`, `_why_text(why)`,
`_subscribe(me)` / `_unsubscribe(me)`. News signals:
`ROBOTICS_MODULE_FOUND_SIG`, `_MODULE_LOST_SIG`, `_WRONG_MODULE_SIG`,
`_SETTING_LOST_SIG`, `_SETTING_RESTORED_SIG`, `_FAULT_TRIPPED_SIG`,
`_STEPPER_DONE_SIG`, `_WATCHDOG_EXPIRED_SIG` (`robotics_sys_news_t`).
Answers use `robotics_sys_why_text(a->why)`.

```c
case ROBOTICS_MODULE_FOUND_SIG:
    (void)robotics_sys_watchdog_set(5000U);   /* command */
    /* A user press may now drive; still nothing moves on its own. */
    break;

case ROBOTICS_STEPPER_BEGIN_RSP_SIG: {
    robotics_sys_answer_t const *a = Q_EVT_CAST(robotics_sys_answer_t);
    if (KODE_OK == a->rc)
    {
        (void)robotics_sys_stepper_move(400, 1000U);
    }
    else
    {
        KLOG_W(TAG, "stepper: %s", robotics_sys_why_text(a->why));
    }
    break;
}
case ROBOTICS_STEPPER_DONE_SIG:
    /* move finished; read robotics_sys_stepper_get_position(&pos) */
    break;
```

In an AO the stepper move ends with `ROBOTICS_STEPPER_DONE_SIG` instead of
`robotics_stepper_wait()`; servo/output/motor moves are commands whose
progress is read by `robotics_sys_status_read()`; the watchdog must be fed
with a periodic command/timer (`robotics_sys_watchdog_set()`), and
`robotics_sys_watchdog_set()` does not run in the background. `robotics_sys_stop()`
is available as a command for the app's stop button.

Robotics validation note for v0.1.1: the SDK builds for ESP32-P4 and passes
host tests, but **has not been run on a module yet**. First test with nothing
attached that can be damaged, especially the stepper, the four outputs and
the fault latch.

## F\*CK — C5 Wi-Fi/BLE, nRF 2.4 GHz, CC1101 sub-GHz, GNSS

Add `CONFIG_KODEOS_RADIO=y` and `CONFIG_UART_ISR_IN_IRAM=y`. The module
carries four radios with different jobs: **ESP32-C5** (Wi-Fi 2.4/5 GHz, BLE
and the GNSS relay), **nRF54L15** (2.4 GHz spectrum/sniff/ping/echo),
**CC1101** (sub-GHz 300–348, 387–464, 779–928 MHz) and the GNSS receiver.
`fck_begin()` takes J3 and asks its supply on; `fck_firmware(chip, &fw)` tells
what each chip runs (`fck.h` typed calls require a compatible firmware; check
`fw.compatible`, or use `fck_command()` for the firmware's own lines).
Nothing transmits unless asked. **The SDK does not enforce country limits**:
you choose frequencies, power and air time within local law. For sub-GHz
transmits, use an antenna or 50 Ω load on the right connector and only a
remote you own; rolling codes (KeeLoq, Somfy) are read-only and refused for
transmission. GNSS running takes the module's I2C bus out of reach after
about 0.42 s, so reset/power of the nRF and sub-GHz calls on 315/868/915 MHz
that need that bus fail until `fck_gnss_end()`; Wi-Fi/BLE scans still run and
the GNSS relay continues between their lines.

### Task layer: passive Wi-Fi channel survey and BLE scan

```c
#include "kode.h"
#include "fck.h"

KODE_APP_MANIFEST("F*CK survey", "tools");

static fck_wifi_channel_t s_channels[FCK_WIFI_CHANNEL_2G_MAX];
static fck_ble_device_t   s_devices[FCK_BLE_DEVICE_MAX];

void app_main(void)
{
    kode_init();
    if (!fck_begin())
    {
        kode_print("fck start: %s", fck_error());
        return;
    }
    while (!fck_wait_present(5000U))
    {
        kode_print("no F*CK on J3 yet: %s", fck_error());
    }

    size_t n = 0U;
    if (fck_wifi_channels(FCK_BAND_2G, 200U, s_channels,
                          sizeof(s_channels) / sizeof(s_channels[0]), &n))
    {
        for (size_t i = 0U; i < n; ++i)
        {
            /* counts only; avoid logging names/addresses of others */
            kode_print("ch %u: %lu frames", (unsigned)s_channels[i].channel,
                       (unsigned long)s_channels[i].frames);
        }
    }

    size_t devices = 0U;
    if (fck_ble_scan(5U, s_devices,
                     sizeof(s_devices) / sizeof(s_devices[0]), &devices))
    {
        kode_print("BLE advertisers: %u", (unsigned)devices);
    }

    (void)fck_end();
    kode_exit();
}
```

`fck_wifi_channels()` and `fck_ble_scan()` only listen (`fck_wifi_scan()`
actively sends probe requests and is a separate call: do not use it when the
app should not transmit). Both scans run one after another: the C5 has one
radio. `fck_wifi_scan(band, out, cap, &n)` returns strongest networks
(≤`FCK_WIFI_NETWORK_MAX` 64) and handles `FCK_BAND_2G`, `FCK_BAND_5G`,
`FCK_BAND_ALL`; `fck_wifi_channels()` needs `cap` at least the band's channel
count (`FCK_WIFI_CHANNEL_2G_MAX` = 13, `_5G_MAX` = 25 or `_MAX` = 38) and
`dwell_ms` 20–5000. `fck_ble_scan()` blocks 1–60 s (the first scan has ~2 s
extra to start the C5 BLE stack) and is passive (no scan requests, so names
carried only in scan responses are missing). Use the pure helpers
`fck_ble_manufacturer_data()`, `fck_ble_service_data()`,
`fck_ble_services()` and `fck_ble_appearance()` to decode advertisement
fields without radio access. Large result arrays belong in static/PSRAM, not
on a task stack. `fck_cancel()` ends any long scan/wait/send; `fck_end()`
puts the module down.

### Task layer: nRF 2.4 GHz spectrum and sniffer

```c
static int8_t s_levels[84];                     /* 2400..2483 MHz, 1 MHz steps */
static fck_radio_frame_t s_frames[16];

size_t levels = 0U;
if (fck_radio_spectrum(2400U, 2483U, 200U, 4U,
                       s_levels, sizeof(s_levels) / sizeof(s_levels[0]), &levels))
{
    /* s_levels[i] is the level at 2400 + i MHz;
       FCK_RADIO_QUIET_DBM when nothing was heard. */
}

size_t frames = 0U;
fck_radio_sniff_statistics_t stats;
if (fck_radio_sniff(2440U, 2000U, -90, s_frames,
                    sizeof(s_frames) / sizeof(s_frames[0]), &frames, &stats))
{
    kode_print("nRF 2.4 GHz: %u distinct frames, %lu heard",
               (unsigned)frames, (unsigned long)stats.heard);
}
```

`fck_radio_spectrum(first_mhz, last_mhz, dwell_us, sweeps, dbm, cap, &n)`
listens from 2400 to 2500 MHz (range limits enforced), with 1–1000 sweeps;
`sweeps` and `dwell_us` are passed to the firmware, so copy values from a
working example or the header. `fck_radio_sniff(mhz, ms, rssi_min, out, cap,
&n, &stats)` listens 100–600000 ms, keeps up to `FCK_RADIO_FRAMES_MAX` (48)
distinct frames of ≤40 bytes; `fck_radio_sniff_tune(&cfg)` changes its
reading mode. Both only receive. The nRF also has `fck_radio_ping()` and
`fck_radio_echo_start()/stop()` for two F*CK boards; they **transmit** (up to
8 dBm, 2400–2500 MHz), so call them only on an explicit request.

### Task layer: GNSS

```c
if (fck_gnss_begin())
{
    fck_gnss_fix_t fix;
    if (fck_gnss_read(&fix, 2000U) && fix.valid)
    {
        /* fix.lat, fix.lon (degrees, N/E positive), fix.alt_m,
           fix.sats, fix.hdop, fix.age_ms, UTC fields. */
    }
    (void)fck_gnss_end();       /* receiver in reset, relay off */
}
```

`fck_gnss_read(&fix, 0)` returns the latest fix immediately if one has
arrived (unless receiver off); a nonzero `ms` waits for a newer fix up to
that long. Always check `fix.valid` and `fix.age_ms` (the receiver sends one
fix per second; with no sky view it may report `valid=false`). Keep position
out of logs unless the user asked. `fck_gnss_end()` restores the nRF expander
and sub-GHz antenna legs. `fck_gnss_begin()` is safe to call again; it does
nothing if already running.

### Task layer: CC1101 sub-GHz listen, capture and decode

```c
int16_t dbm = 0;
if (fck_subghz_level(433920000U, FCK_SUBGHZ_NARROW, &dbm))
{
    kode_print("433.92 MHz: %d dBm", (int)dbm);
}

fck_subghz_hit_t hit = {0};
if (fck_subghz_find(3000U, &hit) && hit.found)
{
    static int32_t runs[512];
    size_t nruns = 0U;
    if (fck_subghz_capture(hit.hz, 2000U, runs,
                           sizeof(runs) / sizeof(runs[0]), &nruns))
    {
        static fck_subghz_code_t codes[4];
        size_t ncodes = 0U;
        if (fck_subghz_decode(runs, nruns, codes, 4U, &ncodes) && ncodes > 0U)
        {
            kode_print("remote: protocol %d, %u bits, key 0x%lX",
                       (int)codes[0].proto, (unsigned)codes[0].bits,
                       (unsigned long)codes[0].key);
        }
        /* Rolling codes: fck_subghz_decode_rolling(runs, nruns, ...) reads
           KeeLoq/Somfy, never sends them. */
    }
}
```

`fck_subghz_spectrum(first_hz, step_hz, count, bw, dbm, cap, &n)` surveys a
band; `fck_subghz_find(ms, &hit)` listens up to 60 s over the 38 remote
frequencies (the user must hold the remote pressed while it listens);
`fck_subghz_capture(hz, ms, &runs, cap, &n)` records one press (up to 4097
runs); `fck_subghz_decode()` reads fixed codes EV1527/PT2262/HT12E; rolling
codes use `fck_subghz_decode_rolling()`. Plain-C helpers
`fck_subghz_frequencies()`, `fck_subghz_protocol_info()` and
`fck_subghz_is_rolling()` touch no radio. `fck_subghz_encode()` produces
runs for a fixed code without transmitting. Background listening can be
started with `fck_subghz_listen_start(FCK_SUBGHZ_HOP or hz)`, read with
`fck_subghz_listen_read(after, ms, runs, cap, &n, &heard)`, and stopped with
`fck_subghz_listen_stop()`.

**Transmitting on sub-GHz** is a separate, explicit step: check
`fck_subghz_may_transmit(hz)`, refuse rolling captures (`fck_subghz_is_rolling`),
ensure antenna/load on J501, then call `fck_subghz_send_code(hz, &code,
frames)` for a decoded fixed code or `fck_subghz_send_raw(hz, runs, n,
repeats)` to clone a fixed capture (the SDK refuses rolling-shaped signals
and carrier >3 s; it does not enforce regional duty/air-time rules). For
custom packets, `fck_subghz_packet_receive(hz, &settings, ms, packets, cap,
&got)` and `fck_subghz_packet_send(hz, &settings, bytes, length, repeats)`
share one GFSK/2-FSK modem setting. Only do any of these after a user asks,
and honor local law.

### AO layer: F*CK without blocking

Use `fck_sys.h`. In the AO initial transition subscribe then begin (or begin
then subscribe), and queue 16 slots is enough for a request plus news; a
survey needs `fck_sys.h`'s entry margin (`FCK_SYS_ENTRY_MARGIN` = 3 slots) in
addition. Requests answer with `fck_sys_answer_t { rc, why, count, value,
flags }` on the matching `FCK_*_RSP_SIG`; check `flags &
FCK_SYS_ANSWER_TRUNCATED` for a command reply cut by the lent buffer. All
request buffers marked `out` are **LENT** in the AO struct until the answer;
the `count` says how many items/bytes were written. Entry events:
`FCK_WIFI_SCAN_ENTRY_SIG` (`fck_sys_wifi_entry_t { index, network }`) and
`FCK_BLE_SCAN_ENTRY_SIG` (`fck_sys_ble_entry_t { index, device }`), posted
before the scan's final answer. Copy a device if you need it after that
handler returns.

| Kind | Calls |
|---|---|
| Requests | `fck_sys_wifi_scan(me, band)`, `fck_sys_wifi_channels(me, band, dwell_ms, out, cap)`, `fck_sys_ble_scan(me, seconds)`, `fck_sys_gnss_begin/end(me)`, `fck_sys_radio_spectrum(me, first, last, dwell, sweeps, dbm, cap)`, `_radio_sniff(me, mhz, ms, rssi_min, frames, cap, stats)`, `_radio_ping(me, count, mhz, gap_ms, dbm, stats)`, `_radio_echo_start(me, mhz, dbm)`, `_radio_echo_stop(me, stats)`, `_subghz_level(me, hz, bw, &dbm)`, `_subghz_spectrum(...)`, `_subghz_find(me, ms, &hit)`, `_subghz_capture(me, hz, ms, runs, cap)`, `_subghz_packet_receive(me, hz, &settings, ms, packets, cap)`, and transmitting `_subghz_send_raw`, `_subghz_send_code`, `_subghz_packet_send` (explicit user action only). Chip/firmware requests: `fck_sys_power(me, chip, on)` (`FCK_POWER_RSP_SIG`), `_reset(me, chip)` (`FCK_RESET_RSP_SIG`), `_firmware(me, chip, &fw)` (`FCK_FIRMWARE_RSP_SIG`), `_flash(me, chip, img, n, &rep)` (`FCK_FLASH_RSP_SIG`), `_rescue_probe(me, chip, &out)` (`FCK_RESCUE_PROBE_RSP_SIG`), `_command(me, chip, line, verb, ms, reply, reply_cap)` (`FCK_COMMAND_RSP_SIG`). All answer with `fck_sys_answer_t`; every `_RSP_SIG` is in `fck_sys.h`. |
| Start/end and commands | `fck_sys_begin()` (immediate), `_end()`, `_cancel()`, `_subghz_listen_start(hz)`, `_subghz_listen_stop()`, `_radio_sniff_tune(&cfg)` (all commands). |
| Immediates | `fck_sys_is_present()`, `_status_read(&st)`, `_gnss_read(&fix)` (latest fix, no wait), `_subghz_listen_read(after, runs, cap, &n, &heard)`, `_subghz_listen_hz()`, `_subghz_frequencies()`, `_subghz_may_transmit(hz)`, `_subghz_is_rolling(runs,n)`, `_subghz_air_time_left`, `_subghz_protocol_info`, `_subscribe(me)` / `_unsubscribe(me)`, `fck_why_text(why)`, plus the pure BLE decode helpers. |

News signals: `FCK_MODULE_FOUND_SIG`, `_MODULE_LOST_SIG`, `_WRONG_MODULE_SIG`,
`_SETTING_LOST_SIG`, `_SETTING_RESTORED_SIG`, `_PACKET_RECEIVED_SIG`,
`_SEND_CANCELLED_SIG` (`fck_sys_news_t { value }`). `fck_sys_wifi_scan` is
the Wi-Fi scan request that transmits probe requests; `fck_sys_wifi_channels`
listens only. `fck_sys_ble_scan` is passive; it posts entries and then the
final answer.

```c
/* Inside the AO's initial transition (after kode_init()): */
(void)fck_sys_subscribe(&me->super);
(void)fck_sys_begin();

/* On FCK_MODULE_FOUND_SIG: start a passive 2.4 GHz channel survey. */
(void)fck_sys_wifi_channels(&me->super, FCK_BAND_2G, 200U,
                            me->channels, Q_DIM(me->channels));

/* On FCK_WIFI_CHANNELS_RSP_SIG: parse fck_sys_answer_t { rc, why, count }.
   The SCAN door is free again before this answer, so start the BLE scan here. */
fck_sys_answer_t const *a = Q_EVT_CAST(fck_sys_answer_t);
if (KODE_OK == a->rc)
{
    KLOG_I(TAG, "channels written: %lu", (unsigned long)a->count);
    (void)fck_sys_ble_scan(&me->super, 5U);
}

/* On FCK_BLE_SCAN_ENTRY_SIG: read fck_sys_ble_entry_t { index, device };
   entries are valid only during this handler. On FCK_BLE_SCAN_RSP_SIG the
   answer's count is devices found and value is entries lost. */
```

The same request/answer pattern applies to all F*CK requests; keep each
lent buffer in the AO struct, not on the state handler's stack. For a passive
sub-GHz background listener use the commands `fck_sys_subghz_listen_start()`
and `fck_sys_subghz_listen_stop()`; check `fck_sys_gnss_read(&fix)` in a
periodic timer after `fck_sys_gnss_begin(me)` was accepted. `fck_sys_cancel()`
cuts a send/listen/scan request; a cut send also posts
`FCK_SEND_CANCELLED_SIG`.

F\*CK caveats: typed calls depend on the module's shipped firmware being
compatible (`fck_firmware()` / `fck_status()`); use `fck_command()` only as
the documented escape hatch for that firmware's own words. The module is
recognised upright. The release notes for v0.2.3 fix each band going through
the leg the schematic labels; still check antennas and local radio rules
before any transmit.


---

# Archivo: references/official.md

# Kode Dot · Documentación oficial / Official documentation

Generado desde [el registro de páginas](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/scripts/docs-manifest.tsv). Un guion indica que el mapa oficial no incluye esa traducción.

Generated from the reviewed sitemap. A dash means no listed translation.

[Guías locales / Local guides](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/index.md) · [Mantenimiento / Maintenance](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/maintenance.md)

## Código fuente / Source code

- **Plataforma / Platform** · [KodeOS](https://github.com/kodediy/KodeOS) · [kode-sdk](https://github.com/kodediy/kode-sdk) · [kode_slave_c5](https://github.com/kodediy/kode_slave_c5) · [arduino-esp32](https://github.com/kodediy/arduino-esp32)
- **Aplicaciones / Apps** · [kode-app-template](https://github.com/kodediy/kode-app-template) · [kode-apps](https://github.com/kodediy/kode-apps) · [kode-emu](https://github.com/kodediy/kode-emu)
- **SDK de módulos / Module SDKs** · [kode-camera-sdk](https://github.com/kodediy/kode-camera-sdk) · [kode-mesh-sdk](https://github.com/kodediy/kode-mesh-sdk) · [kode-robotics-sdk](https://github.com/kodediy/kode-robotics-sdk) · [kode-fck-sdk](https://github.com/kodediy/kode-fck-sdk)

## Portal

| Página / Page | ES | EN |
|---|---|---|
| `agents` | [ES](https://docs.kode.diy/es/agents) | [EN](https://docs.kode.diy/agents) |
| `home` | [ES](https://docs.kode.diy/es) | [EN](https://docs.kode.diy/) |

## Primeros pasos / Getting started

| Página / Page | ES | EN |
|---|---|---|
| `start/first-app` | [ES](https://docs.kode.diy/es/start/first-app) | [EN](https://docs.kode.diy/start/first-app) |
| `start/unbox` | [ES](https://docs.kode.diy/es/start/unbox) | [EN](https://docs.kode.diy/start/unbox) |
| `start/what-is-kode` | [ES](https://docs.kode.diy/es/start/what-is-kode) | [EN](https://docs.kode.diy/start/what-is-kode) |

## Compilar y cargar / Build and flash

| Página / Page | ES | EN |
|---|---|---|
| `build/first-build` | [ES](https://docs.kode.diy/es/build/first-build) | [EN](https://docs.kode.diy/build/first-build) |
| `build/flash` | [ES](https://docs.kode.diy/es/build/flash) | [EN](https://docs.kode.diy/build/flash) |
| `build/setup` | [ES](https://docs.kode.diy/es/build/setup) | [EN](https://docs.kode.diy/build/setup) |

## Kode Dot · Componentes / Components

| Página / Page | ES | EN |
|---|---|---|
| `device/overview` | [ES](https://docs.kode.diy/es/device/overview) | [EN](https://docs.kode.diy/device/overview) |
| `device/display` | [ES](https://docs.kode.diy/es/device/display) | [EN](https://docs.kode.diy/device/display) |
| `device/expansion` | [ES](https://docs.kode.diy/es/device/expansion) | [EN](https://docs.kode.diy/device/expansion) |
| `device/haptic` | [ES](https://docs.kode.diy/es/device/haptic) | [EN](https://docs.kode.diy/device/haptic) |
| `device/imu` | [ES](https://docs.kode.diy/es/device/imu) | [EN](https://docs.kode.diy/device/imu) |
| `device/infrared` | [ES](https://docs.kode.diy/es/device/infrared) | [EN](https://docs.kode.diy/device/infrared) |
| `device/input` | [ES](https://docs.kode.diy/es/device/input) | [EN](https://docs.kode.diy/device/input) |
| `device/led` | [ES](https://docs.kode.diy/es/device/led) | [EN](https://docs.kode.diy/device/led) |
| `device/magnetometer` | [ES](https://docs.kode.diy/es/device/magnetometer) | [EN](https://docs.kode.diy/device/magnetometer) |
| `device/microphone` | [ES](https://docs.kode.diy/es/device/microphone) | [EN](https://docs.kode.diy/device/microphone) |
| `device/nfc` | [ES](https://docs.kode.diy/es/device/nfc) | [EN](https://docs.kode.diy/device/nfc) |
| `device/power` | [ES](https://docs.kode.diy/es/device/power) | [EN](https://docs.kode.diy/device/power) |
| `device/rfid` | [ES](https://docs.kode.diy/es/device/rfid) | [EN](https://docs.kode.diy/device/rfid) |
| `device/soc` | [ES](https://docs.kode.diy/es/device/soc) | [EN](https://docs.kode.diy/device/soc) |
| `device/speaker` | [ES](https://docs.kode.diy/es/device/speaker) | [EN](https://docs.kode.diy/device/speaker) |
| `device/storage` | [ES](https://docs.kode.diy/es/device/storage) | [EN](https://docs.kode.diy/device/storage) |

## Módulos / Modules

| Página / Page | ES | EN |
|---|---|---|
| `modules/overview` | [ES](https://docs.kode.diy/es/modules/overview) | [EN](https://docs.kode.diy/modules/overview) |
| `modules/camera` | [ES](https://docs.kode.diy/es/modules/camera) | [EN](https://docs.kode.diy/modules/camera) |
| `modules/fck` | [ES](https://docs.kode.diy/es/modules/fck) | [EN](https://docs.kode.diy/modules/fck) |
| `modules/maker` | [ES](https://docs.kode.diy/es/modules/maker) | [EN](https://docs.kode.diy/modules/maker) |
| `modules/mesh` | [ES](https://docs.kode.diy/es/modules/mesh) | [EN](https://docs.kode.diy/modules/mesh) |
| `modules/robotics` | [ES](https://docs.kode.diy/es/modules/robotics) | [EN](https://docs.kode.diy/modules/robotics) |

## Esquemas / Schematics

| Página / Page | ES | EN |
|---|---|---|
| `hardware/overview` | [ES](https://docs.kode.diy/es/hardware/overview) | [EN](https://docs.kode.diy/hardware/overview) |
| `hardware/antenna-board` | [ES](https://docs.kode.diy/es/hardware/antenna-board) | [EN](https://docs.kode.diy/hardware/antenna-board) |
| `hardware/camera` | [ES](https://docs.kode.diy/es/hardware/camera) | [EN](https://docs.kode.diy/hardware/camera) |
| `hardware/fck` | [ES](https://docs.kode.diy/es/hardware/fck) | [EN](https://docs.kode.diy/hardware/fck) |
| `hardware/interposer` | [ES](https://docs.kode.diy/es/hardware/interposer) | [EN](https://docs.kode.diy/hardware/interposer) |
| `hardware/main-board` | [ES](https://docs.kode.diy/es/hardware/main-board) | [EN](https://docs.kode.diy/hardware/main-board) |
| `hardware/maker` | [ES](https://docs.kode.diy/es/hardware/maker) | [EN](https://docs.kode.diy/hardware/maker) |
| `hardware/mesh` | [ES](https://docs.kode.diy/es/hardware/mesh) | [EN](https://docs.kode.diy/hardware/mesh) |
| `hardware/robotics` | [ES](https://docs.kode.diy/es/hardware/robotics) | [EN](https://docs.kode.diy/hardware/robotics) |

## Ecosistema / Ecosystem

| Página / Page | ES | EN |
|---|---|---|
| `ecosystem/overview` | [ES](https://docs.kode.diy/es/ecosystem/overview) | [EN](https://docs.kode.diy/ecosystem/overview) |
| `ecosystem/kodeos` | [ES](https://docs.kode.diy/es/ecosystem/kodeos) | [EN](https://docs.kode.diy/ecosystem/kodeos) |
| `ecosystem/marketplace` | [ES](https://docs.kode.diy/es/ecosystem/marketplace) | [EN](https://docs.kode.diy/ecosystem/marketplace) |
| `ecosystem/mobile-app` | [ES](https://docs.kode.diy/es/ecosystem/mobile-app) | [EN](https://docs.kode.diy/ecosystem/mobile-app) |

## SDK

| Página / Page | ES | EN |
|---|---|---|
| `sdk/overview` | — | [EN](https://docs.kode.diy/sdk/overview) |
| `sdk/design-rules` | — | [EN](https://docs.kode.diy/sdk/design-rules) |
| `sdk/events` | — | [EN](https://docs.kode.diy/sdk/events) |
| `sdk/kbsp` | — | [EN](https://docs.kode.diy/sdk/kbsp) |
| `sdk/kdefs` | — | [EN](https://docs.kode.diy/sdk/kdefs) |
| `sdk/khal` | — | [EN](https://docs.kode.diy/sdk/khal) |
| `sdk/klog` | — | [EN](https://docs.kode.diy/sdk/klog) |
| `sdk/kode` | — | [EN](https://docs.kode.diy/sdk/kode) |
| `sdk/kqp` | — | [EN](https://docs.kode.diy/sdk/kqp) |
| `sdk/kscreen` | — | [EN](https://docs.kode.diy/sdk/kscreen) |
| `sdk/kui` | — | [EN](https://docs.kode.diy/sdk/kui) |
| `sdk/paths` | — | [EN](https://docs.kode.diy/sdk/paths) |

## KAOS · Servicios / Services

| Página / Page | ES | EN |
|---|---|---|
| `sdk/kaos/overview` | — | [EN](https://docs.kode.diy/sdk/kaos/overview) |
| `sdk/kaos/appmgr` | — | [EN](https://docs.kode.diy/sdk/kaos/appmgr) |
| `sdk/kaos/audio` | — | [EN](https://docs.kode.diy/sdk/kaos/audio) |
| `sdk/kaos/autotest` | — | [EN](https://docs.kode.diy/sdk/kaos/autotest) |
| `sdk/kaos/ble-hid` | — | [EN](https://docs.kode.diy/sdk/kaos/ble-hid) |
| `sdk/kaos/boot` | — | [EN](https://docs.kode.diy/sdk/kaos/boot) |
| `sdk/kaos/buttons` | — | [EN](https://docs.kode.diy/sdk/kaos/buttons) |
| `sdk/kaos/console` | — | [EN](https://docs.kode.diy/sdk/kaos/console) |
| `sdk/kaos/display` | — | [EN](https://docs.kode.diy/sdk/kaos/display) |
| `sdk/kaos/haptic` | — | [EN](https://docs.kode.diy/sdk/kaos/haptic) |
| `sdk/kaos/imu` | — | [EN](https://docs.kode.diy/sdk/kaos/imu) |
| `sdk/kaos/ioexp` | — | [EN](https://docs.kode.diy/sdk/kaos/ioexp) |
| `sdk/kaos/ir` | — | [EN](https://docs.kode.diy/sdk/kaos/ir) |
| `sdk/kaos/led` | — | [EN](https://docs.kode.diy/sdk/kaos/led) |
| `sdk/kaos/log` | — | [EN](https://docs.kode.diy/sdk/kaos/log) |
| `sdk/kaos/lowpower` | — | [EN](https://docs.kode.diy/sdk/kaos/lowpower) |
| `sdk/kaos/net` | — | [EN](https://docs.kode.diy/sdk/kaos/net) |
| `sdk/kaos/nfc` | — | [EN](https://docs.kode.diy/sdk/kaos/nfc) |
| `sdk/kaos/part-rest` | — | [EN](https://docs.kode.diy/sdk/kaos/part-rest) |
| `sdk/kaos/power` | — | [EN](https://docs.kode.diy/sdk/kaos/power) |
| `sdk/kaos/radio` | — | [EN](https://docs.kode.diy/sdk/kaos/radio) |
| `sdk/kaos/rfid` | — | [EN](https://docs.kode.diy/sdk/kaos/rfid) |
| `sdk/kaos/scheduler` | — | [EN](https://docs.kode.diy/sdk/kaos/scheduler) |
| `sdk/kaos/storage` | — | [EN](https://docs.kode.diy/sdk/kaos/storage) |
| `sdk/kaos/test-dot` | — | [EN](https://docs.kode.diy/sdk/kaos/test-dot) |
| `sdk/kaos/touch` | — | [EN](https://docs.kode.diy/sdk/kaos/touch) |

## KDRV · Drivers

| Página / Page | ES | EN |
|---|---|---|
| `sdk/kdrv/overview` | — | [EN](https://docs.kode.diy/sdk/kdrv/overview) |
| `sdk/kdrv/apps` | — | [EN](https://docs.kode.diy/sdk/kdrv/apps) |
| `sdk/kdrv/aw86233` | — | [EN](https://docs.kode.diy/sdk/kdrv/aw86233) |
| `sdk/kdrv/bq25896` | — | [EN](https://docs.kode.diy/sdk/kdrv/bq25896) |
| `sdk/kdrv/buttons` | — | [EN](https://docs.kode.diy/sdk/kdrv/buttons) |
| `sdk/kdrv/c5` | — | [EN](https://docs.kode.diy/sdk/kdrv/c5) |
| `sdk/kdrv/clocks` | — | [EN](https://docs.kode.diy/sdk/kdrv/clocks) |
| `sdk/kdrv/co5300` | — | [EN](https://docs.kode.diy/sdk/kdrv/co5300) |
| `sdk/kdrv/compose` | — | [EN](https://docs.kode.diy/sdk/kdrv/compose) |
| `sdk/kdrv/cst820` | — | [EN](https://docs.kode.diy/sdk/kdrv/cst820) |
| `sdk/kdrv/cw2217` | — | [EN](https://docs.kode.diy/sdk/kdrv/cw2217) |
| `sdk/kdrv/es8311` | — | [EN](https://docs.kode.diy/sdk/kdrv/es8311) |
| `sdk/kdrv/ir` | — | [EN](https://docs.kode.diy/sdk/kdrv/ir) |
| `sdk/kdrv/ktd2026` | — | [EN](https://docs.kode.diy/sdk/kdrv/ktd2026) |
| `sdk/kdrv/mirror` | — | [EN](https://docs.kode.diy/sdk/kdrv/mirror) |
| `sdk/kdrv/qmc5883p` | — | [EN](https://docs.kode.diy/sdk/kdrv/qmc5883p) |
| `sdk/kdrv/qmi8658a` | — | [EN](https://docs.kode.diy/sdk/kdrv/qmi8658a) |
| `sdk/kdrv/radio` | — | [EN](https://docs.kode.diy/sdk/kdrv/radio) |
| `sdk/kdrv/rfid` | — | [EN](https://docs.kode.diy/sdk/kdrv/rfid) |
| `sdk/kdrv/st25r3916` | — | [EN](https://docs.kode.diy/sdk/kdrv/st25r3916) |
| `sdk/kdrv/storage` | — | [EN](https://docs.kode.diy/sdk/kdrv/storage) |
| `sdk/kdrv/tca6408a` | — | [EN](https://docs.kode.diy/sdk/kdrv/tca6408a) |

## KodeOS

| Página / Page | ES | EN |
|---|---|---|
| `internals/overview` | — | [EN](https://docs.kode.diy/internals/overview) |
| `internals/app-icon` | — | [EN](https://docs.kode.diy/internals/app-icon) |
| `internals/apps-and-examples` | — | [EN](https://docs.kode.diy/internals/apps-and-examples) |
| `internals/apps-region` | — | [EN](https://docs.kode.diy/internals/apps-region) |
| `internals/arduino` | — | [EN](https://docs.kode.diy/internals/arduino) |
| `internals/bench-tools` | — | [EN](https://docs.kode.diy/internals/bench-tools) |
| `internals/ble-console` | — | [EN](https://docs.kode.diy/internals/ble-console) |
| `internals/boot-model` | — | [EN](https://docs.kode.diy/internals/boot-model) |
| `internals/building-and-flashing` | — | [EN](https://docs.kode.diy/internals/building-and-flashing) |
| `internals/command-set` | — | [EN](https://docs.kode.diy/internals/command-set) |
| `internals/console-protocol` | — | [EN](https://docs.kode.diy/internals/console-protocol) |
| `internals/dock-console` | — | [EN](https://docs.kode.diy/internals/dock-console) |
| `internals/e5-wire-contract` | — | [EN](https://docs.kode.diy/internals/e5-wire-contract) |
| `internals/host-tests` | — | [EN](https://docs.kode.diy/internals/host-tests) |
| `internals/kode-channel` | — | [EN](https://docs.kode.diy/internals/kode-channel) |
| `internals/memory-budget` | — | [EN](https://docs.kode.diy/internals/memory-budget) |
| `internals/mirror` | — | [EN](https://docs.kode.diy/internals/mirror) |
| `internals/power-and-sleep` | — | [EN](https://docs.kode.diy/internals/power-and-sleep) |
| `internals/production-test` | — | [EN](https://docs.kode.diy/internals/production-test) |
| `internals/release-pipeline` | — | [EN](https://docs.kode.diy/internals/release-pipeline) |
| `internals/settings` | — | [EN](https://docs.kode.diy/internals/settings) |
| `internals/test-pipeline` | — | [EN](https://docs.kode.diy/internals/test-pipeline) |
| `internals/variables-and-functions` | — | [EN](https://docs.kode.diy/internals/variables-and-functions) |

## KodeOS · Interfaz / GUI

| Página / Page | ES | EN |
|---|---|---|
| `internals/gui/overview` | — | [EN](https://docs.kode.diy/internals/gui/overview) |
| `internals/gui/buttons-and-gestures` | — | [EN](https://docs.kode.diy/internals/gui/buttons-and-gestures) |
| `internals/gui/face` | — | [EN](https://docs.kode.diy/internals/gui/face) |
| `internals/gui/kody-pack` | — | [EN](https://docs.kode.diy/internals/gui/kody-pack) |
| `internals/gui/launcher` | — | [EN](https://docs.kode.diy/internals/gui/launcher) |
| `internals/gui/settings-screen` | — | [EN](https://docs.kode.diy/internals/gui/settings-screen) |
| `internals/gui/sheets` | — | [EN](https://docs.kode.diy/internals/gui/sheets) |


---

# Archivo: references/power-and-security.md

# Power and security

Source: [device/power](https://docs.kode.diy/device/power), [device/expansion](https://docs.kode.diy/device/expansion), [sdk/design-rules](https://docs.kode.diy/sdk/design-rules),
[sdk/kode](https://docs.kode.diy/sdk/kode), `kode-apps/RULES.md`.

## Power budget

The cell is **1000 mAh**. These are the measured loads from the docs; they
compare parts, not total battery life.

| Load | Current |
|---|---|
| NFC field | ~109 mA |
| Display, white, full brightness | ~76 mA |
| Both P4 cores at 100 % | ~46 mA |
| RFID carrier | ~17 mA |
| Status LED, 3 × 5 mA | ~15 mA |
| IR averaged over a frame | ~12 mA |
| Display at 25 % | ~3 mA |
| Status LED, 3 × 24 mA (v0.1.6 max) | ~72 mA |

Rules of thumb:

- **Brightness is the cheapest saving**: 76 mA → 3 mA from full to 25 %.
- **NFC scanning is the most expensive**: stop `kode_nfc_scan_start()` as soon
  as the tag is read. The field draws while it is up.
- **The radio is bursty**: a Wi-Fi scan can hold the C5 ~40 s (up to 90 s), and
  BLE/IR share it. Do not scan in a tight loop.
- **The LED is an indicator**, not a lamp; 5 mA per channel is the default.
- **5 V on J3** comes from the cell only on request: `kode_pin_power_5v(true)`,
  up to 0.5 A, refused on USB or a low cell. The board can cut it and publish
  `pin_power_5v_cut`.
- **Rest** what the app does not use: `kode_rest(parts, wake)` /
  `kode_rest_end()` or `kode_sys_rest()`; the board stays AWAKE. `power_off()`
  is deep sleep; only BOT wakes it.
- **Sleep and off** need `CONFIG_KODE_LOWPOWER=y`; the stored `sleep_after` and
  `off_after` settings decide the idle path.

Measure on the board:

```text
bat_info
lowpower_info
lowpower_info last=on
test component=mem
```

`bat_info` gives `vbat_mv`, `vbus_mv`, current, SOC, charging and fault.
`lowpower_info last=on` gives the last rest's samples, one per minute.

## Charging

- `kode_power_set_charging(bool)` allows or forbids charging.
- `kode_power_set_charge_current(ma)`: 64–896 mA in 64 mA steps; not stored.
- The charger stops outside 10–45 °C.
- A cell below ~3.3 V is protected by switching the board off; plug USB-C to
  charge.
- `kode_battery_level()` is the last AO_Power reading (every 2 s); a call does
  not force a new measurement.

## HTTP and TLS

- `kode_http_get/post/get_range` use the P4's lwIP and mbedTLS.
- In v0.1.6 a server certificate that has expired is refused.
- Redirects are not followed; a 404 is a valid answer.
- The body is ≤64 KiB; a larger resource uses `kode_http_get_range()` or
  `kode_sys_http_get_file()`.
- Custom headers are a `NULL`-name-terminated `kode_http_header_t[]`, at most
  8, 4000 bytes together. They are for the app's own auth; the SDK does not
  store them.
- The POST body is `application/json` if it starts `{`/`[`, else `text/plain`;
  a `Content-Type` header of your own replaces the picked one.

## BLE security

- Bluetooth on/off is the **user's** setting; an app never switches it.
- The console service uses LE Secure Connections, bonded, with a passkey shown
  on the glass.
- An app's GATT service (`KODE_BLE_SERVICE`) uses the console's pairing. A new
  pairing in an app is refused; a phone bonded in kodeOS reconnects.
- Only a HID app can open pairing (`kode_ble_pair_open()`, 5 minutes) and show
  the `ble_pair_code` itself.
- The app's service needs `CONFIG_KODEOS_BLE_CONSOLE=y`.
- A value is ≤`CONFIG_KODE_BLE_APP_VALUE_MAX` (244 by default); a notification
  is ≤448 bytes.

## Secrets

The board has **no secure vault** for app secrets:

- `kode_setting_*` and `kode_sys_nvs_*` are plain flash, readable by anyone
  with the board and the console (`nvs_get`, `nvs_list`).
- The console is reachable over cable, Bluetooth and the Kode channel.
- Do not commit tokens, keys or Wi-Fi passwords. Do not put them in `appdata/`,
  the README or a default header.
- For a personal build, ask the user at runtime and keep the value only in
  RAM; for a published app, use a pairing flow or a server-side token, and say
  in the README that the board cannot keep it secret.
- Catalog C11 scans the whole git history for credentials; a rotated secret
  still fails unless the reviewer accepts a `.gitleaksignore` entry.

## What an app must not do

- No `esp_ota_*`, no direct flash write (`esp_partition_write`,
  `esp_flash_write`, `spi_flash_write`, …). The app region is kodeOS's.
- No `idf.py erase-flash`; recovery erases the whole board.
- Do not drive a device an SDK Active Object owns; ask its owner.
- Do not set `CONFIG_KODEOS_HOME_HOLD=n`; BOT hold must always return home.
- Do not store secrets in NVS or logs.

## Checklist

1. Brightness low when the screen is idle.
2. NFC field off when not reading.
3. Radio scans not in a tight loop; stop BLE/IR when done.
4. LED off or dim when idle.
5. `kode_rest()` for unused parts; `power_off()` only on request.
6. No secret in the repo, `appdata/`, NVS or a log.
7. TLS endpoints have a valid certificate; no `-k` equivalent.
8. BLE service behind the console's pairing.


---

# Archivo: references/project-setup.md

# Project setup, build and flash

Source: <https://docs.kode.diy/build/setup>, [build/first-build](https://docs.kode.diy/build/first-build), [build/flash](https://docs.kode.diy/build/flash),
[internals/apps-and-examples](https://docs.kode.diy/internals/apps-and-examples).

For Codex installation and workspace paths see [Codex · ES / EN](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/codex.md).

## Requirements

- macOS, Linux or Windows, with internet access for the first build.
- **ESP-IDF v6.1** or a later 6.1 release (v6.1.1 seen in the docs).
- Git. The SDK and template are public on GitHub: no account, no key.
- Python 3.10–3.14 on macOS/Linux (the installer provides what it needs on Windows).

## Install ESP-IDF

**With VS Code** (simplest, and it can build/flash later):

1. Install VS Code and Espressif's **ESP-IDF** extension.
2. Command palette (`Ctrl/Cmd+Shift+P`) → **ESP-IDF: Open ESP-IDF Installation Manager**.
3. **Start Installation** → **Start Easy Installation** → confirm → wait.
   If asked **Keep the downloaded package?**, **Delete** is fine (>2 GB).

If the installer stops at **Python Not Configured**, install Python 3.14 from
python.org and press **Try Again**.

**Without VS Code**, follow Espressif's ESP-IDF v6.1 guide for the platform;
it leads to the same installer.

### macOS (Apple Silicon) — exact dependency list

Espressif's v6.1 macOS prerequisites, before EIM:

```bash
xcode-select --install          # if the Command Line Tools are missing
brew install libgcrypt glib pixman sdl2 libslirp dfu-util cmake python
brew tap espressif/eim
brew install --cask eim-gui     # or: brew install eim
```

Then install ESP-IDF **6.1.x** with EIM (GUI **Easy Installation**, or
`eim install`). Verify with `idf.py --version`.

For `kode-emu` (running apps without the board) also install:

```bash
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh
source "$HOME/.cargo/env"
# Chrome or Edge provides a dedicated window, otherwise the default browser opens
git clone https://github.com/kodediy/kode-emu.git
cd kode-emu && cargo build --release
ln -sf "$PWD/target/release/kode-emu" ~/.local/bin/kode-emu
```

`kode-emu` looks for ESP-IDF in `~/.espressif`; activate the version first if
needed. It is made for Apple Silicon; on Intel it may not work.

### Activate the toolchain

macOS/Linux:

```bash
. ~/.espressif/tools/activate_idf_v6.1.1.sh
```

The file name carries the installed version; list alternatives with
`ls ~/.espressif/tools`. The command affects only that terminal.

Windows: open the `IDF_v6.1.1_Powershell` shortcut the installer leaves on the
desktop.

Check:

```bash
idf.py --version
# ESP-IDF v6.1.1
```

An older 6.0 answer means the wrong version is active; install 6.1 and reopen.

## Create the project

```bash
cd ~/Desktop                     # or wherever
git clone https://github.com/kodediy/kode-app-template my_app
cd my_app
```

Open the folder in VS Code. If prompted, **Yes, I trust the authors**;
`compile_commands.json is missing` is normal before the first configure.

To keep it in your own GitHub repo, use the template's **Use this template**
button and clone your copy instead.

### File map

| File | Role |
|---|---|
| `CMakeLists.txt` | Project name, target, board settings bootstrap, `PROJECT_VER` |
| `main/app_main.c` | Entry point; manifest; `kode_init()`, start the AO |
| `main/app_ao.c/.h` | Template Active Object with a worker (delete for a plain app) |
| `main/CMakeLists.txt` | `SRCS`, `REQUIRES` |
| `main/idf_component.yml` | SDK pin (and optional `kode_screen` / `kscreen`) |
| `sdkconfig.defaults` | The app's own settings only |
| `appdata/app.json` | Catalog colour, description, icon |
| `appdata/icon.png` | Catalog icon, square, 512–4096 px |
| `appdata/screenshots/` | 1–4 PNGs, exactly 410 × 502 |
| `ram_budget.txt` | Internal-RAM budget used by `tools/check_ram.sh` |
| `README.app.md` | Catalog README template |
| `build/<name>.bin` | Built image (after build) |

### Name the project

In the **root** `CMakeLists.txt`, the last line:

```cmake
project(my_app)     →     project(my_app_name)
```

Rules: 1–31 characters from `a-z`, `0-9`, `_`; unique per board; never
`kodeos` or `c5_slave`. It is the launcher's internal identity and the image
name. The user-visible name comes from `KODE_APP_MANIFEST` (≤31 chars, spaces
allowed) and does not need to match.

The template also sets `PROJECT_VER "00.00.01"`; raise it for every published
version.

## Dependencies

One pin brings the whole SDK: `kode_sys`, `kaos`, `kqp`, `khal`, `kdrv`,
`klog`, `kbsp` and vendored QP/C arrive at the same tag through each
component's manifest.

```yaml
# main/idf_component.yml
dependencies:
  kodediy/kode:
    git: https://github.com/kodediy/kode-sdk.git
    path: components/kode
    version: v0.1.6
```

Add only what the app uses, at the **same** tag:

```yaml
  kodediy/kode_screen:        # simple screen/canvas/widget calls
    git: https://github.com/kodediy/kode-sdk.git
    path: components/kode_screen
    version: v0.1.6
  kodediy/kscreen:            # LVGL + kui from an AO
    git: https://github.com/kodediy/kode-sdk.git
    path: components/kscreen
    version: v0.1.6
```

Check the latest release before pinning:
`https://api.github.com/repos/kodediy/kode-sdk/releases/latest`.
At the time of this skill, the newest release is **v0.1.6** (3 Dec 2026) and
the catalog's B1 accepts the newest release **or the one before it**. The
upstream `kode-app-template` still pins v0.1.5; change that line to v0.1.6 if
you want the newest, or keep v0.1.5 (both pass B1). The `docs.kode.diy` pages
also still show v0.1.5 in their snippets; the repository is ahead of them.

### Transitive dependencies

`kodediy/kode` brings `kode_sys`, `kaos`, `kqp`, `khal`, `kdrv`, `klog`,
`kbsp` and vendored QP/C, but **not** the screen stack. `kode_screen` adds
`kscreen`, `kui`, LVGL 9.6 and cJSON. The exact graph with registry pins is in
`versions.md`.

Consequences:

- `kode_screen` **does** compile LVGL and kui into the image, even when the
  app only calls `kode_*`. Use it for simple UIs, not for headless apps.
- `kdrv` pins the radio and audio components unconditionally, so a radio-off
  app still downloads them. They are not linked when their config is off.
- v0.1.6 carries **kode_c5 v0.1.4**. `esp_hosted` 2.12.9 must match the C5
  firmware already flashed at the factory; do not bump it independently.
- The SDK's `c5/` submodule (kode_slave_c5) is fetched by the component
  manager but is not compiled into the app; the C5 ships programmed.
- QP/C is vendored as `components/qpc`; there is no external QP download.

## Build

### VS Code

First time only:

1. **ESP-IDF: Select Current ESP-IDF Version** → the 6.1 install.
2. **ESP-IDF: Set Espressif Device Target** → `esp32p4` (in **Default
   Boards**, not the debugger entry) → possibly **ESP32-P4 chip (via builtin
   USB-JTAG)** → wait for `Target ESP32P4 Set Successfully.`

Then **ESP-IDF: Build Your Project**. Ends with:

```text
Project build complete. To flash, run:
...
```

### Terminal

```bash
cd ~/Desktop/my_app
idf.py build
```

The first build fetches the SDK into `managed_components/` and takes minutes.
A `CMake Error` partway through the first fetch is not a failure: the project
reconfigures itself. Success ends with `Project build complete`.

Output: `build/<name>.bin`.

## Flash

The board must be on a **USB-C cable that carries data**.

### VS Code

First time:

1. **ESP-IDF: Select Port to Use (COM, tty, usbserial)** — e.g.
   `/dev/cu.usbmodem1101`, `/dev/ttyACM0`, `COM5`.
2. **ESP-IDF: Select Flash Method** → `UART`.

Then **ESP-IDF: Build, Flash and Start a Monitor on Your Device**.

### Terminal

Find the port:

```bash
ls /dev/cu.usbmodem*     # macOS
ls /dev/ttyACM*          # Linux
# Windows: Device Manager → Ports (COM & LPT)
```

```bash
idf.py -p <port> flash monitor
```

Leave the monitor with `Ctrl+]` (or `Ctrl+T` then `X`).

### What the flash does

`idf.py flash` writes **only the mailbox**, starting at `0x1A00000` — not
KodeOS, apps, NVS or storage. On the next boot KodeOS adopts the image,
installs it into the apps region and starts it. Expected log:

```text
!N ... kode kodeos 0.1.6 (...), the OS, from ota_0
!W ... kaos.appmgr adopting the mailbox app; request ignored
rst:0xc (SW_CPU_RESET),boot:0x1f (SPI_FAST_FLASH_BOOT)
!N ... kode <name> 00.00.01 (...), an app
!N ... app hello from the Kode Dot
```

The mailbox holds just under 6 MB (`0x5FF000` bytes); `idf.py flash` refuses a
larger image. A build with the same `project()` name replaces the installed app.

### Returning to KodeOS

- **Back + D-pad left, held 2 s, then release.** This works even if the app
  has hung and is the only way out of a cable-flashed app.
- Holding Back alone restarts an app flashed by cable.
- Opening the serial port also resets the board; KodeOS then starts.
- `kode_exit()` is the polite in-app way home.

## Other install paths

| Path | Command | Notes |
|---|---|---|
| Console over cable | `python3 tools/kcli.py -p <port> --settle 5 install <app>.bin --dst app` | From a KodeOS checkout; `--no-run` installs only |
| Internal storage image | copy `.bin` into `storage_image/`, `idf.py -p <port> storage-flash` | Replaces the whole storage partition; app then installs from the launcher |
| Mailbox by hand | `python -m esptool --chip esp32p4 -p <port> write-flash 0x1A00000 <app>.bin` | KodeOS adopts at next boot |

`app_run name="<project>"` starts an installed app from the console.

## Boot banner

Four lines at the top of every log, at NOTICE under tag `kode`:

| Line | Content |
|---|---|
| 1 | `<project> <version> (<date> <time>, ESP-IDF <version>), <role>` — role is `the OS, from <partition>` or `an app` |
| 2 | `sdk <version>` |
| 3 | `hardware <product> <revision>, <chip> v<major>.<minor>, <n> MB flash, <n> MB PSRAM` |
| 4 | `reset <reason>` |

Reset reasons include `power-on or BOT+LEFT`, `software restart`, `panic`,
`task watchdog`, `deep-sleep wake`, `brownout`, `USB port opened`.

## Build failures and their causes

| Symptom | Cause / fix |
|---|---|
| `Cannot find source file ... main/app_ao.c` | Deleted the file but `main/CMakeLists.txt` still lists it; leave only `"app_main.c"` |
| `undefined reference to 'kode_screen_new'` | `kode_screen` missing from `main/idf_component.yml` and `REQUIRES` |
| `The SDK could not be fetched` | GitHub unreachable, or the `version:` tag does not exist; read the first error above it |
| `does not support target "esp32"` | VS Code never set `esp32p4` |
| `command not found: idf.py` | ESP-IDF not activated in that terminal |
| Changed `sdkconfig.defaults` but nothing changed | Delete `sdkconfig`; if the version changed, delete `dependencies.lock` too |
| Build fails inside `managed_components/` after a pin change | Delete `sdkconfig` **and** `dependencies.lock`, rebuild |
| App hangs at boot with no message | A flash/PSRAM setting was copied into `sdkconfig.defaults`; board facts belong to kbsp |
| VS Code Problems shows `stdbool.h not found` / `NULL undeclared` but build passes | Editor analyzer only; ignore |

## Gotchas

- **Data cable.** No port showing up is usually a charge-only cable.
- **Port busy.** Another `idf.py monitor` holds it; close it.
- **Never `erase-flash`.** Recovery of KodeOS erases the whole device.
- **Black screen after flash** means the image booted but drew nothing: check
  brightness, then whether `kode_screen_new()` was called.
- **KodeOS and apps gone from the screen** means the project did not start from
  Kode's template and overwrote KodeOS.
- **A red `kode.screen` line about faces not 29/48 px tall** is a known SDK
  notice; harmless.


---

# Archivo: references/publishing.md

# Packaging and publishing

Source: <https://docs.kode.diy/ecosystem/marketplace>, [internals/apps-region](https://docs.kode.diy/internals/apps-region),
`https://github.com/kodediy/kode-apps/blob/main/RULES.md`,
`https://docs.kode.diy/agents.md`.

An app is published as a built `.bin` plus metadata. The catalog reviews and
runs it on a real Kode Dot before it appears on `apps.kode.diy`.

## What goes in the repository

```text
kode-app-<name>/
├── CMakeLists.txt              project(<name>), PROJECT_VER, target
├── sdkconfig.defaults          app's own config only
├── ram_budget.txt              internal-RAM budget
├── main/
│   ├── CMakeLists.txt
│   ├── idf_component.yml       SDK pin(s), all same tag
│   ├── app_main.c              KODE_APP_MANIFEST + kode_init()
│   └── app_ao.c/.h             optional
├── appdata/
│   ├── app.json                colour, description, icon path
│   ├── icon.png                square, opaque, 512–4096 px
│   ├── screenshots/1.png …     exactly 410 × 502, 1–4 files
│   └── store.md                marketplace page text
├── README.md
└── LICENSE                     GNU GPL v3, unchanged
```

## `appdata/app.json`

```json
{"kode": "1", "color": "#028AC2", "description": "An empty app to start from."}
```

- `kode` must be exactly `"1"`.
- Values are ASCII strings only.
- `color` is `#RRGGBB`.
- `description` ≤ **52 characters**; it is the line kodeOS shows under the
  icon.
- `icon` is optional and relative; by default the board uses `icon.png`,
  `icon.jpg` or `icon.k64`.
- The name, categories and version come from the manifest and the build, not
  from this file.
- The board stores metadata as `/storage/.kode/appsdata/<project>/` with
  `app.json` + `icon.k64` (128×128 RGB565 + alpha, or 64×64).

## Icon

- Square and **opaque** (no transparency), **512–4096 px** for the marketplace
  upload.
- The board converts it to 128×128 (or 64×64) `.k64`.
- An app without an icon shows a generic glyph; the catalog expects one.

## Screenshots

- **1–4 PNG files**, exactly **410 × 502**.
- Take them with `kcli.py screenshot` on a real board, or upload images.
- In `appdata/screenshots/`, named in display order.
- They are the app page's gallery and the README's row; the catalog rejects
  wrong dimensions.

## `appdata/store.md`

The marketplace page body, **200–2,000 characters**:

- What the app does, what it shows, how it is used, what it needs besides the
  Dot.
- Markdown subset only: `**bold**`, `*italic*`, `` `code` ``, lists.
- Headings, links, images and raw HTML are stripped/refused.

Branch note (Dec 2026): `RULES.md` on `main` requires `store.md` (A7); the
`develop` branch, which is the repository default, drops A7. Check the branch
the catalog is using. Shipping `store.md` is harmless and useful either way.

## README

Use `README.app.md` as the template, then `git mv -f README.app.md README.md`.
Order:

1. Title, one-sentence purpose, screenshots row.
2. **What you need** — Dot, module, SD card, Wi-Fi, second device.
3. **Using it** — install, first start, screens, buttons, how to go home.
4. **What it does** — one bullet per feature.
5. Optional **Not there yet**.
6. `---` then developer material: build, install, console verbs, tested, numbers.

## Versioning and licence

- `set(PROJECT_VER "MAJOR.MINOR.PATCH")` before `project()`, raised for every
  published version. To revert code, publish a higher version.
- `LICENSE` must be the full GNU GPL v3 text, unchanged.
- Every published SDK dependency must be a released tag from
  `https://github.com/kodediy/kode-sdk.git`, all at the same tag. Current
  `RULES.md` (B1) accepts the newest published release **or the one before
  it**; do not use an unreleased `develop` commit. A module SDK listed in
  `kode-apps/tools/module_sdks.txt` is the one exception: its own repository,
  one published tag.

## RAM budget

Keep `ram_budget.txt`; the catalog runs:

```bash
<kode-sdk>/tools/check_ram.sh build/<app>.elf ram_budget.txt
```

- `static_max` is the SDK's ceiling; an app never raises it.
- Every internal-RAM data symbol ≥2048 bytes needs a line with its source file
  and maximum.
- The app's own AO stack goes here (`s_stack app_ao.c 8192`).
- A worker stack is PSRAM and needs no line.
- After the heaviest path, `test component=mem` must pass (64 KB internal heap
  floor) on the board.

For a simple screen app that deleted `app_ao.c`, replace the template's
`s_stack` line with:

```text
lv_global lv_init.c 17408
```

An LVGL app that keeps its AO keeps `s_stack app_ao.c 8192` **and** adds
`lv_global lv_init.c 17408`.

## Catalog rules worth knowing before coding

**Identity**

- Repo `kodediy/kode-app-<name>`; `<name>` = `project()` = 1–31 chars
  `a-z0-9_`; never `kodeos` or `c5_slave`.
- `KODE_APP_MANIFEST` declared exactly once; display name ≤31 chars; 1–4
  categories from `ai, communication, games, media, tools, wireless`.
- `appdata/` only `app.json` + icon/screenshots/store.md as specified.

**Build**

- `set(IDF_TARGET esp32p4)` before `project()`.
- SDK from the pin in `idf_component.yml`, never a submodule/`EXTRA_COMPONENT_DIRS`.
- `CONFIG_PARTITION_TABLE_CUSTOM_FILENAME="managed_components/kodediy__kbsp/partitions.csv"`.
- `CONFIG_KODEOS_BOOT_ROLE_APP=y`.
- Settings only in `sdkconfig.defaults`; no board keys.
- Radio off requires `KODEOS_RADIO=n`, `ESP_HOSTED_ENABLED=n`, `BT_ENABLED=n`.
- An app calling `kode_mqtt_*` sets `CONFIG_KODEOS_CHANNEL=n`.
- `.bin` ≤8 MiB (catalog); the cable mailbox is ~6 MB.
- Building with the ESP-IDF version of the pinned SDK release.

**Runtime**

- Nothing posted before `kode_init()` returns.
- No blocking call in an AO; worker stack ≥8192 B; jobs never touch flash/NVS.
- Never drive an SDK-owned device; J3 is the app's.
- Subscribe first, then request state.
- App signals from `MAX_SIG`, posted not published.
- No `esp_ota_*`, no direct flash write.
- No secrets in NVS.
- `QACTIVE_START` after `QActive_setAttr(..., TASK_NAME_ATTR, ...)`.

**Interface**

- Build with kui components/styles/tokens.
- Nothing in the 114 px corners; rows within y 53–448, 18 px sides.
- Only a tap acts; >10 px travel is not a tap.
- Destructive actions ask then confirm; explain greyed-out states.
- BOT hold always returns to KodeOS.
- 1–4 screenshots at 410 × 502.

**Security**

- `gitleaks` over the whole history; no credentials, ever.

Run the catalog's own checks after building (from a `kode-apps` checkout):

```bash
python3 tools/check_app.py check \
  --app ../kode-app-<name> --catalog . --build ../kode-app-<name>/build \
  --sdk <kode-sdk checkout at your pin> --kappdata-dir <KodeOS>/tools \
  --releases releases.json --secrets-report gitleaks.json
```

## Upload and review flow

1. Sign in at <https://apps.kode.diy> and have the Kode Dot on your account.
2. **Add new app** → upload the `.bin`, name, version, description, category,
   square icon, up to five screenshots, "You will need" extras, optional GitHub
   repo.
3. **Save as draft** or **Submit for review**.
4. Draft states: *Only you* → *You and your friends* → *Submit for review*.
5. Review tries the app on a real Dot. Outcomes:
   - **Draft** — not sent.
   - **In review** — no edits; may withdraw.
   - **Changes requested** — note on the card; fix and resubmit.
   - **Published** — in the catalog.
   - **Published · update in review** — previous version stays live.
   - **Unpublished** — removed by Kode.
6. Any change to a published app (even text/icon) goes through review again.

## Installing for testers

- First install over USB-C (data cable) or Bluetooth from Chrome/Edge on
  `apps.kode.diy`.
- After adding the Dot to the account and Wi-Fi, installs can go over Wi-Fi.
- From a phone: **Kode DIY** (App Store) / **Kode** (Google Play), pair with the
  6-digit code.

## Recovering KodeOS

If a non-template project overwrote KodeOS, reinstall it from
[ecosystem/marketplace#recover-kodeos](https://docs.kode.diy/ecosystem/marketplace#recover-kodeos). **This erases the whole device** —
apps, settings and storage. Never use `idf.py erase-flash` as a shortcut.


---

# Archivo: references/recipes.md

# Recipes

Short, compile-shaped snippets for the calls that do not have a complete
template. They assume `app_main()`, `kode_init()` and the Kconfig lines named
in each section.

## BLE peripheral

A GATT service of the app's own: one value a phone reads and subscribes to,
one the phone writes.

```c
#include <stdio.h>
#include <string.h>
#include "kode.h"

static const kode_ble_characteristic_t s_chars[] = {
    { "temp", "6e400002-b5a3-f393-e0a9-e50e24dcca9e", KODE_BLE_READ | KODE_BLE_NOTIFY },
    { "cmd",  "6e400003-b5a3-f393-e0a9-e50e24dcca9e", KODE_BLE_WRITE },
};
KODE_BLE_SERVICE("6e400001-b5a3-f393-e0a9-e50e24dcca9e", s_chars);

static void on_ble(const kode_event_t *e)
{
    if ( (NULL != e) && (NULL != e->source) && (0 == strcmp(e->source, "cmd")) )
    {
        kode_print("BLE wrote %d bytes", (int)e->value);
    }
}

void app_main(void)
{
    kode_init();
    (void)kode_event_add_listener(KODE_EVENT_BLE_WRITTEN, on_ble);
    (void)kode_ble_set_value("temp", "21.5", 4);

    uint32_t n = 0U;
    while ( true )
    {
        char text[16];
        (void)snprintf(text, sizeof(text), "%lu", (unsigned long)n++);
        (void)kode_ble_notify("temp", text, strlen(text));
        kode_delay(1000);
    }
}
```

Kconfig: `CONFIG_KODEOS_RADIO=y`, `CONFIG_BT_ENABLED=y`, `CONFIG_KODEOS_BLE=y`,
`CONFIG_KODEOS_BLE_CONSOLE=y`. A new pairing is refused in an app; a phone
bonded in kodeOS reconnects. A value is ≤`CONFIG_KODE_BLE_APP_VALUE_MAX` (244
by default), and a queued characteristic holds 8 values.

## HTTP with the app's own headers

```c
static const kode_http_header_t s_auth[] = {
    { "Authorization", "Bearer YOUR_TOKEN" },
    { "X-Api-Key",     "YOUR_KEY" },
    { NULL, NULL },
};

void app_main(void)
{
    kode_init();
    if ( !kode_wifi_connect("MyWiFi", "secret") )
    {
        kode_print("wifi: %s", kode_error());
        return;
    }

    const char *body = kode_http_get("https://api.example.com/me", s_auth);
    if ( NULL == body )
    {
        kode_print("GET: %s", kode_error());
        return;
    }
    kode_print("status %u: %s", (unsigned)kode_http_status(), body);

    const char *json = "{\"value\":42}";
    (void)kode_http_post("https://api.example.com/value", json, s_auth);
    kode_print("POST status %u", (unsigned)kode_http_status());
}
```

- `headers` is a `NULL`-name-terminated array; at most 8, 4000 bytes together.
- Pass `NULL` for no custom headers.
- A 404 is an answer; redirects are not followed; POST is JSON if the body
  starts `{`/`[`, else `text/plain`.
- Kconfig: `KODEOS_RADIO`, `KODEOS_WIFI`, `KODEOS_NET`.

## NFC: whole message, record by record

```c
uint8_t message[KODE_NFC_MESSAGE_MAX];
uint32_t len = 0U;

if ( kode_nfc_read_message(message, sizeof(message), &len, 3000) )
{
    for ( uint32_t i = 0U; ; ++i )
    {
        kode_nfc_record_t rec = kode_nfc_record(message, len, i);
        if ( !rec.ok )
        {
            break;
        }
        kode_print("record %lu: kind=%s len=%lu",
                   (unsigned long)i, rec.kind, (unsigned long)rec.len);
    }
}
else
{
    kode_print("nfc: %s", kode_error());
}
```

- Write a text or link: `kode_nfc_write(KODE_NFC_TEXT, "hello", 3000)`.
- Emulate a message: `kode_nfc_add_message_profile("contact", message, len)`,
  then `kode_nfc_emulate_start("contact")`.
- v0.1.6: text/link 255 B, message 491 B; v0.1.5 was 95 B.
- Kconfig: `KODEOS_NFC`.

## Audio: play, record, stream the microphone

```c
/* Play a WAV and wait until it is heard. 48 kHz, 16-bit, mono. */
(void)kode_audio_set(KODE_AUDIO_VOLUME, 80U);
(void)kode_audio_play("sd/hello.wav");

/* Record 10 s to a WAV; the folder must exist. */
(void)kode_audio_record_file("sd/rec.wav", 10000U);

/* Stream the microphone: 4,800 frames = 100 ms at 48 kHz. */
if ( kode_audio_mic_open() )
{
    int16_t frames[4800];
    for ( uint32_t i = 0U; i < 50U; ++i )   /* about 5 s */
    {
        uint32_t got = 0U;
        if ( !kode_audio_mic_read(frames, 4800U, 200U, &got) )
        {
            break;
        }
        /* process frames[0..got) */
    }
    (void)kode_audio_mic_close();
}
```

- The speaker and microphone share the codec: never at once.
- A microphone read that falls 5 s behind ends the stream
  (`KODE_AUDIO_MIC_LATE_MS`).
- v0.1.6 records up to 2 h, but memory is the real limit for the in-memory
  recorder (96 KB/s).

## IMU readout

```c
#include <math.h>
#include "kode.h"

void app_main(void)
{
    kode_init();
    (void)kode_screen_new("IMU");
    kode_widget_t accel = kode_screen_add_text("accel: -");
    kode_widget_t gyro  = kode_screen_add_text("gyro: -");
    kode_widget_t temp  = kode_screen_add_text("temp: -");

    while ( true )
    {
        kode_imu_t s = kode_imu_read();
        if ( isnan(s.accel_x) )
        {
            (void)kode_widget_set_text(accel, "accel: %s", kode_error());
            (void)kode_led_set_color(KODE_RED);
        }
        else
        {
            (void)kode_widget_set_text(accel, "X %+.2f Y %+.2f Z %+.2f g",
                                       (double)s.accel_x, (double)s.accel_y, (double)s.accel_z);
            (void)kode_widget_set_text(gyro, "gyro %+.0f %+.0f %+.0f dps",
                                       (double)s.gyro_x, (double)s.gyro_y, (double)s.gyro_z);
            (void)kode_widget_set_text(temp, "%.1f C", (double)s.temp);
            (void)kode_led_set_color(KODE_GREEN);
        }
        kode_delay(200);
    }
}
```

- A failed read returns `NAN`; test with `isnan()`.
- The IMU sleeps after 2 s without a read; waking takes ~200 ms.
- The axes are the chip's: screen facing you, x left, y down, z out.
- For a heading, `kode_mag_heading()`; calibrate first with
  `kode_mag_calibrate()` (60 s in v0.1.6).

## BLE HID mouse and keyboard

The board can advertise as a standard Bluetooth mouse, keyboard or both. The
choice is read once per boot when AO_Radio registers its GATT table: make
`kode_ble_hid_select()` the **first SDK call** in `app_main()`, before
`kode_init()` or anything that can start Bluetooth. It is not stored; call it
every boot. HID needs `CONFIG_KODEOS_BLE_CONSOLE_PAIRING=y` (every kind is
refused without it) and the console's pairing setup.

```c
#include <string.h>
#include "kode.h"

static void on_pair(const kode_event_t *e)
{
    if (strcmp(e->name, KODE_EVENT_BLE_PAIR_CODE) == 0)
    {
        /* e->text is six digits with leading zeroes; e->value is the passkey. */
        kode_print("BLE pair code: %s", e->text);
    }
    else
    {
        /* e->value: 1 bonded, 0 not. */
        kode_print("BLE pair done: bonded=%ld", (long)e->value);
    }
}

void app_main(void)
{
    /* First SDK call: records the kinds before Bluetooth starts. The call
     * then brings kode_init() up; calling kode_init() again is harmless. */
    if (!kode_ble_hid_select(KODE_BLE_HID_MOUSE | KODE_BLE_HID_KEYBOARD))
    {
        kode_print("HID select: %s", kode_error());
    }
    kode_init();

    if (!kode_event_add_listener(KODE_EVENT_BLE_PAIR_CODE, on_pair) ||
        !kode_event_add_listener(KODE_EVENT_BLE_PAIR_DONE, on_pair))
    {
        kode_print("pair listener: %s", kode_error());
    }

    if (kode_button_was_pressed("top"))
    {
        /* Opens a five-minute pairing window (starts when a device leaves). */
        if (!kode_ble_pair_open())
        {
            kode_print("pair open: %s", kode_error());
        }
    }

    if (kode_ble_hid_ready())
    {
        (void)kode_ble_hid_mouse(0U, 10, 0, 0);   /* buttons, dx, dy, wheel */
        (void)kode_ble_hid_click(0x01U);          /* left button */
        (void)kode_ble_hid_tap(0U, 4U);           /* usage 4 = 'a' */
        {
            const uint8_t keys[1] = { 4U };
            (void)kode_ble_hid_keys(0U, keys);    /* hold 'a' */
            (void)kode_ble_hid_keys(0U, NULL);    /* release all keys */
        }
    }
}
```

Task-layer API (`kode.h`), all non-blocking:

| Call | Notes |
|---|---|
| `bool kode_ble_hid_select(uint8_t kinds)` | `KODE_BLE_HID_MOUSE` (`0x01`), `_KEYBOARD` (`0x02`), both or 0. False if the table is already registered, a kind is invalid, or the firmware lacks pairing. |
| `bool kode_ble_hid_ready(void)` | True when a host is connected and takes reports of every chosen kind. Sets no error. |
| `bool kode_ble_hid_mouse(uint8_t buttons, int8_t dx, int8_t dy, int8_t wheel)` | One mouse report. `buttons`: bit 0 left, 1 right, 2 middle; `dx/dy/wheel` -127..127. |
| `bool kode_ble_hid_click(uint8_t buttons)` | Press + release, both queued or neither; at least one button. |
| `bool kode_ble_hid_keys(uint8_t modifiers, const uint8_t *keys)` | One keyboard report: up to 6 usage IDs (1..101) held down, copied; `NULL` releases all. Modifier bits: left Control first. |
| `bool kode_ble_hid_tap(uint8_t modifiers, uint8_t key)` | Press + release one key, both or neither; usage 4 is `a`. |
| `bool kode_ble_pair_open(void)` | Ask for a five-minute pairing window. False when Bluetooth is off, no HID kind was chosen, or the radio is busy. |

Limits and behaviour:

- Reports are queued for one BLE link; the ring holds
  `KODE_BLE_HID_RING_SLOTS` (16) reports. A full queue fails the call
  (`KODE_NO_RESOURCES` in the AO layer). A keyboard release report
  (`kode_ble_hid_keys(0, NULL)`) is never refused for a full ring; still send
  it after any held `keys()` report. `click()`/`tap()` use two slots, both or
  neither.
- A mouse report is 4 bytes, a keyboard report 8 bytes (modifiers, zero, six
  keys). The board takes one BLE link: while a host uses HID, the console and
  console phone cannot connect. A device bonded while HID was served is a host
  and never gets the console; a console phone bonded without HID never gets
  reports. Forget/re-pair to change role. A firmware serving no HID hangs up on
  a HID host.
- Pairing security is the console's: with
  `CONFIG_KODEOS_BLE_PAIRING_PASSKEY=y` (default) the host pairs with a
  six-digit passkey shown by the app via `ble_pair_code`; without it pairing is
  Just Works (encrypted, not authenticated). Kconfig help for pairing notes
  `CONFIG_BT_NIMBLE_SM_SC_ONLY=0`. The AO event `BLE_PAIR_SIG` also carries
  `KODE_SYS_BLE_PAIR_REFUSED` (a device asked outside the window); the task
  layer exposes only `ble_pair_code` and `ble_pair_done` events.
- Kconfig:
  `CONFIG_KODEOS_RADIO=y`, `CONFIG_BT_ENABLED=y`, `CONFIG_KODEOS_BLE=y`,
  `CONFIG_KODEOS_BLE_CONSOLE=y`, `CONFIG_KODEOS_BLE_CONSOLE_PAIRING=y`, and
  normally `CONFIG_KODEOS_BLE_PAIRING_PASSKEY=y`. Bluetooth on/off is the
  user's Settings switch; calls fail or wait for it to turn on.

AO layer (`kode_sys.h`): call `kode_sys_ble_hid_select(kinds)` **before**
`kode_init()`; subscribe with `kode_sys_ble_pair_subscribe(me)` in the AO's
initial transition; call `kode_sys_ble_pair_open()` on a button and handle
`BLE_PAIR_SIG`:

```c
case BLE_PAIR_SIG: {                       /* kode_sys_ble_pair_t = BlePairEvt */
    BlePairEvt const *p = Q_EVT_CAST(BlePairEvt);
    if (p->phase == KODE_SYS_BLE_PAIR_SHOW) {
        char code[7];
        (void)snprintf(code, sizeof(code), "%06u",
                       (unsigned)(p->passkey % 1000000U));
        KLOG_I("app", "pair code: %s", code);   /* show it on the glass */
    } else if (p->phase == KODE_SYS_BLE_PAIR_DONE) {
        KLOG_I("app", "pair done: %d",
               (p->outcome == KODE_SYS_BLE_PAIR_OK) ? 1 : 0);
    } else {
        /* KODE_SYS_BLE_PAIR_REFUSED: happened outside the open window. */
    }
    return Q_HANDLED();
}
```

AO report commands are `kode_sys_ble_hid_mouse(buttons, dx, dy, wheel)`,
`kode_sys_ble_hid_click(buttons)`, `kode_sys_ble_hid_keys(modifiers, keys)`,
`kode_sys_ble_hid_tap(modifiers, key)` and immediate
`kode_sys_ble_hid_ready()`; bit and limit constants are `KODE_SYS_BLE_HID_*`.
They return `KODE_OK` when queued, `KODE_DENIED` when the kind is not served or
no host subscribes, `KODE_NO_RESOURCES` when the ring is full.

## MQTT

Task-layer MQTT is in `kode.h`: connect, publish, subscribe and receive inbound
payloads as `mqtt_message` events (there is no callback API in v0.1.6). It needs
a Wi-Fi address first.

```c
#include "kode.h"

static void on_mqtt(const kode_event_t *e)
{
    /* e->source = topic; e->value = payload bytes; e->text = NUL-terminated
     * payload copy (at most 240 bytes). The event is already "mqtt_message". */
    kode_print("mqtt %s (%ld B): %s", e->source, (long)e->value, e->text);
}

void app_main(void)
{
    kode_init();
    if (!kode_wifi_connect("MyWiFi", "secret"))     /* or (NULL, NULL): remembered */
    {
        kode_print("wifi: %s", kode_error());
        return;
    }
    if (!kode_event_add_listener(KODE_EVENT_MQTT_MESSAGE, on_mqtt))
    {
        kode_print("listener: %s", kode_error());
        return;
    }
    if (!kode_mqtt_connect("mqtt://broker.example.com:1883"))
    {
        kode_print("mqtt connect: %s", kode_error());
        return;
    }
    if (!kode_mqtt_subscribe("kode/demo/cmd"))
    {
        kode_print("subscribe: %s", kode_error());
    }
    if (!kode_mqtt_publish("kode/demo/status", "online"))
    {
        kode_print("publish: %s", kode_error());
    }

    while (kode_mqtt_is_connected())
    {
        kode_delay(1000U);
    }
    (void)kode_mqtt_disconnect();
}
```

Task-layer calls and limits (`kode.h`):

| Call | Notes |
|---|---|
| `bool kode_mqtt_connect(const char *uri)` | `mqtt://host[:port]` or `mqtts://host[:port]`, ≤`KODE_MQTT_URI_LIMIT` (95) bytes. Blocks up to `KODE_MQTT_WAIT_MS` (20 s). No user/password arguments in this layer. `mqtts://` checks the certificate against the wall clock and fails while `kode_time_unix()` is -1. |
| `bool kode_mqtt_publish(const char *topic, const char *text)` | Queue/accept a publish; true is not delivery. Topic 1..`KODE_MQTT_TOPIC_LIMIT` (79) bytes; text ≤`KODE_MQTT_TEXT_LIMIT` (240) bytes; `""` sends none. Waits up to `KODE_MQTT_BUSY_MS` (5 s) for network queue room. |
| `bool kode_mqtt_subscribe(const char *topic)` | Ask the broker for a topic. Up to `KODE_MQTT_SUBS_LIMIT` (16) at once; AO_Net resubscribes after a reconnect. Messages arrive as the `mqtt_message` event (`KODE_EVENT_MQTT_MESSAGE`). |
| `bool kode_mqtt_unsubscribe(const char *topic)` | Stop receiving a topic; same length limit and queue wait. |
| `bool kode_mqtt_is_connected(void)` | Never waits; false while the Kode channel holds the client. |
| `bool kode_mqtt_disconnect(void)` | Leave the broker; blocks up to 20 s; credentials/remembered Wi-Fi are unaffected. |

- The standard layer listener runs in kodeOS's listener task, one event at a
  time, not in `app_main`; `kode_event_wait()` and settings calls are refused
  there, other `kode.h` calls are allowed, and shared state needs a lock. At
  most 32 listeners and 16 queued events exist across all events; a full event
  queue drops events (`KODE_LISTENERS_MAX`, `KODE_EVENT_QUEUE_DEPTH`).
- The event carries `e->source` (topic) and `e->text` (payload, up to 240 B);
  the AO event `MqttMsgEvt` additionally carries `topic_cut`, `data_cut` and
  `retained` (`topic[80]`, `len` ≤240, `data[240]`).
- Kconfig for task layer (same for AO layer):
  `CONFIG_KODEOS_RADIO=y`, `CONFIG_KODEOS_WIFI=y`, `CONFIG_KODEOS_NET=y`,
  `CONFIG_KODEOS_MQTT=y`, and **`CONFIG_KODEOS_CHANNEL=n`** because the Kode
  channel holds the one MQTT client (a connect otherwise fails busy).
  `CONFIG_KODEOS_WIFI_AUTOJOIN=y` optionally joins a remembered network at
  boot; `CONFIG_KODEOS_CONSOLE=y` is useful for `wifi_join` and `time set`.

AO layer (`kode_sys.h`; full request map in `references/kode-sys.md`):

```c
/* Initial transition of the AO: subscribe to the published state/messages. */
QActive_subscribe(&me->super, MQTT_STATE_SIG);
QActive_subscribe(&me->super, MQTT_MSG_SIG);

/* Once Wi-Fi has an address: commands post and return KODE_OK (accepted). */
(void)kode_sys_mqtt_connect("mqtt://broker.example.com:1883", NULL, NULL);

/* In the AO switch: */
case MQTT_STATE_SIG: {
    MqttStateEvt const *st = Q_EVT_CAST(MqttStateEvt);
    if (st->state == KODE_SYS_MQTT_STATE_UP) {
        (void)kode_sys_mqtt_subscribe("kode/demo/cmd");
        (void)kode_sys_mqtt_publish("kode/demo/status", "online", 6U);
    }
    return Q_HANDLED();
}
case MQTT_MSG_SIG: {
    MqttMsgEvt const *m = Q_EVT_CAST(MqttMsgEvt);
    /* m->topic, m->data[0..m->len); inspect m->topic_cut/m->data_cut/retained */
    return Q_HANDLED();
}
```

AO commands are `kode_sys_mqtt_connect(uri, user, pass)` (user <33,
pass <65 bytes incl. NUL; `NULL`/`""` anonymous),
`kode_sys_mqtt_disconnect()`, `kode_sys_mqtt_publish(topic, data, len)`
(payload cut to `KODE_MQTT_PAYLOAD_MAX`, 240), `kode_sys_mqtt_subscribe(topic)`,
`kode_sys_mqtt_unsubscribe(topic)`; URI <96, topic <80 bytes incl. NUL.
`kode_sys_mqtt_is_connected()` and `kode_sys_mqtt_status(&st)`
(`kode_sys_mqtt_status_t { state, err, answers, uri, channel }`) are immediate;
`MQTT_STATE_SIG` carries `MqttStateEvt { state, err, uri }`. Subscribe only
once UP (or from the UP handler); AO_Net resubscribes up to 16 topics after a
reconnect. Messages are published to `MQTT_MSG_SIG`; a subscriber must not
block and must size its queue for the broker's bursts — a full QP queue is an
assert, not a drop. AO_Net is at priority `KODE_PRIO_NET` (2); an app AO at
`KODE_PRIO_USER_LOW` (1) is below it and needs a deeper queue. `kode_mqtt_*`
blocks and must not be called from an AO.

## RFID: write a T5577 and emulate a tag

Task layer (`kode.h`) uses five-byte EM4100 IDs such as `"01:02:03:04:05"`
(`:`, `-` and space separators optional). No Kconfig option is needed; AO_Rfid
starts when the app calls one of these doors. A missing antenna board cannot be
detected: a read simply times out.

```c
#include "kode.h"

void app_main(void)
{
    kode_init();

    kode_tag_t tag = kode_rfid_read_id(3000U);
    if (!tag.ok)
    {
        kode_print("no card: %s", kode_error());
        return;
    }
    kode_print("read %s (%s)", tag.id, tag.name);

    /* Clone the ID onto a T5577. Put the T5577 on the antenna BEFORE this
     * call: the write starts at once, then reads back; it does not search. */
    if (!kode_rfid_write(tag.id, 10000U))
    {
        kode_print("write: %s", kode_error());   /* not a T5577? no tag? */
    }
    else
    {
        kode_print("T5577 written and verified");
    }

    /* Present the Dot as an EM4100 tag at RF/64 until stopped. */
    if (!kode_rfid_emulate_start("01:02:03:04:05"))
    {
        kode_print("emulate: %s", kode_error());
    }
    else
    {
        kode_delay(10000U);
        if (!kode_rfid_emulate_stop())
        {
            kode_print("emulate stop: %s", kode_error());
        }
    }
}
```

- Signatures: `kode_tag_t kode_rfid_read_id(uint32_t ms)`;
  `bool kode_rfid_write(const char *id, uint32_t ms)`;
  `bool kode_rfid_emulate_start(const char *id)`;
  `bool kode_rfid_emulate_stop(void)`.
- A read loops windows for up to `ms` (field up while reading; read never
  boosts VO4). A write writes to a T5577, boosts VO4 to 3.3 V for the write,
  and reads back up to four windows; `ms` is the facade wait/deadline (field
  kept up at most one minute; 0 writes none). `KODE_TIMEOUT` on a write means
  the tag did not take the ID; `KODE_DENIED` means the front end is busy or the
  Dot is emulating. A call that finds the front end held waits up to
  `KODE_RFID_BUSY_MS` (5 s).
- Emulation starts as an EM4100 tag at RF/64, raises no field of its own, and
  drives `RFID_PULL` for as long as it plays; `kode_rfid_emulate_start()`
  replaces an already playing tag. While emulating, reads and writes fail; call
  `kode_rfid_emulate_stop()` first. The task-layer stop returns true when
  nothing plays any more (including when none played); if the front end is
  still releasing it returns false with an error telling you to call stop
  again. Emulation raises no field; a read or write's 125 kHz carrier uses one
  of the P4's four PWM timers (with expansion-header PWM: keep to at most three
  distinct frequencies and seven pins while reading/writing).
- AO layer (`kode_sys.h`; see `references/kode-sys.md`):
  `kode_sys_rfid_read(me, ms)` -> `RFID_OP_RSP_SIG`
  (`RfidOpRspEvt { write=false, rc, id[5], rf_div }`);
  `kode_sys_rfid_write(me, id, ms)` -> `RFID_OP_RSP_SIG`
  (`write=true`, `rc=KODE_OK` when read-back matched; `id` is copied and written
  back, `id[5]` most-significant nibble first);
  `kode_sys_rfid_emulate_start(me, id)` -> `RFID_EMU_RSP_SIG`
  (`RfidEmuRspEvt { rc, stop=false }`);
  `kode_sys_rfid_emulate_stop(me)` -> `RFID_EMU_RSP_SIG` (`stop=true`).
  Only the AO that started emulation may stop it (`KODE_DENIED` if another
  opened it or none plays; the tag plays on). `kode_sys_rfid_is_emulating()`
  is immediate. A request while the front end is busy answers `KODE_DENIED`;
  the AO layer never blocks the AO step.

## Infrared: NEC, raw capture and replay

Needs `CONFIG_KODEOS_RADIO=y` (the IR block is wired to the ESP32-C5). Only NEC
is decoded/encoded by the protocol calls; everything else is raw timing.

```c
#include "kode.h"

void app_main(void)
{
    kode_init();

    if (!kode_ir_send("nec", 0x1234U, 0x0001U))
    {
        kode_print("NEC send: %s", kode_error());
    }

    /* Wait up to 2 s for one frame; us[] holds mark/space durations in us. */
    const kode_ir_raw_t *raw = kode_ir_receive_raw(2000U);
    if (raw->count > 0U)
    {
        kode_print("heard %lu durations at %lu Hz",
                   (unsigned long)raw->count, (unsigned long)raw->carrier_hz);
        /* Replay with an explicit carrier; 38 kHz is the board's receiver. */
        if (!kode_ir_send_raw(raw->us, raw->count, 38000U))
        {
            kode_print("raw send: %s", kode_error());
        }
    }

    /* Capture up to 32 signals in the background to a text file, then replay
     * them 100 ms apart. The folder (here "sd") must exist. */
    if (kode_ir_capture_start("sd/key.ir"))
    {
        kode_delay(5000U);
        (void)kode_ir_capture_stop();
        (void)kode_ir_send_file("sd/key.ir");
    }
}
```

Task-layer calls and limits (`kode.h`):

| Call | Notes |
|---|---|
| `bool kode_ir_send(const char *protocol, uint32_t address, uint32_t command)` | Blocks until sent; only `"nec"` (any case); address/command 0..65535; 38 kHz carrier. |
| `kode_ir_code_t kode_ir_receive(uint32_t ms)` | Wait up to `ms` (or `KODE_FOREVER`) for a frame. Returns `{ ok, protocol[8], address, command }`; non-NEC frames return `ok=true` with `protocol="unknown"`. |
| `kode_ir_code_t kode_ir_last(void)` | Last frame heard, without waiting. |
| `const kode_ir_raw_t *kode_ir_receive_raw(uint32_t ms)` | Wait for a frame; result is task-owned and valid until the next raw read. `{ uint32_t count; uint32_t carrier_hz; uint16_t us[512]; }`; `carrier_hz` is 38000 when a frame arrives (the receiver cannot measure it) and 0 when nothing was heard; `us` is mark, space, mark, …; `count=0` on timeout/failure. |
| `bool kode_ir_send_raw(const uint16_t *us, uint32_t n, uint32_t carrier_hz)` | `n` 1..`KODE_IR_RAW_MAX` (512 durations = 256 marks/spaces); each ≤`KODE_IR_DURATION_MAX_US` (32767 µs); frame ≤`KODE_IR_FRAME_MAX_MS` (1500 ms, zero space counted as 32767 µs); carrier 20000..2000000 Hz. Odd `n` ends on a mark. |
| `bool kode_ir_capture_start(const char *path)` | Background capture of the first `KODE_IR_FILE_SIGNALS_MAX` (32) signals; `path` is `"sd/..."` or `"flash/..."` ≤`KODE_FILE_WRITE_PATH_MAX`, folder must exist. While capturing, reads fail at once; sends still work. |
| `bool kode_ir_capture_stop(void)` | Ends capture and writes the text file (`# kode ir capture v1`, blank line, `nec 0x… 0x…` or `raw <carrier>` + durations); blocks ~0.5 s. On write failure the capture is kept; fix and stop again. |
| `bool kode_ir_send_file(const char *path)` | Reads/validates the whole file before sending anything; sends all signals in order, `KODE_IR_FILE_GAP_MS` (100 ms) apart; a raw frame >1500 ms is not sent and the send ends there. Captured frames replay at 38 kHz. |

- Limits and receiver behaviour: raw receiver captures up to 256 symbols
  (`KODE_IR_RX_MAX_SYMBOLS`, exposed as 512 durations); a gap >12 ms splits
  frames; sending suppresses the receiver for the frame time + 120 ms so the
  unit does not hear its own echo. `kode_ir_last()` still holds the last frame
  the receiver produced.
- A call that finds the path busy waits `KODE_IR_BUSY_MS` (5 s); the first
  call of a boot waits for the C5 link to come up. Without `CONFIG_KODEOS_RADIO`
  every `kode_ir_*` call fails with `"this firmware has no infrared"`.
- AO layer (`kode_sys.h`; details in `references/kode-sys.md`):
  `kode_sys_ir_send_nec(addr, cmd)` is a command (no answer; `uint16_t` args);
  `kode_sys_ir_send_raw(me, sym, n, carrier_hz)` answers `IR_SEND_RAW_RSP_SIG`
  (`StatusRspEvt { rc }`; `sym` is `kode_sys_ir_symbol_t` = `IrSymbol
  { uint16_t mark_us, space_us }`, `n` 1..256, lent until answer);
  `kode_sys_ir_capture(me, out, cap, ms)` answers `IR_CAPTURE_RSP_SIG`
  (`{ rc, n }`, `out` lent, at most 256 symbols, `ms` capped at 10 minutes);
  `kode_sys_ir_last(me)` answers `IR_LAST_RSP_SIG` (`{ rc, have, frame }`,
  `kode_sys_ir_frame_t` = `IrFrame { uint16_t addr, cmd, symbols; bool nec }`).
  Heard frames are published as `IR_RX_SIG` (`IrRxEvt { addr, cmd, symbols, nec }`)
  to AOs subscribed to it, or as `KODE_EVENT_IR_RECEIVED` to task-layer
  listeners.

## Speaker stream

The task layer (`kode.h`) has a streaming speaker API as well as the whole-WAV
calls above. Everything is **48 kHz, 16-bit**; mono (`channels=1`) or stereo
left-right pairs (`channels=2`) which play as their mono mean.

```c
#include "kode.h"

#define STREAM_CHUNK_FRAMES 480U   /* 10 ms mono at 48 kHz */

void app_main(void)
{
    kode_init();
    (void)kode_audio_set(KODE_AUDIO_VOLUME, 80U);

    if (!kode_audio_stream_open(1U))        /* 1 mono, 2 stereo pairs */
    {
        kode_print("stream open: %s", kode_error());
        return;
    }

    int16_t frames[STREAM_CHUNK_FRAMES];
    for (uint32_t i = 0U; i < 100U; ++i)
    {
        for (uint32_t n = 0U; n < STREAM_CHUNK_FRAMES; ++n)
        {
            frames[n] = 0;                 /* put 48 kHz mono samples here */
        }
        uint32_t taken = 0U;
        if (!kode_audio_stream_write(frames, STREAM_CHUNK_FRAMES, 200U, &taken))
        {
            kode_print("stream write: %s (taken %lu)",
                       kode_error(), (unsigned long)taken);
            break;
        }
    }
    (void)kode_audio_stream_close();
}
```

- Signatures (`kode.h`, tasks only; they block):
  `bool kode_audio_stream_open(uint8_t channels)`,
  `bool kode_audio_stream_write(const int16_t *frames, uint32_t count, uint32_t ms, uint32_t *taken)`,
  `bool kode_audio_stream_close(void)`.
- `open(1)` takes mono samples; `open(2)` takes left-right pairs and plays
  their mean. `write()` blocks only while the stream is full, up to `ms`
  (`ms=0` takes what fits and returns); it holds **200 ms** of sound
  (`KODE_SYS_AUDIO_STREAM_FRAMES` = 9600 frames). `taken` reports how many
  frames went in. One task writes at a time.
- The open stream holds the codec exclusively: every other sound or recording
  is refused at once with `"audio is busy: a stream is open"`. A stream left
  `KODE_AUDIO_STREAM_IDLE_MS` (10 s) without a write that put frames in is
  closed automatically; the next write says so. `close()` blocks until the ring
  drains and has been heard. The speaker and microphone share the codec and
  never run at once. Ramp the last ~10 ms of synthesized audio to zero to avoid
  a click.
- Kconfig: no audio-specific option is required; AO_Audio is linked when an
  audio call is named. The speaker amplifier is enabled by the C5: with
  `CONFIG_KODEOS_RADIO=n` the first ~1.5 s of sound after app start is lost
  (wait about 2 s before the first stream); with `CONFIG_KODEOS_C5_HOLD=y` the
  first open waits for the C5 to boot (about 600 ms).
- AO layer (`kode_sys.h`; full answer map in `references/kode-sys.md`):
  `kode_sys_audio_stream_open(me)` is a request answered by
  `AUDIO_STREAM_OPEN_RSP_SIG` (`kode_sys_audio_answer_t` = `AudioDoneEvt { rc,
  frames }`); `kode_sys_audio_stream_write(me, frames, n, channels, &taken)` is
  immediate and may be called from the opener AO or its own task with `channels`
  `KODE_SYS_AUDIO_CHANNELS_MONO` or `_STEREO`, returning `KODE_OK`,
  `KODE_TIMEOUT` (partial, `taken`) or `KODE_DENIED` (wrong AO/bad arg);
  `kode_sys_audio_stream_close(me)` is a request answered by
  `AUDIO_STREAM_CLOSE_RSP_SIG`. Only the AO that opened the stream writes and
  closes it; AO_Audio closes after 10 s without a write that put frames in and
  the next write returns `KODE_DENIED`.

## Low power and rest

Task layer (`kode.h`): `kode_rest()` / `kode_rest_end()` for named parts, and
`kode_power_off()` for deep sleep. There is **no `kode_power_sleep()`** in
`kode.h` v0.1.6: request ASLEEP with the extended-layer command
`kode_sys_power_sleep()` (callable from a task or an AO). All three board
states need `CONFIG_KODE_LOWPOWER=y`, which depends on `CONFIG_KODEOS_RADIO=y`.
The current docs power page requires these five lines even if the app does not
use Bluetooth:

```ini
CONFIG_KODE_LOWPOWER=y
CONFIG_KODEOS_RADIO=y
CONFIG_BT_ENABLED=y
CONFIG_KODEOS_BLE=y
CONFIG_KODEOS_BLE_CONSOLE=y
```

`CONFIG_KODE_LOWPOWER_IDLE` (default y with lowpower) lets AO_LowPower send the
board to ASLEEP after `sleep_after` of idle time; KodeOS disables it. Without
`CONFIG_KODE_LOWPOWER`, `kode_rest()` returns false with a `kode_error()` naming
the lowpower option, `kode_sys_rest()`/`kode_sys_power_sleep()` return
`KODE_DENIED` and log `low power not built`, and `kode_power_off()` is refused.

```c
#include "kode.h"
#include "kode_sys.h"   /* for kode_sys_power_sleep() and the LOWPOWER_* events */

void app_main(void)
{
    kode_init();

    /* Rest named parts while the board stays AWAKE. PANEL implies SCREEN and
     * TOUCH; RADIO needs SOUND beside it; CPU needs the screen at rest and no
     * USB cable. Use wake=NULL for buttons only. */
    const kode_rest_wake_t wake = {
        .touch = false,       /* refused if TOUCH or PANEL is at rest */
        .pin = 8U,            /* J3 IO8..IO21; must be free/no listener */
        .pin_level = false,   /* wake on low level */
        .after_ms = 30000U,   /* wake after 30 s; 0 = none */
    };
    uint32_t parts = KODE_REST_SCREEN | KODE_REST_PANEL | KODE_REST_TOUCH |
                     KODE_REST_SOUND | KODE_REST_RADIO | KODE_REST_CPU;

    if (!kode_rest(parts, &wake))
    {
        kode_print("rest: %s", kode_error());
    }
    else
    {
        /* With KODE_REST_CPU the system clock stops; wait for a button/wake
         * with kode_event_wait(), not by polling the board. */
        kode_event_t ev;
        (void)kode_event_wait(KODE_EVENT_BUTTON_TOP_PRESSED, 60000U, &ev);
        if (kode_rest_end()) {
            kode_print("rest ended");
        } else {
            kode_print("rest end: %s", kode_error());
        }
    }

    /* ASLEEP: extended-layer command; outcome appears on LOWPOWER_STATE_SIG
     * (or LOWPOWER_REFUSED_SIG if a cable/owner refuses). Returns at once. */
    (void)kode_sys_power_sleep();

    /* Later, on a user action, OFF: deep sleep, only BOT wakes; on battery
     * kode_power_off() does not return, on USB it returns false and leaves
     * the board running. */
    if (!kode_power_off()) {
        kode_print("off refused: %s", kode_error());
    }
}
```

- `bool kode_rest(uint32_t parts, const kode_rest_wake_t *wake)` blocks until
  every named part has answered, up to `KODE_REST_BOUND_MS` (37000 ms): each
  owner gets 3 s per step, and a busy owner is asked again every 1 s for up to
  10 s from the call. `bool kode_rest_end(void)` brings them back. Return true
  only when every named part rested/returned; false leaves already-rested parts
  at rest and sets `kode_error()` to the failing part. One asker at a time.

| Part mask (`kode.h`) | `kode_sys.h` constant | Bit | Meaning |
|---|---|---|---|
| `KODE_REST_SCREEN` | `KODE_SYS_REST_SCREEN` | `0x01` | Panel in sleep-in, link down (as `kode_display_sleep(true)`). Held until end. |
| `KODE_REST_PANEL` | `KODE_SYS_REST_PANEL` | `0x02` | Panel supply off; automatically also takes screen and touch. Held until end. |
| `KODE_REST_TOUCH` | `KODE_SYS_REST_TOUCH` | `0x04` | Touch auto-sleep, no interrupt; reports nothing. Held until end. |
| `KODE_REST_SOUND` | `KODE_SYS_REST_SOUND` | `0x08` | Amplifier off/codec closed once; next sound brings it back. Never reported at rest. |
| `KODE_REST_CARD` | `KODE_SYS_REST_CARD` | `0x10` | Card unmounted/unpowered once; next file brings it back. Never reported at rest. |
| `KODE_REST_RADIO` | `KODE_SYS_REST_RADIO` | `0x20` | C5 sleeps between wakes, Wi-Fi/BT sessions kept; needs `SOUND` in the same request; scans refused while resting. Held until end. |
| `KODE_REST_CPU` | `KODE_SYS_REST_CPU` | `0x40` | P4 light-sleeps when every task is idle; needs screen at rest and no USB cable. Ends at first wake. |

- Parts go down in the order sound, card, touch, screen, panel, radio, CPU, and
  come back CPU, radio, panel, screen, touch. With `CPU` the QP tick and
  `QTimeEvt`s stop, so finish file/network work first. Wake sources besides
  every button: `wake.touch` (not with touch/panel at rest), `wake.pin` +
  `wake.pin_level` (J3 IO8..21, must be free or input with no interrupt; after
  wake the pin returns to free or its prior input/pull), and `wake.after_ms`
  from return. A USB cable, console line, MQTT message and battery protection
  also end the CPU part; `off_after` keeps counting and can switch the board
  OFF. A wake ends only the CPU part; the other parts stay away until
  `kode_rest_end()`. Calling `kode_rest()` again adds parts/wake sources and
  lets the CPU sleep again. `kode_display_sleep(false)` wakes a rested
  display and makes `KODE_REST_CPU` refused until the screen rests again.
- `kode_power_off()`: deep sleep; needs `CONFIG_KODE_LOWPOWER=y`; runs an
  owner-rest round with up to `KODE_LOWPOWER_ORDER_MS` grace (10 s); refused
  while USB is connected; on battery it does not return. BOT wakes from OFF
  (hold about 1 s for the boot gate). It does not enter battery ship mode
  (console `ship_mode` only).
- ASLEEP (`kode_sys_power_sleep()`): light sleep with radios kept, screen dark
  showing the minute; wakes on BOT/TOP, a BLE/Kode-channel/MQTT message, a
  console line, a cable, an owner's time or an AWAKE request; after `off_after`
  it can proceed to OFF. `kode_sys_power_off()` is the non-blocking OFF command.
  Outcomes are published as `LOWPOWER_STATE_SIG` (`LowPowerStateEvt { state,
  cause, prev }`, states `KODE_LP_AWAKE`, `_ASLEEP`, `_OFF`, `_DARK`) or
  `LOWPOWER_REFUSED_SIG` (`LowPowerRefusedEvt { src, why }`); a USB cable
  refuses with `cable: external power`.

AO layer (`kode_sys.h`; full map in `references/kode-sys.md` and
<https://docs.kode.diy/sdk/kaos/part-rest>):

```c
/* Commands to AO_LowPower. Subscribe in the AO's initial transition:
 * QActive_subscribe(&me->super, LOWPOWER_PART_SIG); */
(void)kode_sys_rest(KODE_SYS_REST_SCREEN | KODE_SYS_REST_CPU,
                    &(const kode_sys_rest_wake_t){ .after_ms = 30000U });

case LOWPOWER_PART_SIG: {
    LowPowerPartEvt const *p = Q_EVT_CAST(LowPowerPartEvt);
    if (p->what == KODE_LP_PART_ANSWER) {
        /* p->rc, p->parts (KODE_LP_PART_* still at rest), p->why */
    } else if (p->what == KODE_LP_PART_WOKE) {
        /* p->cause: KODE_LP_WAKE_*; other parts stay at rest */
    }
    return Q_HANDLED();
}
```

`kode_sys_rest(parts, wake)` / `kode_sys_rest_end()` are commands: `KODE_OK`
means the request was posted and exactly one `LOWPOWER_PART_SIG` with
`what == KODE_LP_PART_ANSWER` follows; its `rc` is `KODE_OK` or `KODE_DENIED`
with `why` such as `rest: underway`, `radio: needs sound at rest`,
`cpu: needs the screen at rest` or `cable: external power`. `KODE_OK` is not
the outcome and `KODE_LP_PART_WOKE`/`KODE_LP_PART_TAKEN` can also arrive
unasked. The immediate return is `KODE_DENIED` in a build without
`CONFIG_KODE_LOWPOWER`, and `KODE_NO_RESOURCES` if the queue margin/pool is
full. The wake struct is `kode_sys_rest_wake_t { bool touch; uint8_t pin;
bool pin_level; uint32_t after_ms; }`. `LOWPOWER_PART_SIG` is published;
`LowPowerPartEvt` fields are `what, rc, parts, cause, src, why` (`why` is
`"part: reason"` on refusal). `kode_sys_power_sleep()`/`kode_sys_power_off()`
are commands whose outcome is published as `LOWPOWER_STATE_SIG` or
`LOWPOWER_REFUSED_SIG`.

## Complete projects

| Folder | What it adds |
|---|---|
| `assets/app_minimal_c/` | widgets, buttons, LED |
| `assets/app_canvas/` | full-glass canvas |
| `assets/app_lvgl_ui/` | `kscreen` + `kui` sheet |
| `assets/app_imu/` | IMU readout |
| `assets/app_camera/` | Camera: button-triggered JPEG |
| `assets/app_mesh/` | Mesh: receive-only LoRa |
| `assets/app_robotics/` | Robotics: watchdog-fed motor demo |
| `assets/app_fck/` | F*CK: passive Wi-Fi/BLE survey |


---

# Archivo: references/standard-api.md

# The standard API (`kode.h`)

Source: <https://docs.kode.diy/sdk/kode>, [device/*](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/official.md), and `kode.h` v0.1.6.

`kode.h` is for **tasks**: `app_main()` or a task you create. Every call blocks
until the owner answers. A call from an Active Object or an ISR is refused, and
`kode_error()` says to use `kode_sys_*` instead.

A failed call returns `false`, `NULL`, `NAN`, `0` or an empty struct, depending
on its type. `kode_error()` returns a short English reason, valid until the
task's next `kode.h` call, and `""` when nothing failed.

## What changed in v0.1.6 (3 Dec 2026)

These are the differences from v0.1.5 that break code or change a limit:

- **J3 pins are IO8–IO21**, not 1–14: `kode_pin_*`, `kode_i2c_/spi_/uart_begin`
  and `kode_sys_exp_*` take the IO number printed on the case. The pin events
  are `pin_8_changed` … `pin_21_changed`.
- **HTTP headers**: `kode_http_get(url, headers)`, `kode_http_post(url, body,
  headers)`, `kode_http_get_range(..., headers)`. Pass `NULL` for none.
- **NFC limits** rise to 255 B of text/link, 256 field, 491 B of message; new
  `kode_nfc_read_message/record/add_message_profile`.
- **Audio** records up to 2 h (`KODE_AUDIO_RECORD_MAX_MS`) and has a microphone
  stream (`kode_audio_mic_open/read/close`).
- **Files**: listing names are 96 B with `name_cut`; a whole-file write path is
  87 B with the NUL (`KODE_FILE_WRITE_PATH_MAX`).
- **New**: `kode_draw_pixels`, `kode_jpeg_encode/decode` (`CONFIG_KODE_JPEG`),
  `kode_led_set_max_current`, `pin_power_5v_cut`, and name constants
  (`KODE_BUTTON_*`, `KODE_EVENT_*`, `KODE_IMU_*`, `KODE_MAG_*`,
  `KODE_HAPTIC_*`, `KODE_IR_*`, `KODE_NFC_*`).
- `KODE_MAG_CALIBRATE_MS` is 60 s.

## Status codes

`kode_status_t` (`kode_defs.h`):

| Value | Meaning |
|---|---|
| `KODE_OK` | Worked |
| `KODE_ERROR` | Failed, no more specific code |
| `KODE_TIMEOUT` | Far end did not answer in time |
| `KODE_DENIED` | Refused: bad argument, wrong state, busy, or owner not built |
| `KODE_NO_RESOURCES` | No memory, slot or handle |
| `KODE_IO_ERROR` | Device refused the operation |
| `KODE_EXISTS` | Name already taken / already open |
| `KODE_NOT_DIR` | A path component is not a folder |
| `KODE_IS_DIR` | Path is a folder, call wanted a file |

`KODE_DENIED` on an NVS/setting read is normal: nothing was stored. It also
means "try again later" for busy owners.

## System, time, identity

```c
void        kode_delay(uint32_t ms);              /* under 1 tick only yields */
uint32_t    kode_uptime_ms(void);                 /* wraps ~49 days */
int64_t     kode_time_unix(void);                 /* seconds UTC; -1 if unset */
bool        kode_time_local(kode_time_t *out);    /* board's zone */
const char *kode_device_id(void);                 /* serial, never NULL */
void        kode_exit(void);                      /* back to KodeOS; no return */
void        kode_print(const char *fmt, ...);     /* one line, ≤199 bytes */
uint32_t    kode_random(uint32_t min, uint32_t max); /* both ends included */
```

```c
typedef struct {
    uint16_t year;    /* 2026 */
    uint8_t  month;   /* 1-12 */
    uint8_t  day;     /* 1-31 */
    uint8_t  hour;    /* 0-23 */
    uint8_t  minute;  /* 0-59 */
    uint8_t  second;  /* 0-59, 60 leap */
    uint8_t  weekday; /* 0=Sunday */
} kode_time_t;
```

## Buttons

Names: `"up"`, `"down"`, `"left"`, `"right"`, `"top"` (Action), `"bottom"`
(Back), any case. Any other name fails and `kode_error()` names it.

```c
bool          kode_button_is_pressed(const char *name);
bool          kode_button_was_pressed(const char *name);
uint32_t      kode_button_get_presses(const char *name);
kode_buttons_t kode_button_read_all(void);
```

```c
typedef struct { bool up, down, left, right, top, bottom; } kode_buttons_t;
```

`was_pressed()` and `get_presses()` share one count per button with every
task: asking consumes the news. Read from one task, or use `is_pressed()`.

Presses are debounced at 30 ms. A round button held 600 ms produces
`button_top_held` / `button_bottom_held`. **Back held 3 s always returns to
KodeOS**; Back + Left 2 s is the hardware reset.

## Events

```c
typedef struct {
    const char *name;   /* "button_top_pressed" */
    const char *source; /* who sent it; "" if none */
    int32_t     value;  /* numeric payload; 0 if none */
    const char *text;   /* text payload; "" if none */
    int16_t     x, y;   /* touch only */
} kode_event_t;

typedef void (*kode_listener_t)(const kode_event_t *e);

bool kode_event_add_listener(const char *event, kode_listener_t fn);
bool kode_event_remove_listener(const char *event, kode_listener_t fn);
bool kode_event_wait(const char *event, uint32_t ms, kode_event_t *out);
```

Listeners run one at a time in the standard layer's own AO task, in event
order. Up to 32 listeners; queue depth 16; a listener may call anything except
`kode_event_wait()`. Strings are valid until the listener returns.

Names (`<name>` in any case):

| Event | Source / value / text |
|---|---|
| `button_<name>_pressed`, `_released` | — |
| `button_top_held`, `button_bottom_held` | after 600 ms |
| `touch_pressed`, `touch_moved`, `touch_released` | x, y in glass pixels |
| `battery_low` | percent when below 15 %, re-arms 5 % higher |
| `wifi_connected`, `wifi_lost` | — |
| `mqtt_message` | source topic, text payload, value length |
| `ir_received` | source `"NEC"`, value command, text address |
| `nfc_tag` | text UID |
| `pin_<n>_changed`, n=8..21 | new level, read 30 ms after the edge |
| `pin_power_5v_cut` | source `"cell"`, `"fault"` or `"off"`; value cell mV |
| `ble_connected`, `ble_disconnected` | — |
| `ble_written` | source characteristic name, text bytes |
| `ble_taken` | source characteristic, value remaining queued |
| `ble_pair_code` | value code, text zero-padded 6 digits |
| `ble_pair_done` | value 1 bonded, 0 not |

Some events (IR, Wi-Fi, touch, BLE) have no other call that links their owner.
Use the constants so the owner is linked: `KODE_EVENT_IR_RECEIVED`,
`KODE_EVENT_WIFI_CONNECTED`, `KODE_EVENT_WIFI_LOST`,
`KODE_EVENT_TOUCH_PRESSED/MOVED/RELEASED`, `KODE_EVENT_BLE_*`.

v0.1.6 adds named constants for every event and every text name: `KODE_BUTTON_*`,
`KODE_EVENT_BUTTON_*`, `KODE_EVENT_PIN_*`, `KODE_IMU_*`, `KODE_MAG_*`,
`KODE_HAPTIC_*`, `KODE_IR_*`, `KODE_NFC_*`. Prefer them over string literals.
The pin events are `pin_8_changed` … `pin_21_changed`; v0.1.5 used 1–14.

The first event call starts the standard layer's AO at priority 3
(`KODE_PRIO_USER_GUI`); an app's own AO cannot then take that level. So:
either use events, or use `kscreen` at that level, not both.

## Colours and LED

```c
typedef uint32_t kode_color_t;               /* 0xRRGGBB */
kode_color_t kode_rgb(uint8_t r, uint8_t g, uint8_t b);

bool kode_led_set_color(kode_color_t c);
bool kode_led_set_rgb(uint8_t r, uint8_t g, uint8_t b);
bool kode_led_off(void);
bool kode_led_toggle(void);

/* v0.1.6: current of a colour at level 255; 5 mA default, 24 mA max. */
bool kode_led_set_max_current(uint32_t ma);   /* KODE_LED_CURRENT_*_MA */
```

Palette in `kode_colors.h` (through `kode.h`):

| Macro | Value | Use |
|---|---|---|
| `KODE_BLACK` | `0x000000` | AMOLED page |
| `KODE_SOFT_BLACK` | `0x191919` | dark ink/surface |
| `KODE_LIGHT_GREY` | `0xDED7CD` | primary text |
| `KODE_GREY` | `0xC2BAB3` | secondary text, borders |
| `KODE_YELLOW` | `0xFFAC00` | accent / warning |
| `KODE_BLUE` | `0x028AC2` | Kody Blue, connections |
| `KODE_DARK_GREY` | `0x212121` | row surface |
| `KODE_CHARCOAL` | `0x2A2A2A` | control at rest |
| `KODE_WARM_GREY` | `0x5C5A56` | track / disabled |
| `KODE_GREEN` | `0x31C45A` | OK |
| `KODE_LIGHT_GREEN` | `0x67EA94` | charging / paired |
| `KODE_DEEP_RED` | `0xC9303D` | destructive |
| `KODE_WHITE` | `0xFFFFFF` | white |
| `KODE_RED`, `KODE_MAGENTA`, `KODE_CYAN`, `KODE_PURE_GREEN`, `KODE_PURE_BLUE`, `KODE_PURE_YELLOW` | pure LED colours |

The LED is 5 mA per channel by default and looks dim in daylight; v0.1.6's
`kode_led_set_max_current()` takes it to 24 mA (white then draws 72 mA). To match a
screen colour, gamma-correct: `255 * powf(level / 255.0f, 2.2f)`.

## Display and touch (simple screen)

> **v0.1.6 only:** upstream `develop` (16 Dec, PRs #396–#398) has unreleased
> `kode_screen` additions (several screens, widget placement, new widgets,
> `kode_screen_wait_frame()`, the `kstage` node stage). They are not in
> v0.1.6 or the docs site; see `references/versions.md`.

```c
bool kode_display_set_brightness(uint8_t pct);  /* 0, or 5..100; not stored */
bool kode_display_sleep(bool sleep);            /* waits up to 2 s */
bool kode_touch_read(int16_t *x, int16_t *y);   /* true while a finger is down */
```

Screen calls need the `kode_screen` component in `idf_component.yml` **and**
`CMakeLists.txt`.

```c
bool          kode_screen_new(const char *title);       /* NULL/"" = no header */
kode_widget_t kode_screen_add_text(const char *text);
kode_widget_t kode_screen_add_value(const char *number, const char *unit);
kode_widget_t kode_screen_add_button(const char *label);
kode_widget_t kode_screen_add_image(const char *path);
bool          kode_widget_set_text(kode_widget_t w, const char *fmt, ...);
bool          kode_widget_set_color(kode_widget_t w, kode_color_t c);
bool          kode_widget_was_pressed(kode_widget_t w);
```

Widgets are stacked top-to-bottom, centred. Up to 32 widgets, 4 canvases,
4 images per screen.

```c
#define KODE_WIDGETS_MAX       32U
#define KODE_WIDGET_TEXT_MAX   128U
#define KODE_VALUE_NUMBER_MAX  10U
#define KODE_VALUE_UNIT_MAX    16U
#define KODE_BUTTON_LABEL_MAX  32U

kode_canvas_t kode_screen_add_canvas(uint32_t width, uint32_t height);
bool kode_canvas_fill(kode_canvas_t c, kode_color_t color);
bool kode_draw_pixel (kode_canvas_t c, int32_t x, int32_t y, kode_color_t color);
bool kode_draw_line  (kode_canvas_t c, int32_t x0, int32_t y0, int32_t x1, int32_t y1, kode_color_t color);
bool kode_draw_rect  (kode_canvas_t c, int32_t x, int32_t y, int32_t w, int32_t h, kode_color_t color);
bool kode_fill_rect  (kode_canvas_t c, int32_t x, int32_t y, int32_t w, int32_t h, kode_color_t color);
bool kode_draw_circle(kode_canvas_t c, int32_t x, int32_t y, int32_t r, kode_color_t color);
bool kode_fill_circle(kode_canvas_t c, int32_t x, int32_t y, int32_t r, kode_color_t color);
bool kode_draw_text(kode_canvas_t c, int32_t x, int32_t y, const char *text,
                    kode_color_t color, kode_align_t align);
bool kode_draw_png (kode_canvas_t c, int32_t x, int32_t y, const char *path);
/* v0.1.6: copy RGB565 pixels the app already holds; no transparency. */
bool kode_draw_pixels(kode_canvas_t c, int32_t x, int32_t y, int32_t w, int32_t h,
                      const uint16_t *rgb565, size_t stride_px);
```

```c
typedef enum { KODE_ALIGN_LEFT, KODE_ALIGN_CENTER, KODE_ALIGN_RIGHT } kode_align_t;
```

Canvas sizes:

| Constant | Value | Meaning |
|---|---|---|
| `KODE_CANVAS_WIDTH_MAX` | 410 | glass width |
| `KODE_CANVAS_HEIGHT_MAX` | 502 | glass height |
| `KODE_CANVAS_BODY_W` | 346 | width among widgets |
| `KODE_CANVAS_BODY_H_TITLE` | 264 | body height with a header |
| `KODE_CANVAS_BODY_H_BARE` | 422 | body height without a header |
| `KODE_CANVAS_MAX` | 4 | canvases per screen |

A full-glass canvas is `(410, 502)` and covers the header too. A body canvas
must fit among the widgets already added (a text counts one line).

## JPEG (v0.1.6)

Built with `CONFIG_KODE_JPEG=y`; the chip's codec compresses a glass-sized
picture in ~3 ms and decompresses it in ~15 ms. Both calls block.

```c
size_t kode_jpeg_encode(const uint16_t *rgb565, uint32_t w, uint32_t h,
                        uint32_t quality, uint8_t *jpeg, size_t cap);
bool   kode_jpeg_decode(const uint8_t *jpeg, size_t len, uint16_t *rgb565,
                        size_t cap, uint32_t *w, uint32_t *h);
```

- Pixels are RGB565, row after row, as `kode_draw_pixels()` takes them.
- Encode: quality 1–100, `KODE_JPEG_BYTES_MIN` (1280) room, size ≤16383 a side.
- Decode: baseline JPEG, gray or 4:4:4/4:2:2/4:2:0; not progressive; a picture
  under 32×32 may be refused. `rgb565 = NULL` with `cap = 0` asks the size.

## Files

```c
const char    *kode_file_read(const char *path);           /* text, ≤4 MiB */
const uint8_t *kode_file_read_bytes(const char *path, uint32_t *len);
bool kode_file_read_at(const char *path, uint32_t offset, void *buf, uint32_t cap, uint32_t *got);
bool kode_file_write(const char *path, const char *text);
bool kode_file_append(const char *path, const char *text);
bool kode_file_write_bytes(const char *path, const void *data, uint32_t len);
bool kode_file_append_bytes(const char *path, const void *data, uint32_t len);
kode_file_status_t kode_file_status(const char *path);
bool kode_file_exists(const char *path);
bool kode_file_space(const char *volume, uint64_t *total, uint64_t *free);
const kode_file_list_t *kode_file_list(const char *folder);
const kode_file_list_t *kode_file_list_from(const char *folder, uint32_t skip);
bool kode_file_create_folder(const char *path);
bool kode_file_delete(const char *path);
bool kode_file_rename(const char *path, const char *new_name);
bool kode_file_move(const char *from, const char *to);
```

Paths: `"sd"` or `"flash"`, then nothing or `/` + rest. No leading `/`, no
`.`/`..`, ≤90 bytes (91 with the NUL). A whole-file write needs room for its
`.tmp`, so its path is at most **86 bytes** (87 with the NUL,
`KODE_FILE_WRITE_PATH_MAX`). Writing does **not** create parent folders. FAT32,
≤4 GiB per file, cards >32 GB arrive as exFAT and do not mount. A listing holds
24 entries, names up to **95 bytes** (96 with the NUL); a longer name is cut and
`name_cut` is set.

```c
typedef struct {
    char     name[96];   /* cut at a whole UTF-8 character when name_cut */
    bool     is_folder;
    uint32_t size;
    bool     name_cut;   /* the name is longer than the field holds */
} kode_file_entry_t;
typedef struct { uint32_t count; bool more; kode_file_entry_t entries[24]; } kode_file_list_t;
```

A file call waits up to 5 s for another task's file call. `sd/` calls can fail
while the radio switches on/off; retry. Insert the card before opening the app.

**v0.1.6 has only `sd/` and `flash/`.** The unreleased `develop` (15 Dec) adds
`data/` for files installed with the app and a files block in `.kfw`; a
v0.1.6 board refuses that package. Do not use `data/` with a v0.1.6 pin.

## Motion: IMU and compass

```c
typedef struct {
    float accel_x, accel_y, accel_z; /* g */
    float gyro_x, gyro_y, gyro_z;    /* degrees/s */
    float temp;                      /* °C */
} kode_imu_t;

typedef struct { float x, y, z; } kode_mag_t; /* microtesla */

kode_imu_t kode_imu_read(void);
float      kode_imu_read_axis(const char *axis);   /* "accel_x", "gyro_z", "temp" */
kode_mag_t kode_mag_read(void);
float      kode_mag_read_axis(const char *axis);
float      kode_mag_heading(void);                 /* NAN without calibration */
bool       kode_mag_is_calibrated(void);
bool       kode_mag_clear_calibration(void);
bool       kode_mag_calibrate(void);               /* needs kode_screen, replaces screen */
```

Failed reads return `NAN`. Test with `isnan()`. The IMU sleeps after 2 s
without a read; waking takes ~200 ms. Axes are the chip's: screen facing you,
x grows left, y down, z out of the screen. Standing on its bottom edge,
`accel_y ≈ -1 g`. `kode_mag_heading()` returns degrees clockwise from north.
`kode_mag_calibrate()` gives the user **60 s** in v0.1.6 (30 s in v0.1.5).

## Haptics

```c
bool kode_haptic_play(const char *profile);
bool kode_haptic_vibrate(bool on);
bool kode_haptic_add_profile(const char *name, const uint16_t *pattern_ms,
                             uint32_t n, uint8_t intensity);
```

Built-ins: `"click"`, `"tick"`, `"double"`, `"success"`, `"warning"`,
`"error"`. Up to 8 custom profiles, 16 segments, name ≤15 chars. Play returns
when the vibration starts. While `vibrate(true)` holds the motor, `play()`
fails until `vibrate(false)`. A stored 0–100 haptic setting scales intensity.

## Audio

Everything is 48 kHz, 16-bit, mono. Speaker and microphone share the codec
and cannot run at once.

```c
bool kode_audio_play(const char *path);                 /* WAV; waits until heard */
bool kode_audio_play_start(const char *path);
bool kode_audio_is_playing(void);
bool kode_audio_play_stop(void);
bool kode_audio_play_samples(const int16_t *samples, uint32_t count);
bool kode_audio_stream_open(uint8_t channels);          /* 1 or 2 (mean to mono) */
bool kode_audio_stream_write(const int16_t *frames, uint32_t count,
                             uint32_t ms, uint32_t *taken);
bool kode_audio_stream_close(void);
bool kode_audio_tone(uint16_t hz, uint32_t ms);         /* 400..3400 Hz */
bool kode_audio_set(const char *setting, uint32_t value); /* "volume", "mic_gain", "mute" */
uint32_t kode_audio_get(const char *setting);
bool kode_audio_record_file(const char *path, uint32_t ms);
bool kode_audio_record_samples(int16_t *buf, uint32_t cap, uint32_t ms, uint32_t *frames);
bool kode_audio_record_start(uint32_t max_ms);
kode_audio_record_status_t kode_audio_record_status(void);
bool kode_audio_record_stop(void);
bool kode_audio_record_save(const char *path);

/* v0.1.6: the microphone as a stream, no recording limit of 30 s. */
bool kode_audio_mic_open(void);
bool kode_audio_mic_read(int16_t *frames, uint32_t count, uint32_t ms, uint32_t *got);
bool kode_audio_mic_close(void);
```

Volume 0–100 (`KODE_AUDIO_VOLUME`), mic gain 0–42 dB in 6 dB steps
(`KODE_AUDIO_MIC_GAIN`), mute 0/1 (`KODE_AUDIO_MUTE`). v0.1.6 raises the
recording limit to **2 hours** (`KODE_AUDIO_RECORD_MAX_MS`); that is PSRAM,
96 KB/s, so the real limit is memory. The mic stream has no time limit; a read
that falls `KODE_AUDIO_MIC_LATE_MS` (5 s) behind ends it.
`kode_audio_tone()` snaps to one of eight detector frequencies; for exact pitch
synthesize samples and use `play_samples()`. With `CONFIG_KODEOS_RADIO=n` the
amplifier takes ~1.5 s to come on, so wait before the first sound. A WAV must
be exactly 48 kHz / 16-bit / mono.

## Wi-Fi, BLE, HTTP, MQTT

All of this needs the radio built in. Bluetooth on/off is the user's setting;
an app never switches it.

```c
bool kode_wifi_connect(const char *ssid, const char *password); /* waits ≤30 s */
bool kode_wifi_is_connected(void);
bool kode_wifi_disconnect(void);
int  kode_wifi_scan(kode_wifi_network_t *out, size_t cap);       /* count or -1 */

int  kode_ble_scan(kode_ble_device_t *out, size_t cap, uint32_t ms);
bool kode_ble_set_name(const char *name);
bool kode_ble_set_manufacturer_data(const uint8_t *data, size_t len);

const char *kode_http_get(const char *url, const kode_http_header_t *headers);
const char *kode_http_post(const char *url, const char *body,
                           const kode_http_header_t *headers);
uint16_t    kode_http_status(void);
bool kode_http_get_range(const char *url, kode_http_off_t offset,
                         void *buf, uint32_t cap, uint32_t *got,
                         kode_http_off_t *total, const kode_http_header_t *headers);

kode_net_ping_t kode_net_ping(const char *host, uint32_t count);
bool kode_net_resolve(const char *host, uint32_t *ip4);
bool kode_udp_send(const char *host, uint16_t port, const void *data, uint32_t len);

bool kode_mqtt_connect(const char *uri);
bool kode_mqtt_publish(const char *topic, const char *text);
bool kode_mqtt_subscribe(const char *topic);
bool kode_mqtt_unsubscribe(const char *topic);
bool kode_mqtt_is_connected(void);
bool kode_mqtt_disconnect(void);
```

v0.1.6 adds the app's own request headers in both layers. The list ends at a
header whose `name` is NULL; at most 8 (`KODE_HTTP_HEADERS_MAX`), 4000 bytes
together (`KODE_HTTP_HEADER_MAX`). Pass `NULL` for none:

```c
static const kode_http_header_t s_auth[] = {
    { "Authorization", "Bearer …" },
    { "X-Api-Key",     "…" },
    { NULL, NULL },
};
const char *body = kode_http_get("https://api.example.com/me", s_auth);
```

A Wi-Fi scan usually takes under 40 s (the sweep's ceiling is 90 s; the call
waits up to `KODE_WIFI_SCAN_MS`, 110 s) and ends any scan in flight. The radio
does one thing at
a time: a scan can make BLE scan / IR fail "busy". Right after boot the C5
also searches for remembered networks. Retry after a few seconds.

HTTP body ≤64 KiB. A 404 is an answer; redirects are not followed. POST body
is JSON if it starts `{`/`[`, else `text/plain`. MQTT messages arrive as the
`mqtt_message` event; with the app's own MQTT client, set
`CONFIG_KODEOS_CHANNEL=n`. Up to 16 topics (`KODE_MQTT_SUBS_LIMIT`); v0.1.6
resubscribes them after a reconnect.

### App BLE service

```c
static const kode_ble_characteristic_t s_chars[] = {
    { "temp", "6e400002-b5a3-f393-e0a9-e50e24dcca9e", KODE_BLE_READ | KODE_BLE_NOTIFY },
    { "cmd",  "6e400003-b5a3-f393-e0a9-e50e24dcca9e", KODE_BLE_WRITE },
};
KODE_BLE_SERVICE("6e400001-b5a3-f393-e0a9-e50e24dcca9e", s_chars);

bool   kode_ble_set_value(const char *chr, const void *data, size_t len);
bool   kode_ble_notify(const char *chr, const void *data, size_t len);
bool   kode_ble_queue_push(const char *chr, const void *data, size_t len);
size_t kode_ble_queue_room(const char *chr);
bool   kode_ble_queue_clear(const char *chr);
```

Up to 4 characteristics, name 1–15 bytes, 128-bit UUID text, at least one
property. Value ≤ `CONFIG_KODE_BLE_APP_VALUE_MAX` (default 244). Needs
`CONFIG_KODEOS_BLE_CONSOLE=y` (pairing/security come from the console).
New pairing is refused in an app; only HID apps can open pairing with
`kode_ble_pair_open()`.

### Bluetooth mouse/keyboard

```c
bool kode_ble_hid_select(uint8_t kinds);  /* KODE_BLE_HID_MOUSE | _KEYBOARD */
bool kode_ble_hid_ready(void);
bool kode_ble_hid_mouse(uint8_t buttons, int8_t dx, int8_t dy, int8_t wheel);
bool kode_ble_hid_click(uint8_t buttons);
bool kode_ble_hid_keys(uint8_t modifiers, const uint8_t *keys);
bool kode_ble_hid_tap(uint8_t modifiers, uint8_t key);
bool kode_ble_pair_open(void);            /* 5 minutes, code via ble_pair_code */
```

Choose kinds on the app's first call of each boot; the radio reads it once.

## Battery, power, settings

```c
uint8_t  kode_battery_level(void);          /* percent */
bool     kode_battery_is_charging(void);
uint32_t kode_battery_voltage_mv(void);
bool     kode_power_is_usb_connected(void);
bool     kode_power_off(void);              /* deep sleep; BOT wakes */
bool     kode_power_set_charging(bool on);
bool     kode_power_set_charge_current(uint16_t ma); /* 64..896 in 64 mA steps */

bool        kode_setting_set(const char *key, const char *value);
const char *kode_setting_get(const char *key);
```

Battery values are the last AO_Power reading (every 2 s). `power_off()` needs
`CONFIG_KODE_LOWPOWER=y` and does not return on battery; refused while USB is
in. Charge current is not stored.

Settings: key ≤15 bytes, value ≤191 bytes, shared pool 16 KiB across all apps.
Not a vault. Fails on a task whose stack is in PSRAM. `kode_setting_get()`
returns `""` both for "not stored" and for a stored empty string; check
`kode_error()` to tell them apart.

## J3 expansion pins and buses

In **v0.1.6** every `kode_pin_*` and `kode_i2c_/spi_/uart_begin()` takes an
**IO number from 8 to 21**, as printed on the case (`IO8` … `IO21`). This is
the P4 GPIO behind the pin. `KODE_PIN_FIRST` is 8 and `KODE_PIN_LAST` is 21.

> **v0.1.5 and the current docs use 1–14 instead.** If the app pins v0.1.5,
> `kode_pin_write(1, …)` is IO8; in v0.1.6 the same call is
> `kode_pin_write(8, …)`. Check the SDK tag before writing a pin number.

```c
bool     kode_pin_write(uint8_t io, bool level);
bool     kode_pin_read(uint8_t io);
uint32_t kode_pin_read_analog(uint8_t io);              /* IO16..IO21 */
bool     kode_pin_write_pwm(uint8_t io, uint32_t hz, uint8_t duty_pct);
bool     kode_pin_power_3v3(bool on);                   /* needs radio */
bool     kode_pin_power_5v(bool on);                    /* refused on USB */
```

PWM 1 Hz–40 kHz, 0–100 %, up to 8 outputs / 4 frequencies. Analog pins IO16–IO21
in millivolts. 3.3 V rail: up to 1 A, switched by the C5, state unknown at app
start — always ask. 5 V: from USB or cell, 0.5 A from cell, 2 A fuse; the board
may cut it and publish `pin_power_5v_cut`.

Buses take the same IO numbers; `begin` lends the pins and takes the
controller, `end` returns them. One bus of each kind for the whole app.

```c
bool   kode_i2c_begin(uint8_t sda, uint8_t scl, uint32_t hz); /* 10k..400k */
bool   kode_i2c_probe(uint8_t addr);
bool   kode_i2c_write(uint8_t addr, const uint8_t *data, size_t len);
bool   kode_i2c_read(uint8_t addr, uint8_t *data, size_t len);
bool   kode_i2c_write_read(uint8_t addr, const uint8_t *out, size_t out_len,
                           uint8_t *in, size_t in_len);
bool   kode_i2c_end(void);

bool   kode_spi_begin(uint8_t sck, uint8_t miso, uint8_t mosi, uint8_t cs,
                      uint32_t hz, uint8_t mode);
bool   kode_spi_transfer(const uint8_t *out, uint8_t *in, size_t len); /* ≤64 B */
bool   kode_spi_end(void);

bool   kode_uart_begin(uint8_t tx, uint8_t rx, uint32_t baud); /* 1200..921600 */
size_t kode_uart_write(const uint8_t *data, size_t len);
size_t kode_uart_read(uint8_t *data, size_t cap, uint32_t ms);
bool   kode_uart_end(void);
```

A pin lent to a bus or a module refuses `kode_pin_*` with `pin N is lent to …`.
A pin someone listens to (`pin_<n>_changed`, n = IO8..IO21) is an input and refuses driving.
The first J3 call claims the header for the app for the rest of the boot.

If driving LEDC directly, clock timers from the PLL
(`.clk_cfg = LEDC_USE_PLL_DIV_CLK`): XTAL-clocked timers fault on this P4
revision with ESP-IDF 6.1.

## Infrared

Needs the radio. NEC only for the protocol calls.

```c
bool          kode_ir_send(const char *protocol, uint32_t address, uint32_t command);
kode_ir_code_t kode_ir_receive(uint32_t ms);
kode_ir_code_t kode_ir_last(void);
const kode_ir_raw_t *kode_ir_receive_raw(uint32_t ms);
bool          kode_ir_send_raw(const uint16_t *us, uint32_t n, uint32_t carrier_hz);
bool          kode_ir_capture_start(const char *path);
bool          kode_ir_capture_stop(void);
bool          kode_ir_send_file(const char *path);
```

```c
typedef struct {
    bool ok; char protocol[8]; uint32_t address; uint32_t command;
} kode_ir_code_t;

typedef struct {
    uint32_t count; uint32_t carrier_hz; uint16_t us[512];
} kode_ir_raw_t;
```

NEC is 16+16 bits, leader 9000/4500 µs, bit 560 µs + 560/1690 µs. Raw frames
hold ≤512 durations (256 marks + spaces). A gap >12 ms splits frames. Capture
files hold ≤32 signals, 100 ms apart. The receiver ignores its own echo for
120 ms after sending. A capture always plays at 38 kHz.

## NFC (13.56 MHz)

Needs `CONFIG_KODEOS_NFC=y`, or the calls do not link.

```c
typedef struct { bool ok; char id[32]; char name[32]; } kode_tag_t;

bool         kode_nfc_scan_start(void);     /* every tag → nfc_tag event */
bool         kode_nfc_scan_stop(void);
kode_tag_t   kode_nfc_read_id(uint32_t ms);
const char  *kode_nfc_read(const char *type, uint32_t ms);  /* KODE_NFC_TEXT | KODE_NFC_URI */
bool         kode_nfc_write(const char *type, const char *data, uint32_t ms);
bool         kode_nfc_add_profile(const char *name, const char *type, const char *data);
bool         kode_nfc_emulate_start(const char *profile);
bool         kode_nfc_emulate_stop(void);

/* v0.1.6: whole NDEF messages, every record. */
bool kode_nfc_read_message(void *buf, uint32_t cap, uint32_t *len, uint32_t ms);
kode_nfc_record_t kode_nfc_record(const void *message, uint32_t len, uint32_t index);
bool kode_nfc_add_message_profile(const char *name, const void *message, uint32_t len);
```

Reads NFC-A (UID/model); NTAG Type 2 / Type 4 data. **v0.1.6 limits**: a
text/link is up to **255 bytes** (`KODE_NFC_TAG_DATA_MAX`), its field 256
(`KODE_NFC_TEXT_MAX`), a whole message **491 bytes**
(`KODE_NFC_MESSAGE_MAX`). Emulate a Type 2 tag with a 4- or 7-byte UID (not
10). Up to 8 profiles, shared by text and message profiles. v0.1.5's limit was
95/96 bytes. Mifare Classic: UID only. Scanning draws ~109 mA; stop it when
done. Stop emulation before reading/writing (one reader).

`kode_nfc_record_t` points into the message: `ok`, `kind` (`KODE_NFC_TEXT`,
`KODE_NFC_URI`, else `""`), `type`/`type_len`, `prefix`, `data`/`len`.

## RFID (125 kHz, EM4100)

```c
kode_tag_t kode_rfid_read_id(uint32_t ms);
bool       kode_rfid_write(const char *id, uint32_t ms);   /* T5577 */
bool       kode_rfid_emulate_start(const char *id);
bool       kode_rfid_emulate_stop(void);
```

IDs are five hex bytes, `"01:02:03:04:05"`; `:`/`-`/space separators optional.
The field stays up ≤1 minute. Carrier draws ~17 mA.

## Refusal checklist

When a call fails, check these before changing code:

1. Is the feature built in? `CONFIG_KODEOS_RADIO`, `_WIFI`, `_NET`, `_MQTT`,
   `_NFC`, `_BLE`, `KODE_LOWPOWER`.
2. Is the component in `idf_component.yml` and `REQUIRES`?
3. Is the app in `app_main()`/a task, not an AO?
4. Is the owner busy (radio scanning, audio playing, file listing)?
5. Is the pin lent, listened to, or the header claimed by someone else?
6. Is the value within the documented limit?


---

# Archivo: references/testing-and-tools.md

# Testing, emulator and bench tools

Source: [internals/host-tests](https://docs.kode.diy/internals/host-tests), [internals/bench-tools](https://docs.kode.diy/internals/bench-tools), [internals/test-pipeline](https://docs.kode.diy/internals/test-pipeline),
`kode-emu/docs/GUIDE.md`, `kode-sdk/tools`.

## The fastest loop: `kode-emu`

```bash
kode-emu run .                       # build, boot, open the window
kode-emu run --no-open .             # no window; prints the page address
kode-emu build .                     # only build; prints out/<app>.bin
kode-emu install .                   # build + install into a running kodeOS
kode-emu review build/<app>.bin --kodeos <KodeOS> --out review/
```

- `run` builds a copy in its cache; your folder is not modified.
- The terminal is the Dot's console: type `help`.
- Wi-Fi is the open network `kode-emu`; behind it is the computer's connection.
- `run --exit-on-crash` exits non-zero if the firmware crashes.
- `kmirror.py -p PORT --open` shows a real board's glass live in a browser
  tab (click is a tap); `-p` or `--ble` picks the link.
- `review` is headless: fresh kodeOS, install, scenario, verdict.

### A review scenario

```json
{
  "timeout_s": 300,
  "settle_s": 5,
  "network": "none",
  "wifi": false,
  "sd": false,
  "home_reset": true,
  "forbid": ["E \\(\\d+\\) mytag"],
  "steps": [
    { "expect_console": "UI built", "timeout_s": 30 },
    { "button": "top", "hold_ms": 150 },
    { "tap": [205, 250] },
    { "wait": 2 },
    { "screenshot": "after_top" }
  ]
}
```

`review` writes `verdict.json`, `console.log`, `kodeos.png`, `app.png`,
`home.png` and the scenario screenshots. Exit code 0 = pass, 1 = a check
failed, 2 = it could not run.

## On the board: `test component=…`

The console's `test` verb walks the self-test table. `test component=mem`
checks the internal heap floor (64 KB, no refused allocation); run it after the
app's heaviest path. `test component=display` exercises the panel and ends with
`DISPLAY_REPAINT_SIG`. `test component=compose` checks the PPA paths.
`test component=all` is the E5 factory test and needs `KODE_TEST_DOT`.

## Host tests and static checks

From a kode-sdk checkout:

```bash
tools/host_tests.sh                 # 2,700+ Unity/CMock cases, Linux target
tools/host_tests.sh --sanitize      # ASan + UBSan
tools/check_layers.sh               # include rules
tools/check_misra.sh build/compile_commands.json <baseline> components
```

From an app build:

```bash
<kode-sdk>/tools/check_ram.sh build/<app>.elf ram_budget.txt
```

The catalog's `cstyle.py` fixes E6/E7:

```bash
python3 tools/cstyle.py blocks FILE
python3 tools/cstyle.py yoda FILE
python3 tools/cstyle.py lint FILE
```

## `kcli.py` (KodeOS repository, `tools/`)

```bash
python3 tools/kcli.py -p PORT ping
python3 tools/kcli.py -p PORT cmd "app_list"
python3 tools/kcli.py -p PORT --settle 5 install build/<app>.bin --dst app
python3 tools/kcli.py -p PORT --steal --settle 5 screenshot -o shot.png
python3 tools/kcli.py -p PORT file-get NAME -o FILE
python3 tools/kcli.py -p PORT file-put LOCAL REMOTE
python3 tools/kcli.py -p PORT appdata put <project> ./appdata
python3 tools/kcli.py -p PORT config
```

- Opening the cable port **resets the board**; a loop of separate calls tests
  a board that just rebooted. Put related commands in one `cmd` session.
- An app adopted from the mailbox holds a sticky request; opening the port
  keeps it. Hold BOT + LEFT ~1 s to return to kodeOS first.
- `screenshot` over the cable shows the freshly booted screen; `kble.py
  screenshot` does not reset (about 22 s), `kcli.py --steal --settle 5
  screenshot` is about 3 s.

## Logs and crashes

- `idf.py -p PORT monitor`; leave with `Ctrl+]`.
- `ps` shows tasks, priorities and stack high-water marks.
- A QP assert names the AO task if `TASK_NAME_ATTR` was set.
- `idf.py -p PORT coredump-info` reads the 128 KB dump at `0xC20000`; it needs
  the ELF of the image that crashed.
- Clear a dump with `esptool erase-region 0xC20000 0x20000`.

## Definition of done

1. `idf.py build` clean; `check_ram.sh` passes.
2. `kode-emu review` verdict `ok` (or a board run of every screen).
3. `test component=mem` after the heaviest path.
4. Back + Left returns to kodeOS; the app does not trap the user.
5. Screenshots are 410 x 502; icon is square and opaque.
6. No secrets in NVS, logs or the repository.


---

# Archivo: references/troubleshooting.md

# Troubleshooting

Source: gotchas sections of [build setup](https://docs.kode.diy/build/setup), [device/*](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/official.md),
[sdk/*](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/official.md), [internals/apps-and-examples](https://docs.kode.diy/internals/apps-and-examples).

Work from the first error, not the last. The log's first lines — the four-line
boot banner — say which image booted, the SDK version and why it reset.

## Exact strings

Search the log or `kode_error()` for these.

| String | Means | First move |
|---|---|---|
| `undefined reference to '…'` | a component is not linked | add it to `idf_component.yml` + `REQUIRES`, or enable its Kconfig |
| `The SDK could not be fetched` | GitHub or the version tag failed | check the first error; use a published tag |
| `this firmware has no…` | a feature is off in this build | enable its `CONFIG_KODEOS_*` / `CONFIG_KODE_*`, delete `sdkconfig`, rebuild |
| `radio is busy` | the C5 is scanning/joining/installing | wait a few seconds, retry |
| `audio is busy: the microphone is open` | a mic reader or recording holds the codec | close it, or stop playback/recording |
| `audio is busy` | playback/recording in the background | stop it first |
| `pin N is lent to …` | a module or bus holds the pin | end the bus / release the module |
| `pin N is listened to` | a `pin_<n>_changed` listener owns it | remove the listener or use another pin |
| `the folder above does not exist` | a write does not create folders | `kode_file_create_folder()` |
| `the volume is not there or the call failed` | card missing/unmounted | insert a FAT32 card before opening the app |
| `no NFC tag` / `no tag in the window` | nothing on the antenna | hold it near the top edge |
| `this card's data cannot be read (Mifare Classic)` | only the UID is readable | use an NTAG Type 2 / Type 4 |
| `the C5 would not switch J3's supply` | link/rail failure | check `KODEOS_RADIO`, retry |
| `J3's supply did not switch within 300 s` | the C5 was busy | wait; a Wi-Fi sweep can take ~90 s |
| `not_built` | the Kconfig option is absent | enable it, delete `sdkconfig`, rebuild |
| `the rest did not end: <part>: out of events` | an owner's queue was full | retry after `kode_rest_end()` |
| `setting '<key>' could not be kept: … full` | the 16 KiB apps' NVS share is full | delete keys or store less |
| `the renderer did not stop drawing` | `kscreen_park()` was not answered | route `DISPLAY_PARK_SIG` to `kscreen_park()` |
| `watch: <ao> step <ms> ms` | an AO step ran long | move the wait to a worker |
| `assert failed: xQueueGenericSend` | a post before `kode_init()`/queue exists | call `kode_init()` first; start AOs after |
| `critical battery: notice up` | the cell is critical | plug the cable |

## Build

| Symptom | Cause | Fix |
|---|---|---|
| `Cannot find source file` naming `main/app_ao.c` | file deleted, still listed | leave only `"app_main.c"` in `SRCS` |
| `undefined reference to 'kode_screen_new'` | `kode_screen` missing | add `kodediy/kode_screen` in `main/idf_component.yml` and `kode_screen` in `REQUIRES` |
| `undefined reference to 'kode_nfc_read_id'` | NFC off | add `CONFIG_KODEOS_NFC=y`, delete `sdkconfig`, rebuild |
| `undefined reference to 'kode_jpeg_encode'` | JPEG codec off | add `CONFIG_KODE_JPEG=y`, delete `sdkconfig`, rebuild |
| `undefined reference to 'kui_kody_create'` | Lottie not built | add `CONFIG_LV_USE_THORVG=y`, `CONFIG_LV_USE_THORVG_INTERNAL=y`, `CONFIG_LV_USE_LOTTIE=y` |
| `#error "kscreen's frame object is written against LVGL 9.6..."` | another LVGL version | use the LVGL that `kodediy/kscreen` pins; do not add your own LVGL |
| `The SDK could not be fetched` | GitHub unreachable, or bad `version:` tag | check the first error above; use a published tag; retry network |
| `does not support target "esp32"` | VS Code never set the target | **ESP-IDF: Set Espressif Device Target** → `esp32p4` |
| `command not found: idf.py` | shell not activated | `. ~/.espressif/tools/activate_idf_v6.1.1.sh` |
| Changed `sdkconfig.defaults`, nothing changed | cached `sdkconfig` wins | delete `sdkconfig`, rebuild |
| Build fails inside `managed_components/` after a pin change | cached deps | delete `sdkconfig` **and** `dependencies.lock` |
| New Kconfig option seems ignored | CMake did not reconfigure | `idf.py reconfigure`, then `grep CONFIG_X sdkconfig` |
| Problems tab shows `stdbool.h not found` / `NULL undeclared`, build passes | editor analyzer | ignore |
| App hangs at boot with no message | flash/PSRAM fact copied into `sdkconfig.defaults` | remove it; board facts come from kbsp |
| `CMake Error` during the first fetch, then build continues | the bootstrap configures twice | leave it alone |

## Flash and boot

| Symptom | Cause | Fix |
|---|---|---|
| No serial port appears | charge-only cable | use a data USB-C cable |
| `could not open port` | another `idf.py monitor` holds it | close the other monitor |
| Flash seems stuck | do **not** erase-flash | unplug/replug, relist ports; port name may change |
| App restarts on Back | cable-flashed apps boot themselves | Back + D-pad left, 2 s, release |
| KodeOS/apps gone from screen | project was not from Kode's template and overwrote KodeOS | reinstall KodeOS (erases device) |
| KodeOS boot loops after app | something posted to an AO before `kode_init()` returned | call `kode_init()` first |
| App not in Apps list / loose row at root | no manifest, or category typo | declare `KODE_APP_MANIFEST` once; use a valid category |
| `assert failed: xQueueGenericSend` | post before queue exists | `kode_init()` first; start AOs after it |
| App runs old SDK after an SDK change | app is a whole firmware | rebuild and reinstall the app |

## Display

| Symptom | Cause | Fix |
|---|---|---|
| Black screen | nothing drawn; brightness 0; panel not powered | call `kode_screen_new()` + draw, or set brightness; keep TCA6408A P7 alone |
| No touches | app neither draws nor sets brightness | draw once at start; the panel stays off otherwise |
| First touch missing | touch controller starts on first `kode_touch_read()` | poll in a loop |
| Flicker | whole canvas cleared then redrawn every frame | draw over; clear only changed regions |
| Text invisible | wrong `kui` face (digits-only) | use Outfit faces for words |
| Screen frozen after a frame | AO state handled the tick without `kscreen_tick()` | call it, or `Q_SUPER()` to the state that does |
| Sheared/striped screen | `lv_display_set_rotation()` used | use `kscreen_set_rotation()` |
| Widgets don't appear after a present | LVGL not showing while present holds the glass | `kscreen_present_end()` first |
| Content hidden in corners | R114 cover glass | use `kui_glass_inset()` / keep rows y 53–448 |
| Red `kode.screen` line about 29/48 px faces | known SDK notice | ignore |

## Active Objects

| Symptom | Cause | Fix |
|---|---|---|
| AO stops answering | a blocking `kode_*` call in a handler | move to worker or use `kode_sys_*` |
| Board resets, assert names a queue | queue too short for a burst | raise `KQP_AO_QUEUE_LEN` or subscribe less |
| `watch: <ao> step <ms> ms` | handler ran >1 s | cut the work into steps; move waits to a worker |
| Crash in a worker job | job touched flash/NVS with a PSRAM stack | remove `kode_setting_*`, `kode_sys_nvs_get()`, flash calls |
| Old job result applied | done events out of order | compare `seq` |
| Job reads garbage | argument was a stack local | keep it in the AO struct/static until done |
| Two owners at boot | an AO claimed an SDK device | ask the owner; claim only J3 resources |
| Crash starting a second renderer | `KODE_PRIO_USER_GUI` taken | one kscreen per image |
| Assert says "AO" instead of a name | no `TASK_NAME_ATTR` | set it before `QACTIVE_START` |

## Calls refused

| Symptom | Cause | Fix |
|---|---|---|
| `this firmware has no…` | feature not built | enable its Kconfig line, delete `sdkconfig`, rebuild |
| `radio is busy` on scan | C5 doing a scan/join/install/rest | wait a few seconds, retry |
| `audio is busy` | speaker playing or recording running | stop background playback/recording first |
| `pin N is lent to …` | module or bus holds the pin | end the bus/release; one user per pin |
| `pin 1` … `pin 14` refused or drives nothing | v0.1.6 takes **IO8–IO21**, not 1–14 | use the IO number printed on the case (v0.1.5 and the docs use 1–14) |
| `KODE_EXISTS` on the first J3 call | header already claimed this boot | don't retry; restart the app |
| `J3's supply cannot be switched` | firmware has no radio | `CONFIG_KODEOS_RADIO=y` |
| `3v3` call slow/timeout | C5 scanning Wi-Fi / joining saved networks | wait; up to 300 s in the worst case |
| `the folder above does not exist` | write does not create folders | `kode_file_create_folder()` first |
| a whole-file write refuses the path | v0.1.6 write path ≤86 chars (87 with NUL) | shorten it or use a read/append path (≤90) |
| `sd/` write fails right after radio change | card unmounted briefly | retry |
| `the battery gauge does not answer` | running without a battery | gauge needs the cell; voltage still reads |
| `the volume not there` | card missing/exFAT | FAT32 card, inserted before the app opens |
| `NFC no tag` repeatedly | tag in the middle of the back | move it to the top edge over the coil |
| `NFC` fails while emulating | one reader only | `kode_nfc_emulate_stop()` first |
| NFC text/write refused as too long | v0.1.6 allows 255 B, v0.1.5 only 95 B | check the SDK tag and `KODE_NFC_TAG_DATA_MAX` |
| `kode_nfc_read` fails on Mifare Classic | data not readable | only the UID is available |
| IR fails "no infrared" | radio off | `CONFIG_KODEOS_RADIO=y` |
| IR receives its own frame | echo window | wait 120 ms; use another remote to test |
| `invalid argument` after a big request | limit exceeded | check the constant in `kode.h` |

## Power, sound, LED

| Symptom | Cause | Fix |
|---|---|---|
| No sound, calls return true | amp comes on ~1.5 s after start with radio off | wait before the first sound |
| Tone pitch differs | `kode_audio_tone()` snaps to 8 bins | synthesize samples for exact pitch |
| WAV refused | not 48 kHz/16-bit/mono | convert it |
| Mic first reading high | codec pop on start | ignore the first window |
| LED dim in daylight | 5 mA/channel default | `kode_led_set_max_current(24)` in v0.1.6, or gamma-correct |
| mic read returns `KODE_NO_RESOURCES` | the reader fell 5 s behind | read more often; `KODE_SYS_AUDIO_MIC_FRAMES` |
| LED pulses orange by itself | KodeOS is installing an app | wait |
| `power_off` does nothing | USB plugged, or `CONFIG_KODE_LOWPOWER` off | unplug; enable option |
| Charge current resets | not stored | set on each boot |
| 5 V J3 refuses | USB present or cell <3.6 V | unplug USB / charge |
| Board off with battery below ~3.3 V | protection cut-off | plug USB-C to charge |

## Gate checklist before shipping

1. Builds clean, no warnings introduced.
2. Runs from a cold boot, and after every reset.
3. Back + Left returns to KodeOS; Back hold does too.
4. Touch targets respond only to taps; corners clear.
5. Radio/peripheral config matches features actually used.
6. Works with no SD card / no Wi-Fi / no module, or says why.
7. `ram_budget.txt` updated; `check_ram.sh` passes.
8. Screenshots are 410 × 502; icon is square and opaque.
9. README and `store.md` describe what it really does.
10. No secrets, no `erase-flash`, no direct flash writes.


---

# Archivo: references/ui-and-display.md

# Display and UI

Source: <https://docs.kode.diy/device/display>, [sdk/kscreen](https://docs.kode.diy/sdk/kscreen), [sdk/kui](https://docs.kode.diy/sdk/kui),
[internals/gui/*](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/official.md), and the catalog's `RULES.md`.

This page is the API reference. For layout, widgets, sheets, events, fonts,
performance and recipes, read `references/lvgl-cookbook.md`. For Kody/Lottie
and Kody animation packs, read `references/kody-and-assets.md`. For the C
dialect and memory rules, read `references/c-for-kode.md`. Complete projects:
`assets/app_minimal_c/`, `assets/app_canvas/`, `assets/app_lvgl_ui/`.

## Two ways to draw

| Stack | API | Threading | Use |
|---|---|---|---|
| **Simple screen** | `kode_screen_new()`, widgets, canvases | blocking task | menus, readouts, a canvas game, a drawing pad |
| **LVGL** | `kscreen` + LVGL 9.6 + `kui` | one AO, non-blocking | scrolling lists, sheets, animations, rich layout |

Both target the same 410 × 502 AMOLED. Never mix them in one app.

## The glass

- **410 × 502 pixels**, origin top-left, x right, y down.
- Visible corners have **114 px radius**; anything under the silk screen is
  invisible.
- A full-width row stays between **y 53 and y 448**, with **18 px side
  margins**. No hairline on the very edge.
- Pixels come from the panel in RGB565 (16-bit). Black pixels are off and cost
  no power; white costs the most.
- Brightness: `kode_display_set_brightness(pct)`, 0 (black but touch works) or
  5–100. Not stored; the user's level returns when the app ends.
- Sleep: `kode_display_sleep(true)`. The panel and its link go off; touch still
  reads. When the app jumps in, KodeOS has switched the screen off — **draw
  something or set brightness, or the screen stays black**.

## Simple screen (`kode_screen`)

Needs the component:

```yaml
# main/idf_component.yml
  kodediy/kode_screen:
    git: https://github.com/kodediy/kode-sdk.git
    path: components/kode_screen
    version: v0.1.6
```

```cmake
idf_component_register(SRCS "app_main.c" INCLUDE_DIRS "." REQUIRES kode kode_screen)
```

### Widgets

One screen at a time. Widgets stack under the last one, top-to-bottom, centred.
A title header is optional. Up to 32 widgets, 4 canvases, 4 images.

```c
(void)kode_screen_new("Settings");                       /* or NULL for no header */
kode_widget_t temp = kode_screen_add_value("21.5", "°C");
kode_widget_t go   = kode_screen_add_button("Start");
(void)kode_screen_add_text("Hold the Action button");

if (kode_widget_was_pressed(go)) { /* ... */ }
(void)kode_widget_set_text(temp, "%.1f", value);
(void)kode_widget_set_color(temp, KODE_YELLOW);
```

- `add_value(number, unit)`: number ≤9 chars, unit ≤15. The big face draws
  digits and space; a sign or point falls back to a smaller face.
- Buttons keep their label readable; colour changes fill, not label.
- Adding a widget checks limits and copies the string.
- `kode_screen_new()` invalidates old widget/canvas handles.

### Canvases

A canvas is a widget with its own pixels. `(0,0)` is its top-left. It starts
black and lives until the next `kode_screen_new()`.

```c
kode_canvas_t c = kode_screen_add_canvas(KODE_CANVAS_WIDTH_MAX,
                                         KODE_CANVAS_HEIGHT_MAX);
(void)kode_canvas_fill(c, KODE_BLACK);
(void)kode_fill_circle(c, 205, 251, 40, KODE_BLUE);
(void)kode_draw_text(c, 205, 240, "Ready", KODE_WHITE, KODE_ALIGN_CENTER);
```

- Full glass: `(410, 502)`, covers the header.
- Body canvas: width ≤346, height ≤264 with a title or ≤422 without, minus what
  widgets above take (one text = one line).
- Coordinates/sizes ≤32767.
- Draw over the old frame instead of clearing everything each frame; clearing
  then drawing can show a blank frame.
- `kode_draw_text()` waits until the text is drawn, so shapes drawn afterwards
  land on top. Supports ASCII, `·`, `°`, and `\n`.
- `kode_draw_png()` accepts non-interlaced gray, gray+alpha, RGB, palette or
  RGBA PNG, 1–16 bits, within the glass.
- v0.1.6 adds `kode_draw_pixels()` for RGB565 pixels you already hold, and
  `kode_jpeg_encode/decode()` with `CONFIG_KODE_JPEG=y`.

### Simple-screen gotchas

| Symptom | Cause |
|---|---|
| Black screen | no `kode_screen_new()` / nothing drawn, or brightness 0 |
| No touches | app neither draws nor sets brightness; the panel stays off |
| Flicker | clearing the whole canvas every frame |
| First touch missing | `kode_touch_read()` starts the controller on its first call; poll in a loop |
| Text missing | string longer than `KODE_WIDGET_TEXT_MAX-1` or not ASCII-ish |

## LVGL stack (`kscreen` + `kui`)

Needs `kodediy/kscreen` at the SDK tag; it brings `kui` and LVGL 9.6.

```cmake
idf_component_register(SRCS "app_main.c" "app_ao.c" INCLUDE_DIRS "."
                       REQUIRES kode PRIV_REQUIRES kscreen)
```

Only the owning AO's thread may call `lv_*` and `kui_*`. LVGL has no lock. A
task that wants a redraw posts an event to the AO or leaves data it reads on
the tick.

### The nine `kscreen` calls

| Call | When | What it does |
|---|---|---|
| `kscreen_ctor(&s, owner, tick_sig)` | AO constructor | binds renderer to owner and its private tick |
| `kscreen_start(&s)` | initial transition | subscribes to `DISPLAY_STATE_SIG`, `DISPLAY_REPAINT_SIG`, `DISPLAY_PARK_SIG`, `POWER_CRITICAL_SIG`, `TOUCH_EVT_SIG`, then asks AO_Display |
| `kscreen_open(&s, DisplayStateEvt*)` | on `DISPLAY_STATE_SIG` | `lv_init()`, display, flush, touch, `kui_init()`; `KODE_OK` when up |
| `kscreen_tick(&s)` | on the tick signal | one `lv_timer_handler()`, re-arms the one-shot |
| `kscreen_touch(&s, TouchEvt*)` | on `TOUCH_EVT_SIG` | feeds one touch sample |
| `kscreen_repaint(&s)` | on `DISPLAY_REPAINT_SIG` | invalidates and redraws |
| `kscreen_park(&s, seq)` | on `DISPLAY_PARK_SIG` | stops drawing for display sleep, answers `kode_sys_screen_parked(seq)` |
| `kscreen_critical(&s, PowerCriticalEvt*)` | on `POWER_CRITICAL_SIG` | shows/hides the critical-battery card |
| `kscreen_set_rotation(&s, rot)` | after open | `LV_DISPLAY_ROTATION_0/90/180/270` |

Ordering in the state machine:

```c
if (e->sig == DISPLAY_STATE_SIG) {
    if (kscreen_open(&s_screen, (DisplayStateEvt const *)e) == KODE_OK) {
        build_screens();
    }
} else if (e->sig == TICK_SIG) {
    kscreen_tick(&s_screen);
} else if (e->sig == TOUCH_EVT_SIG) {
    kscreen_touch(&s_screen, (TouchEvt const *)e);
} else if (e->sig == DISPLAY_REPAINT_SIG) {
    kscreen_repaint(&s_screen);
} else if (e->sig == POWER_CRITICAL_SIG) {
    kscreen_critical(&s_screen, (PowerCriticalEvt const *)e);
} else if (e->sig == DISPLAY_PARK_SIG) {
    kscreen_park(&s_screen, ((DisplayParkEvt const *)e)->seq);
}
```

A state that handles the tick and forgets `kscreen_tick()` stops the screen for
good: the tick is a one-shot that only `kscreen_tick()` re-arms. A child state
that needs it must return `Q_SUPER()` to the state that calls it.

### Display modes and performance

- Panel has two framebuffers → **direct mode**: LVGL draws straight into the
  back buffer; one flush event per frame; 59.4 Hz.
- One framebuffer → two partial buffers of 41,024 bytes each in PSRAM; one
  flush per band.
- Turned glass → bands are turned into a third buffer; full-screen redraws run
  ~20 fps instead of ~59.
- Draw threads: 2 × 32 KB stacks in PSRAM at priority 3.
- For compute-heavy frames add `CONFIG_COMPILER_OPTIMIZATION_PERF=y`; the
  default app build is `-Og`.

### Presenting a whole frame (games)

With `CONFIG_KODE_COMPOSE=y`:

```c
kscreen_present(&s, pic, sixteenths, border);  /* scale + flip, bypasses LVGL */
kscreen_present_end(&s);                        /* give the glass back */
```

One pass scales the picture into the back framebuffer and flips. The border
colour fills the rest. The first present takes the glass from LVGL; LVGL shows
nothing new until `kscreen_present_end()`. Refused while the battery notice is
up, the glass is asleep, or turned. A 272 × 332 frame drawn in 27.8 ms ran at
31.2 fps presented this way on a DVT board.

### Compose API

`CONFIG_KODE_COMPOSE=y`, after a successful open, from the owner's thread:

| Call | Does |
|---|---|
| `kscreen_pic_create(w,h)` | black RGB565 picture in PSRAM, 1–502 px/side |
| `kscreen_pic_delete(pic)` | free it (no object may still show it) |
| `kscreen_pic_grab(s,dst)` | copy the visible glass |
| `kscreen_pic_fill(dst,area,colour)` | fill an area |
| `kscreen_pic_scale(dst,x,y,src,from,sixteenths)` | 1–256 sixteenths; 16 = 1:1 |
| `kscreen_pic_blend(dst,x,y,fg,from,opa)` | alpha blend |
| `kscreen_pic_dim(dst,src,level)` | dim towards black |
| `kscreen_frame_create(parent,pic)` | LVGL image showing the picture; plain frames are copied by the accelerator |
| `kscreen_present(s,pic,sixteenths,border)` | show full frame |
| `kscreen_present_end(s)` | return the glass to LVGL |

### `kui` — the UI kit

`kui_init(disp)` is called by `kscreen_open()`. Include `kui.h` (it brings
LVGL first).

**Components**

```c
lv_obj_t *kui_flex_create(parent, flow, gap, grow, main_place, cross_place, track_place);
lv_obj_t *kui_pill_create(parent, title, subtitle);   /* full-width row */
lv_obj_t *kui_cat_pill_create(parent, title);         /* category tab */
lv_obj_t *kui_sheet_create(parent);                   /* full-glass card */
lv_obj_t *kui_level_create(parent, colour);           /* 0..100 slider */
lv_obj_t *kui_swatch_create(parent, colour);
lv_obj_t *kui_lamp_create(parent, diameter);
void      kui_lamp_set(lamp, colour, on);
void      kui_level_set_colour(level, colour);
```

A sheet's children (all under its `card`): `handle`, `hdr_disc` (`hdr_img`,
`hdr_text`), `hdr_title`, `hdr_sub`, `body`, `line1..line3`, `note`, `code`
(`code_l1`, `code_l2`), `actions` (`btn`, `btn_text`). Header disc at (32,56),
body at (32,188), answer button at y 395. One answer button per sheet.

**Shared styles** — `extern lv_style_t` initialised by `kui_init()`:

| Group | Names |
|---|---|
| Page | `kui_style_screen`, `_scrollbar`, `_scrollbar_hidden` |
| Pill | `kui_style_pill`, `_pill_pressed`, `_pill_off`, `_pill_name`, `_pill_sub`, `_slot`, `_slot_text`, `_fill` |
| Cursor | `kui_style_ring`, `_ring_dark` |
| Sheet | `kui_style_sheet_card`, `_handle`, `_handle_on_bg`, `_hdr_disc`, `_hdr_text`, `_hdr_title`, `_hdr_sub`, `_hdr_title_on_bg`, `_sheet_line`, `_sheet_line_c`, `_sheet_note`, `_sheet_code` |
| Action | `kui_style_action`, `_action_text`, `_action_pressed`, `_action_ring` |

The focus ring is 4 px wide, 4 px outside the object, in Bold Yellow
(`KUI_COLOR_FOCUS`). Leave 8 px around a ringed object.

**Tokens** (`kui_tokens.h`, `KUI_*`)

| Role | Value |
|---|---|
| `KUI_COLOR_BG` | page black `0x000000` |
| `KUI_COLOR_TEXT_ON_BG` | Light Grey `0xDED7CD` |
| `KUI_COLOR_TEXT_MUTED` | Medium Grey `0xC2BAB3` |
| `KUI_COLOR_SURFACE` | Row Dark `0x212121` |
| `KUI_COLOR_SHEET` | page black |
| `KUI_COLOR_ACCENT` | Kody Blue `0x028AC2` |
| `KUI_COLOR_LEVEL`, `_ACTION`, `_FOCUS`, `_WARN` | Bold Yellow `0xFFAC00` |
| `KUI_COLOR_OK` | `0x31C45A` |
| `KUI_COLOR_CHARGE` | `0x67EA94` |
| `KUI_COLOR_DANGER` | `0xC9303D` |
| `KUI_COLOR_OFF` | `0x2A2A2A` |
| `KUI_COLOR_REST` | `0x5C5A56` |
| `KUI_COLOR_ON_ACCENT` | Soft Black `0x191919` |

Sizes: side 32, top 40, bottom 40; pill 346 × 80; icon slot 56; category tab
44; header disc 112; action 160 × 60; ring 4 + 4 gap; level height 12; swatch
48; glass radius 114.

**Faces** (Outfit for words, DM Sans Bold for numbers): `kui_font_caption` 22,
`body` 28, `button` 26, `name` 28, `title` 34, `heading` 34, `display_40`,
`title_60`, `code` 64, `clock` 104, `code_80`, `hero_160`, plus digit-only
faces `digits_22/26/28/34/40/60`. **Use a face that holds your characters**:
clock/code/hero faces are digits-only and draw blanks for letters.

**Images**: 13 glyphs 40×40 ARGB8888 (`kui_glyph_wifi`, `_ble`, `_battery`,
`_power`, `_check`, `_x`, `_info`, `_lock`, `_usb`, `_bolt`, `_sd`, `_radio`,
`_sun`), 48 line glyphs `kui_glyph_<name>_<size>` in A8 recoloured with
`lv_obj_set_style_image_recolor()`, and `kui_wordmark`.

**Glass helpers**:

```c
kui_glass_t kui_glass_kode_dot(void);            /* 410x502, r=114 */
int  kui_glass_inset(glass, depth);              /* x where the glass starts */
bool kui_glass_rect_inside(glass, x1,y1,x2,y2);
int  kui_panel_check(glass, root, cb, user);     /* objects under a corner */
void kui_panel_draw_bezel(glass, layer, colour, edge_line);
```

**Touch maths** (no LVGL): `kui_gesture_*` (tap vs claimed drag vs rejection),
`kui_spring_*`, `kui_drag_*` (page follows finger, lands on a spring),
`kui_multitap_*` (phone keypad, draws secrets as dots).

**Kody**: `kui_kody_create/play/then/react/freeze/pause/resume/stop`. Needs
`CONFIG_LV_USE_THORVG=y`, `CONFIG_LV_USE_THORVG_INTERNAL=y`,
`CONFIG_LV_USE_LOTTIE=y`, or linking fails. One player per canvas size. Kody's
pack lives in `/kode/kode.json` on the SD card or internal FAT.

### LVGL gotchas

| Symptom | Cause |
|---|---|
| Screen freezes after a frame | a state handles the tick without calling `kscreen_tick()` |
| Sheared/striped screen | calling `lv_display_set_rotation()` instead of `kscreen_set_rotation()` |
| Crash/assert at start | a second AO started at `KODE_PRIO_USER_GUI` (one kscreen per image) |
| Text draws blanks | digits-only face used for words |
| Widgets invisible after present | create them after `kscreen_present_end()` |
| Link error `kui_kody_create` | Lottie options missing |
| Everything in the corners hidden | object under the 114 px corner; use `kui_glass_inset()` |

## UI rules to follow

- Build with **kui** components, styles and tokens; do not invent a second
  visual language.
- Nothing inside the R114 corners. Full-width rows between y 53 and y 448, 18 px
  side margins, no edge hairline.
- **Only a tap acts**: a press that travels more than ~10 px must not trigger.
- A destructive action asks, then confirms. Before something greys out or
  fails, say why.
- Holding BOT must always return to KodeOS; do not give the 3 s hold another
  meaning.
- One accent: Bold Yellow is the cursor/action colour, Kody Blue is for
  connections and selected things. Do not use both for the same role.


---

# Archivo: references/versions.md

# Versions and compatibility

Last verified: **2026-12-17**.

| Thing | Version |
|---|---|
| kode-sdk | **v0.1.6** (3 Dec 2026) |
| KodeOS | **v0.1.6** (3 Dec 2026) |
| kode-app-template | still pins **v0.1.5** |
| kode-emu | [v0.5.0](https://github.com/kodediy/kode-emu/releases/tag/v0.5.0) (esp-emu 1.6.0) |
| ESP-IDF | **v6.1.1** (v6.1 or later) |
| C5 firmware | **kode_c5 v0.1.4** (works with 0.1.4 or later) |
| Docs site | 2026-12-17 (full baseline: 176 sitemap URLs, 174 Markdown pages hashed in `scripts/docs-manifest.tsv`; 2 landing URLs have no `.md`), still shows **v0.1.5** |
| Catalog rules | `kode-apps/develop`, B1: newest release **or the one before** |

## Upstream `main` / `develop` ahead of the release

These are merged but **not in a release**; do not build an app on them unless
you are testing the unreleased SDK.

- **kode-sdk `develop` (15 Dec): app data folder.** A project's `data/` folder
  is packed into the `.kfw` package, installed under the app, and read as
  `data/<name>` by `kode_file_*`. kodeOS v0.1.6 refuses such a package
  (`why=corrupt`); wait for the next release.
- **kode-sdk `develop` (16 Dec): `kode_screen` changes.** PRs #396–#398 keep
  several screens and place their widgets, add switch, slider, progress bar,
  list and icon widgets, background pictures and `kode_screen_wait_frame()`,
  add a node stage (`kstage`) drawn by the P4's pixel accelerator, and draw
  widgets with that engine. Not in v0.1.6: the released `kode_screen` is the
  single-screen widget/canvas API documented in `standard-api.md`. Do not use
  the new calls with a v0.1.6 pin; wait for the next release.

## How to know which SDK a project uses

```bash
grep -n 'version:' main/idf_component.yml
```

The boot banner also prints `sdk <version>`. On the kodeOS console, `info`
shows `fw kodeos=… c5=…`.

## v0.1.5 vs v0.1.6 — the differences that break code

| Area | v0.1.5 | v0.1.6 |
|---|---|---|
| J3 pins | **1–14** in connector order | **IO8–IO21**, the number printed on the case |
| Pin events | `pin_1_changed` … `pin_14_changed` | `pin_8_changed` … `pin_21_changed` |
| `kode_sys_exp_*` | positions 1–14 | IO8–IO21 |
| HTTP GET | `kode_http_get(url)` | `kode_http_get(url, headers)` |
| HTTP POST | `kode_http_post(url, body)` | `kode_http_post(url, body, headers)` |
| HTTP range | `(..., total)` | `(..., total, headers)` |
| NFC text/link | 95 B write, 96 B emulation | **255 B** write, 256 B field |
| NFC message | not exposed | **491 B**, `kode_nfc_read_message/record/add_message_profile` |
| Audio recording | 30 s | **2 h** (`KODE_AUDIO_RECORD_MAX_MS`) |
| Microphone stream | none | `kode_audio_mic_open/read/close` |
| File listing name | 64 B | **96 B** + `name_cut` |
| Whole-file write path | 91 B | **87 B** (`KODE_FILE_WRITE_PATH_MAX`) |
| Compass calibration | 30 s | **60 s** |
| JPEG / `kode_draw_pixels` | none | `kode_jpeg_encode/decode` (`CONFIG_KODE_JPEG`), `kode_draw_pixels` |
| LED current | 5 mA fixed | `kode_led_set_max_current(1..24 mA)` |
| J3 5 V cut | no event | `pin_power_5v_cut` |
| Name constants | few | `KODE_BUTTON_*`, `KODE_EVENT_*`, `KODE_IMU_*`, `KODE_MAG_*`, `KODE_HAPTIC_*`, `KODE_IR_*`, `KODE_NFC_*` |

## If the project pins v0.1.5

- Keep the pins 1–14 in `kode_pin_*`, `kode_i2c/spi/uart_begin` and
  `kode_sys_exp_*`.
- Keep the old HTTP signatures (no headers).
- Use the 95 B NFC limit.
- Do not use the v0.1.6-only calls; they do not exist in v0.1.5.

If the project pins v0.1.6, use the right-hand column. Do not mix both in one
firmware.

## Component graph (v0.1.6)

```text
kodediy/kode 0.1.6
├── kode_sys 0.1.6 → kdefs, kaos, kqp, klog, khal, kdrv, kbsp
├── kdrv 0.1.6
│   ├── esp_lcd_co5300 2.2.0
│   ├── esp_hosted 2.12.9
│   ├── esp_wifi_remote 1.6.5
│   ├── esp_codec_dev 1.5.10
│   └── mqtt 1.1.0
└── khal 0.1.6
    └── esp_tinyusb 2.2.0   (only with CONFIG_KHAL_CONSOLE_DOCK)

kodediy/kode_screen 0.1.6
├── kode 0.1.6
├── kscreen 0.1.6 → kode_sys, kui, kdrv, khal, kbsp
└── kui 0.1.6
    ├── lvgl/lvgl 9.6.0~1
    └── espressif/cjson ^1.7.19
```

`kode_screen` compiles LVGL and kui into the image even if the app only calls
`kode_*`. Use it for simple UIs; a headless app should pin only `kodediy/kode`.

## Module SDKs

| Module | Latest tag | Notes |
|---|---|---|
| Camera | **v0.1.2** | lends J3 by IO on kode v0.1.6; some examples/video not run on a module |
| Mesh | **v0.1.1** | lends J3 by IO on kode v0.1.6; RX + GNSS run; TX not yet |
| Robotics | **v0.1.1** | lends J3 by IO on kode v0.1.6; not run on a module yet |
| F\*CK | **v0.2.3** | sends each band through the leg the schematic labels; J3 by IO under kode v0.1.6 |

The module SDKs work with kode v0.1.6; the app pins kode itself.

## Maintenance

Follow the [maintenance guide](https://github.com/NicMar-Dev/kode-dot-skill/blob/v1.6.0/references/maintenance.md). When the SDK changes, diff
`kode.h`, `kode_sys.h`, `kscreen.h`, `kui.h`, `kdefs.h` and `kapp_desc.h`
between release tags before adjusting API guidance or template pins.


---

# Archivo: assets/README.md

# Kode Dot app templates

Eight complete ESP-IDF projects to copy instead of starting from an empty
folder: four base templates and four expansion-module templates. All are
written against **kode SDK v0.1.6** and **ESP-IDF 6.1**.

| Folder | What it shows | Stack / wiring |
|---|---|---|
| `app_minimal_c/` | value, button, LED, button polling | `kode_screen` widgets |
| `app_canvas/` | a bouncing ball, partial repaint, full-glass canvas | `kode_screen` canvas |
| `app_lvgl_ui/` | heading, pills, level, sheet, critical battery | `kscreen` + LVGL + `kui` |
| `app_imu/` | IMU readout, `NAN` handling, status LED | `kode_screen` widgets |
| `app_camera/` | button-triggered 800 x 600 JPEG to `/sdcard/photo.jpg` | Camera on J3, task loop |
| `app_mesh/` | receive-only 868 MHz SF9 LoRa, packet RSSI/SNR/CRC log | Mesh on J3, task loop |
| `app_robotics/` | watchdog-fed motor A at 50 % for 2 s on button | Robotics on J3, task loop |
| `app_fck/` | passive 2.4 GHz Wi-Fi channel + BLE survey, no transmit | F\*CK on J3, task loop |

The four base templates use `kode_screen`, `kscreen` or `kode` alone. The four
module templates add one task-layer module component at its published tag and
set `CONFIG_KODEOS_RADIO=y`; Mesh and F\*CK also set
`CONFIG_UART_ISR_IN_IRAM=y`. Their demos are deliberately safe: no action
runs until the top button is pressed, Mesh is receive-only, Robotics sets and
feeds its watchdog, and F\*CK never transmits. Each module template's README
covers wiring and safety; recipes for both task and AO layers are in
`references/module-recipes.md`.

## Use one

```bash
cp -r app_minimal_c ~/Desktop/my_app
cd ~/Desktop/my_app
```

For a module template, copy its folder instead (for example `cp -r app_camera
~/Desktop/my_app`) and read its `README.md` first.

Then:

1. Change `project(<folder>)` in `CMakeLists.txt` to your name
   (`a-z`, `0-9`, `_`, 1–31 chars).
2. Change `KODE_APP_MANIFEST("Minimal", "tools")` in `main/app_main.c`.
3. Raise `PROJECT_VER` in `CMakeLists.txt` for each release.
4. `idf.py build`, then flash or run in `kode-emu` (kode-emu does not model
   the physical module hardware; final module checks need a real module).

## What is included

- `CMakeLists.txt` with the board-settings bootstrap;
- `sdkconfig.defaults` with the app role, console and radio settings;
- `main/CMakeLists.txt`, `main/idf_component.yml`, the C sources;
- `appdata/app.json` (colour and description);
- a README with the details.

## What is not included

These are build-ready, not publish-ready:

- `appdata/icon.png`: a square, opaque 512–4096 px icon;
- `appdata/screenshots/`: 1–4 PNGs of exactly 410 x 502;
- `ram_budget.txt`: copy the SDK template's and adjust the static lines;
- `LICENSE` (GNU GPL v3, unchanged);
- a real `README.md` for the marketplace.

See `references/publishing.md` for the catalog checklist.

## Verification

The four base templates are checked against the v0.1.6 headers (`kode.h`,
`kode_sys.h`, `kscreen.h`, `kui.h`, `kui_tokens.h`) and LVGL 9.6 with
`gcc -fsyntax-only -Wall -Wextra -Werror`. The four module templates are
checked against the published kode-sdk v0.1.6 and module SDK headers (Camera
v0.1.2, Mesh v0.1.1, Robotics v0.1.1, F\*CK v0.2.3) and the existing
`scripts/validate.sh` checks. Codex built `app_minimal_c` and `app_camera` with
ESP-IDF 6.1.1 for ESP32-P4. Hardware behavior remains unverified. Run
`scripts/ci-build.sh` (ESP-IDF 6.1.1, target `esp32p4`) or enable
`ci/github-actions-build.yml` (see `ci/README.md`) for the real `idf.py build`
of every template. The macOS setup script builds the minimal template.


---

# Archivo: ci/README.md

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

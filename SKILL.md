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
user’s language. For installation and discovery see [Codex](references/codex.md).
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

## Choose a workflow

Run scripts by absolute path from the loaded skill. Use the user's language.

- **Create / crear** — list keys with `new-app.py --list`. Choose minimal_c
  for a counter, canvas for drawing, lvgl_ui for multi-screen controls, imu
  for motion, dashboard for live LVGL sensors, wifi_http for JSON, mqtt for
  telemetry, ble for discovery or the named module for J3. Use audio_player
  for WAV playback, recorder for microphone capture, file_manager for
  read-only browsing and data_logger for CSV sensor logs. Preview the same arguments with
  `--dry-run` before generating. Implement the requested behavior after copying.
- **Modify / modificar** — run `inspect-app.py <project> --json`. Keep the
  renderer and pins. A difference from the reviewed version is advisory.
- **Migrate / migrar** — compare the original SDK with the requested release
  in `references/versions.md`, check module dependencies and API differences,
  then inspect and build again. Keep unrelated project settings intact.
- **Debug / depurar** — run `doctor.py --json` in the active shell. Check
  missing CMake registrations and the target before resolving dependency
  errors. For memory failures inspect the linker map and RAM diagnostics.
  Consult `references/troubleshooting.md` before changing configuration.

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
8. Wi-Fi, BLE, IR and J3's 3.3 V need `CONFIG_KODEOS_RADIO=y`.
   Audio alone can leave it off. Allow about 1.5 s for the C5 to enable
   the speaker amplifier before the first sound.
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
- Report build, installation, functional checks and physical tests separately.
  For radio apps check the C5 link **after** the app starts. See the
  [review scenarios](ci/README.md) for counter, IMU and BLE checks.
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
| `assets/app_dashboard/` | LVGL battery, heading and live acceleration bars |
| `assets/app_wifi_http/` | HTTPS GET and JSON title parsing |
| `assets/app_mqtt/` | MQTT battery publishing and inbox |
| `assets/app_ble/` | Bluetooth LE scanner with RSSI |
| `assets/app_audio_player/` | Play and stop WAV files from the microSD root. |
| `assets/app_recorder/` | Record up to ten seconds and save a new WAV file. |
| `assets/app_file_manager/` | Browse microSD folders and inspect file sizes. |
| `assets/app_data_logger/` | Log three acceleration axes to a new CSV file. |
| `assets/app_nfc_reader/` | NFC reader |
| `assets/app_nfc_writer/` | NFC writer |
| `assets/app_ir_remote/` | IR remote |
| `assets/app_ir_learning/` | IR learning |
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
| `scripts/doctor.py` | checks the active ESP-IDF build environment |
| `scripts/inspect-app.py` | reads a project without running its code |
| `scripts/audit.py` | runs local validation and optional upstream checks |
| `scripts/test-package.py` | checks archive parity and Codex discovery |
| `ci/README.md` | CI, weekly audit and tag release procedure |

## Provenance and working with the person

This skill is **AI-assisted**: it was assembled and checked against the
official docs and repositories, but it is not an official Kode product. Verify
a pin, a limit or a call against the SDK tag before relying on it.

- If you cannot open the docs, ask for the `.md` page; never invent a call,
  pin or address.
- The cloud is not public: you cannot install an app remotely or send commands
  to their board; only the marketplace or mobile app can install over Wi-Fi.

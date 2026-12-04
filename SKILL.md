---
name: kode-dot
description: Build, modify, debug, flash and publish apps for the Kode Dot (KodeOS) pocket device. Covers ESP-IDF 6.1 apps on the ESP32-P4 with the kode SDK (kode.h, kode_screen, kscreen, kui/LVGL), C patterns and memory rules, the display and touch, buttons, IMU/compass, audio, haptics, microSD, Wi-Fi/BLE/MQTT, NFC/RFID, infrared, power and the J3 expansion header, plus KODE_APP_MANIFEST packaging and apps.kode.diy publishing. Includes a C dialect reference, an LVGL/kui cookbook and complete buildable templates. Use for any mention of Kode Dot, KodeOS, kode-sdk, docs.kode.diy, kode_init, kode_screen, kscreen, kui, KODE_APP_MANIFEST, or a Kode `.bin` app.
metadata:
  short-description: Build and publish Kode Dot (KodeOS) apps
---

# Kode Dot apps

The Kode Dot is a pocket ESP32-P4 handheld running **KodeOS**. An app is a
**whole firmware**, not a plugin: an ESP-IDF project in C that includes the
kode SDK, calls `kode_init()` and runs on the board. KodeOS installs the built
`.bin` into its apps region and starts it; any reset returns to KodeOS.

**Last verified: 2026-12-04, kode-sdk v0.1.6.** The docs site and the upstream
template still show v0.1.5 in places. Check the project's pin before writing a
pin number or a limit:

```bash
grep -n 'version:' main/idf_component.yml
```

The differences that break code are in `references/versions.md`.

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

## Quickstart

```bash
. ~/.espressif/tools/activate_idf_v6.1.1.sh

git clone https://github.com/kodediy/kode-app-template my_app
cd my_app
```

1. In the **root** `CMakeLists.txt`, change `project(my_app)` to a name of
   `a-z`, `0-9`, `_`, 1–31 chars.
2. Set `PROJECT_VER` (raise it for every published version).
3. In `main/idf_component.yml`, pin `kodediy/kode` at **v0.1.6** (or keep
   v0.1.5; both pass catalog B1). Add `kodediy/kode_screen` for simple screens
   or `kodediy/kscreen` for LVGL, at the same tag.
4. In `main/app_main.c`, set the launcher name and category:

```c
KODE_APP_MANIFEST("My app", "tools");
```

5. `idf.py build`, then `idf.py -p <port> flash monitor`.

Display name ≤31 chars; categories are lowercase from `ai, communication,
games, media, tools, wireless`, up to four. The first files the app in the
launcher. Details: `references/project-setup.md`.

## Minimal app (plain C)

```c
/* SPDX-License-Identifier: GPL-3.0-or-later */
#include "kode.h"

KODE_APP_MANIFEST("Hello", "tools");

void app_main(void)
{
    kode_init();                      /* first, always */

    (void)kode_screen_new("Hello");
    kode_widget_t value = kode_screen_add_value("0", "presses");
    (void)kode_led_set_color(KODE_BLUE);

    while ( true )
    {
        if ( kode_button_was_pressed("top") )
        {
            static uint32_t n;
            n++;
            (void)kode_widget_set_text(value, "%u", (unsigned)n);
        }
        kode_delay(30);
    }
}
```

Build with `REQUIRES kode kode_screen` and the `kode_screen` dependency. For a
complete project, copy `assets/app_minimal_c/`; for a canvas game,
`assets/app_canvas/`; for LVGL, `assets/app_lvgl_ui/`.

## Hard rules

1. **Never `idf.py erase-flash`.** It erases KodeOS, apps, settings and
   storage, and rarely fixes anything.
2. Start from Kode's template; a plain ESP-IDF project overwrites KodeOS.
3. `kode_init()` is the first call in `app_main()`.
4. `kode.h` calls block; `kode_sys.h` calls do not.
5. An AO never blocks. A blocking call in a state handler stalls its queue and
   QP asserts. Use `kode_sys_*` or a worker.
6. A worker job's stack is in PSRAM: no flash, partition, NVS or
   `kode_setting_*` calls in it.
7. The screen needs `kode_screen` (simple) or `kscreen` (LVGL) in the
   dependency and `REQUIRES`, or the link fails.
8. Do not drive a device an SDK Active Object owns; ask its owner. J3 is the
   app's, through `kode_pin_*` / `kode_i2c_*` / `kode_spi_*` / `kode_uart_*`.
9. A failed IMU/compass read returns `NAN`; test with `isnan()`.
10. Wi-Fi, BLE, IR, the speaker amp and J3's 3.3 V need
    `CONFIG_KODEOS_RADIO=y`.
11. `KODE_DENIED` usually means busy, bad argument or owner not built: wait,
    fix, or check the Kconfig, not a fatal error.
12. Never store secrets with `kode_setting_*` / NVS; anyone can read them.
13. Hold BOT must always return to KodeOS; do not set
    `CONFIG_KODEOS_HOME_HOLD=n`.
14. In v0.1.6 J3 pins are **IO8–IO21**; v0.1.5 and the docs use 1–14.

## If you want to…

| Task | Read |
|---|---|
| Install ESP-IDF, build, flash | `references/project-setup.md` |
| Know what changed in v0.1.6 | `references/versions.md` |
| Write correct C for the SDK | `references/c-for-kode.md` |
| Look up a `kode.h` call, limit or error | `references/standard-api.md` |
| Draw a value, button or canvas | `references/ui-and-display.md` |
| Build a list, sheet, settings or animation | `references/lvgl-cookbook.md` |
| Build an AO, worker or event flow | `references/active-objects.md` |
| Wire a sensor, LED, file or power call | `references/standard-api.md`, `references/hardware.md` |
| Add BLE, HTTP, NFC, audio or IMU | `references/recipes.md` |
| Save power or handle secrets | `references/power-and-security.md` |
| Use the console or `kcli.py` | `references/console.md` |
| Test, screenshot or review | `references/testing-and-tools.md` |
| Use a module or the emulator | `references/emulator-and-modules.md` |
| Publish on apps.kode.diy | `references/publishing.md` |
| Debug a failure | `references/troubleshooting.md` |
| Write an Arduino sketch | `references/arduino.md` |

Full index: `references/index.md`.

## Quality bar

1. `kode_init()` first; no blocking `kode.h` call in an AO or ISR.
2. Sized types, constants on the left, no ternary, `snprintf` with bounds.
3. No large local arrays; big buffers in PSRAM; worker jobs touch no flash.
4. Every failure logged or deliberately `(void)`; `NAN` checked.
5. LVGL only on the owning AO thread; one renderer at `KODE_PRIO_USER_GUI`.
6. UI built only after `kscreen_open()` returns `KODE_OK`.
7. Only a tap acts; content inside the R114 corners and safe margins.
8. Destructive actions ask first; BOT hold always returns to KodeOS.
9. Pin numbers, NFC and file limits depend on the SDK tag; check `versions.md`.

## Templates

| Folder | What it is |
|---|---|
| `assets/app_minimal_c/` | plain C: value, button, LED, simple screen |
| `assets/app_canvas/` | full-glass bouncing ball, partial repaint |
| `assets/app_lvgl_ui/` | `kscreen` + LVGL + `kui`: pills, level, sheet |
| `assets/app_imu/` | IMU readout with `kode_screen` |

Each is a complete ESP-IDF project. Copy it, change `project(...)` and
`KODE_APP_MANIFEST(...)`, then `idf.py build`. See `assets/README.md`.

## Scripts

| File | Use |
|---|---|
| `scripts/macos-setup.sh` | installs ESP-IDF 6.1.1 + Rust + kode-emu and builds the template |
| `scripts/macos-preflight.sh` | read-only check on the Mac |
| `scripts/check-upstream.sh` | prints the latest SDK, template pin, docs and module tags |
| `scripts/validate.sh` | checks links, JSON/YAML, fences and script syntax |
| `scripts/package.sh` | rebuilds the ZIP, tar.gz, single Markdown and checksums |

## References

| File | It answers |
|---|---|
| `references/index.md` | task → file index |
| `references/project-setup.md` | toolchain, template, build, flash, logs |
| `references/versions.md` | v0.1.5 vs v0.1.6, graph, module SDKs, refresh |
| `references/standard-api.md` | every `kode.h` call, limits, failure shapes |
| `references/c-for-kode.md` | C dialect, memory, strings, errors, FreeRTOS |
| `references/ui-and-display.md` | `kode_screen`, canvases, `kscreen`, `kui` |
| `references/lvgl-cookbook.md` | LVGL 9.6 layout, widgets, sheets, performance |
| `references/active-objects.md` | QP/C, `kode_sys`, workers, signals |
| `references/hardware.md` | pins, buses, addresses, power, modules |
| `references/emulator-and-modules.md` | `kode-emu`, Camera/Mesh/Robotics/F\*CK |
| `references/recipes.md` | BLE, HTTP headers, NFC, audio, IMU |
| `references/power-and-security.md` | battery, TLS, pairing, secrets |
| `references/console.md` | console verbs, `kcli.py`, BLE console |
| `references/testing-and-tools.md` | `kode-emu review`, tests, screenshots |
| `references/publishing.md` | `appdata/`, screenshots, catalog rules |
| `references/troubleshooting.md` | symptoms and exact error strings |
| `references/arduino.md` | Arduino board entry, pins, limits |

## Provenance and working with the person

This skill is **AI-assisted**: it was assembled and checked against the
official docs and repositories, but it is not an official Kode product. Verify
a pin, a limit or a call against the SDK tag before relying on it.

- Ask whether the Kode Dot is on a **data** USB-C cable before flashing.
- Build first; building needs no board. Use `kode-emu` if no board is present.
- Tell them what they should see: the boot banner, the app line,
  `Project build complete`, and Back + Left (2 s) to return to KodeOS.
- If you cannot open the docs, ask for the `.md` page; never invent a call,
  pin or address.
- The cloud is not public: you cannot install an app remotely or send commands
  to their board; only the marketplace or mobile app can install over Wi-Fi.

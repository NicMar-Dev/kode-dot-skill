# Kode Dot app templates

Twenty complete ESP-IDF projects to copy instead of starting from an empty
folder: four base templates, four sensor/network examples, four audio/storage examples and four module templates. All are
written against **kode SDK v0.1.6** and **ESP-IDF 6.1**.

| Folder | What it shows | Stack / wiring |
|---|---|---|
| `app_minimal_c/` | value, button, LED, button polling | `kode_screen` widgets |
| `app_canvas/` | a bouncing ball, partial repaint, full-glass canvas | `kode_screen` canvas |
| `app_lvgl_ui/` | heading, pills, level, sheet, critical battery | `kscreen` + LVGL + `kui` |
| `app_imu/` | IMU readout, `NAN` handling, status LED | `kode_screen` widgets |
| `app_dashboard/` | LVGL battery, heading and live acceleration bars | kscreen + LVGL |
| `app_wifi_http/` | HTTPS GET and JSON title parsing | kode_screen + radio |
| `app_mqtt/` | MQTT battery publishing and inbox | kode_screen + radio |
| `app_ble/` | Bluetooth LE scanner with RSSI | kode_screen + radio |
| `app_audio_player/` | Play and stop WAV files from the microSD root. | kode_screen + microSD |
| `app_recorder/` | Record up to ten seconds and save a new WAV file. | kode_screen + microSD |
| `app_file_manager/` | Browse microSD folders and inspect file sizes. | kode_screen + microSD |
| `app_data_logger/` | Log three acceleration axes to a new CSV file. | kode_screen + microSD |
| `app_nfc_reader/` | NFC reader | kode_screen |
| `app_nfc_writer/` | NFC writer | kode_screen |
| `app_ir_remote/` | IR remote | kode_screen |
| `app_ir_learning/` | IR learning | kode_screen |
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
`scripts/validate.sh` checks. GitHub Actions built the first twelve templates in v1.8.1 with
ESP-IDF 6.1.1 for ESP32-P4. Hardware behavior remains unverified. Run
`scripts/ci-build.sh` (ESP-IDF 6.1.1, target `esp32p4`) or use
GitHub Actions (see `ci/README.md`) for the real `idf.py build`
of every template. The macOS setup script builds the minimal template.

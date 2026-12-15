# Reference index

Read `SKILL.md` first. It routes a request to one or two of these files; do
not read them all for one task.

## By intent

| The person wants to… | Read, in this order |
|---|---|
| Install the toolchain, create a project, build, flash | `project-setup.md` |
| Understand which SDK version a project uses | `versions.md` |
| Write a first C app | `c-for-kode.md`, `standard-api.md`, `assets/app_minimal_c/` |
| Draw a value, a button or a whole canvas | `ui-and-display.md`, `assets/app_canvas/` |
| Build a list, a sheet, a settings screen or an animation | `lvgl-cookbook.md`, `assets/app_lvgl_ui/` |
| Animate Kody or build/install a Kody pack | `kody-and-assets.md`, `lvgl-cookbook.md` |
| React to events, run work off the AO step | `active-objects.md` |
| Look up a `kode_sys` request, answer signal or answer struct | `kode-sys.md`, `active-objects.md` |
| Read the IMU, compass, buttons, LED, files or power | `standard-api.md`, `hardware.md` |
| Use Wi-Fi, BLE (incl. HID), HTTP or MQTT | `standard-api.md`, `recipes.md`, `power-and-security.md` |
| Use NFC, RFID or infrared | `standard-api.md`, `recipes.md` |
| Play/stream or record audio | `standard-api.md`, `recipes.md` |
| Rest parts of the board or sleep/power off | `recipes.md`, `power-and-security.md` |
| Use a Camera, Mesh, Robotics or F\*CK module | `module-recipes.md`, `emulator-and-modules.md`, `assets/README.md` |
| Run without a board | `emulator-and-modules.md` |
| Debug a build, a boot loop, a black screen or a refused call | `troubleshooting.md`, `testing-and-tools.md` |
| Use the kodeOS console or `kcli.py` | `console.md` |
| Test an app or take screenshots | `testing-and-tools.md` |
| Publish on apps.kode.diy | `publishing.md` |
| Write an Arduino sketch | `arduino.md` |
| Know what changed in a release | `versions.md`, `CHANGELOG.md` |

## By layer

| File | It answers |
|---|---|
| `project-setup.md` | ESP-IDF 6.1, template, dependency pins, build, flash, logs |
| `versions.md` | v0.1.5 vs v0.1.6, component graph, module SDKs, how to refresh |
| `standard-api.md` | Every `kode.h` call, limits, failure shapes, v0.1.6 changes |
| `c-for-kode.md` | C dialect, memory, strings, errors, FreeRTOS, style, debugging |
| `ui-and-display.md` | `kode_screen`, canvases, `kscreen`, `kui`, tokens, fonts, glass |
| `lvgl-cookbook.md` | LVGL 9.6 layout, widgets, sheets, events, performance, recipes |
| `kody-and-assets.md` | Kody/Lottie player, `kui_pack`, `kode.json`, pack install and limits |
| `active-objects.md` | QP/C, workers, queues, signals, console registration |
| `kode-sys.md` | Complete `kode_sys` map: 47 requests, 43 commands, 48 immediates, answer signals and structs |
| `hardware.md` | Pins, buses, I2C addresses, power, modules, electrical limits |
| `emulator-and-modules.md` | `kode-emu`, module SDK versions/install and catalog B1 |
| `module-recipes.md` | Task and AO recipes for Camera, Mesh, Robotics and F\*CK |
| `recipes.md` | BLE HID, HTTP, MQTT, RFID, IR, audio stream, low-power rest, IMU |
| `power-and-security.md` | Battery budget, TLS, BLE pairing, secrets, NVS |
| `console.md` | kodeOS console verbs, `kcli.py`, BLE console |
| `testing-and-tools.md` | `kode-emu review`, `test component=…`, host tests, screenshots |
| `publishing.md` | `appdata/`, screenshots, catalog rules, marketplace |
| `troubleshooting.md` | Symptoms and exact error strings |
| `arduino.md` | Arduino board entry, pins, what works, upload |

## Templates

| Folder | Shows |
|---|---|
| `assets/app_minimal_c/` | plain C, widgets, buttons, LED |
| `assets/app_canvas/` | full-glass canvas, partial repaint |
| `assets/app_lvgl_ui/` | `kscreen` + LVGL + `kui`: pills, level, sheet |
| `assets/app_imu/` | IMU readout with `kode_screen` |
| `assets/app_camera/` | Camera: button-triggered JPEG |
| `assets/app_mesh/` | Mesh: receive-only LoRa |
| `assets/app_robotics/` | Robotics: watchdog-fed motor demo |
| `assets/app_fck/` | F\*CK: passive Wi-Fi/BLE survey |

## Golden path

1. `project-setup.md` → build the template.
2. `assets/app_minimal_c/` → change one thing.
3. `c-for-kode.md` → keep the C correct.
4. `troubleshooting.md` → when it fails.
5. `publishing.md` → when it works.

## Version reminder

The skill targets **kode-sdk v0.1.6**. The docs site and the upstream template
still show v0.1.5 in places; `versions.md` lists the differences.

# Reference index

[Official documentation · ES / EN](official.md) · [Maintenance](maintenance.md)

Read `SKILL.md` first. It routes a request to one or two of these files; do
not read them all for one task.

## By intent

| The person wants to… | Read, in this order |
|---|---|
| Install, invoke or update the skill in Codex | [Codex · ES / EN](codex.md) |
| Install the toolchain, create a project, build, flash | [project-setup.md](project-setup.md) |
| Understand which SDK version a project uses | [versions.md](versions.md) |
| Write a first C app | [c-for-kode.md](c-for-kode.md), [standard-api.md](standard-api.md), [assets/app_minimal_c/](../assets/app_minimal_c/) |
| Draw a value, a button or a whole canvas | [ui-and-display.md](ui-and-display.md), [assets/app_canvas/](../assets/app_canvas/) |
| Build a list, a sheet, a settings screen or an animation | [lvgl-cookbook.md](lvgl-cookbook.md), [assets/app_lvgl_ui/](../assets/app_lvgl_ui/) |
| Animate Kody or build/install a Kody pack | [kody-and-assets.md](kody-and-assets.md), [lvgl-cookbook.md](lvgl-cookbook.md) |
| React to events, run work off the AO step | [active-objects.md](active-objects.md) |
| Look up a `kode_sys` request, answer signal or answer struct | [kode-sys.md](kode-sys.md), [active-objects.md](active-objects.md) |
| Read the IMU, compass, buttons, LED, files or power | [standard-api.md](standard-api.md), [hardware.md](hardware.md) |
| Use Wi-Fi, BLE (incl. HID), HTTP or MQTT | [standard-api.md](standard-api.md), [recipes.md](recipes.md), [power-and-security.md](power-and-security.md) |
| Use NFC, RFID or infrared | [standard-api.md](standard-api.md), [recipes.md](recipes.md) |
| Browse microSD or log sensor readings | [app_file_manager](../assets/app_file_manager/), [app_data_logger](../assets/app_data_logger/) |
| Play/stream or record audio | [app_audio_player](../assets/app_audio_player/), [app_recorder](../assets/app_recorder/), [standard-api.md](standard-api.md), [recipes.md](recipes.md) |
| Rest parts of the board or sleep/power off | [recipes.md](recipes.md), [power-and-security.md](power-and-security.md) |
| Start from a sensor or network template | [app_dashboard](../assets/app_dashboard/), [app_wifi_http](../assets/app_wifi_http/), [app_mqtt](../assets/app_mqtt/), [app_ble](../assets/app_ble/) |
| Use a Camera, Mesh, Robotics or F\*CK module | [module-recipes.md](module-recipes.md), [emulator-and-modules.md](emulator-and-modules.md), [assets/README.md](../assets/README.md) |
| Run without a board | [emulator-and-modules.md](emulator-and-modules.md) |
| Debug a build, a boot loop, a black screen or a refused call | [troubleshooting.md](troubleshooting.md), [testing-and-tools.md](testing-and-tools.md) |
| Use the kodeOS console or `kcli.py` | [console.md](console.md) |
| Test an app or take screenshots | [testing-and-tools.md](testing-and-tools.md) |
| Publish on apps.kode.diy | [publishing.md](publishing.md) |
| Write an Arduino sketch | [arduino.md](arduino.md) |
| Know what changed in a release | [versions.md](versions.md), [CHANGELOG.md](../CHANGELOG.md) |

## By layer

| File | It answers |
|---|---|
| [project-setup.md](project-setup.md) | ESP-IDF 6.1, template, dependency pins, build, flash, logs |
| [versions.md](versions.md) | v0.1.5 vs v0.1.6, component graph, module SDKs, how to refresh |
| [standard-api.md](standard-api.md) | Every `kode.h` call, limits, failure shapes, v0.1.6 changes |
| [c-for-kode.md](c-for-kode.md) | C dialect, memory, strings, errors, FreeRTOS, style, debugging |
| [ui-and-display.md](ui-and-display.md) | `kode_screen`, canvases, `kscreen`, `kui`, tokens, fonts, glass |
| [lvgl-cookbook.md](lvgl-cookbook.md) | LVGL 9.6 layout, widgets, sheets, events, performance, recipes |
| [kody-and-assets.md](kody-and-assets.md) | Kody/Lottie player, `kui_pack`, `kode.json`, pack install and limits |
| [active-objects.md](active-objects.md) | QP/C, workers, queues, signals, console registration |
| [kode-sys.md](kode-sys.md) | Complete `kode_sys` map: 47 requests, 43 commands, 48 immediates, answer signals and structs |
| [hardware.md](hardware.md) | Pins, buses, I2C addresses, power, modules, electrical limits |
| [emulator-and-modules.md](emulator-and-modules.md) | `kode-emu`, module SDK versions/install and catalog B1 |
| [module-recipes.md](module-recipes.md) | Task and AO recipes for Camera, Mesh, Robotics and F\*CK |
| [recipes.md](recipes.md) | BLE HID, HTTP, MQTT, RFID, IR, audio stream, low-power rest, IMU |
| [power-and-security.md](power-and-security.md) | Battery budget, TLS, BLE pairing, secrets, NVS |
| [console.md](console.md) | kodeOS console verbs, `kcli.py`, BLE console |
| [testing-and-tools.md](testing-and-tools.md) | `kode-emu review`, `test component=…`, host tests, screenshots |
| [publishing.md](publishing.md) | `appdata/`, screenshots, catalog rules, marketplace |
| [troubleshooting.md](troubleshooting.md) | Symptoms and exact error strings |
| [arduino.md](arduino.md) | Arduino board entry, pins, what works, upload |

## Templates

| Folder | Shows |
|---|---|
| [assets/app_minimal_c/](../assets/app_minimal_c/) | plain C, widgets, buttons, LED |
| [assets/app_canvas/](../assets/app_canvas/) | full-glass canvas, partial repaint |
| [assets/app_lvgl_ui/](../assets/app_lvgl_ui/) | `kscreen` + LVGL + `kui`: pills, level, sheet |
| [assets/app_imu/](../assets/app_imu/) | IMU readout with `kode_screen` |
| [assets/app_dashboard/](../assets/app_dashboard/) | LVGL battery, heading and live acceleration bars |
| [assets/app_wifi_http/](../assets/app_wifi_http/) | HTTPS GET and JSON title parsing |
| [assets/app_mqtt/](../assets/app_mqtt/) | MQTT battery publishing and inbox |
| [assets/app_ble/](../assets/app_ble/) | Bluetooth LE scanner with RSSI |
| [assets/app_audio_player/](../assets/app_audio_player/) | Play and stop WAV files from the microSD root. |
| [assets/app_recorder/](../assets/app_recorder/) | Record up to ten seconds and save a new WAV file. |
| [assets/app_file_manager/](../assets/app_file_manager/) | Browse microSD folders and inspect file sizes. |
| [assets/app_data_logger/](../assets/app_data_logger/) | Log three acceleration axes to a new CSV file. |
| [assets/app_nfc_reader/](../assets/app_nfc_reader/) | NFC reader |
| [assets/app_nfc_writer/](../assets/app_nfc_writer/) | NFC writer |
| [assets/app_ir_remote/](../assets/app_ir_remote/) | IR remote |
| [assets/app_ir_learning/](../assets/app_ir_learning/) | IR learning |
| [assets/app_camera/](../assets/app_camera/) | Camera: button-triggered JPEG |
| [assets/app_mesh/](../assets/app_mesh/) | Mesh: receive-only LoRa |
| [assets/app_robotics/](../assets/app_robotics/) | Robotics: watchdog-fed motor demo |
| [assets/app_fck/](../assets/app_fck/) | F\*CK: passive Wi-Fi/BLE survey |

## Golden path

1. [project-setup.md](project-setup.md) → build the template.
2. [assets/app_minimal_c/](../assets/app_minimal_c/) → change one thing.
3. [c-for-kode.md](c-for-kode.md) → keep the C correct.
4. [troubleshooting.md](troubleshooting.md) → when it fails.
5. [publishing.md](publishing.md) → when it works.

## Version reminder

The skill targets **kode-sdk v0.1.6**. The docs site and the upstream template
still show v0.1.5 in places; [versions.md](versions.md) lists the differences.

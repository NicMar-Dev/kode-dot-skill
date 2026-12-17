# app_fck

A complete, buildable Kode Dot app for the **F\*CK module** (ESP32-C5
Wi-Fi/BLE, nRF54L15 2.4 GHz, CC1101 sub-GHz and GNSS) on J3, using the task
layer `fck.h` from kode-fck-sdk v0.2.3.

- passive demo only: it never calls a transmit API (no active Wi-Fi probe
  scan, no nRF ping or echo, no sub-GHz send);
- finds the module on J3 (recognised upright);
- nothing is scanned at start-up: press **top** to run a passive 2.4 GHz
  Wi-Fi channel survey (`fck_wifi_channels()`, 13 channels, 200 ms dwell)
  followed by a passive BLE scan (`fck_ble_scan()`, 5 s);
- logs only channel numbers, frame counts, signal levels and advertiser
  counts: never network names, device addresses or payloads;
- result arrays are static (about 15 KB), not on the task stack;
- **bottom (Back)** calls `fck_end()` and returns to kodeOS; holding
  **bottom** goes home through kodeOS. A survey blocks for roughly 10 s, so
  its output appears as the scans finish.

## Wiring, radio and legal cautions

- Plug the F\*CK module into J3 with the Dot switched off; the module is
  recognised upright.
- This app only listens, so no antenna is required for the scans; antennas
  improve what is heard.
- J3's 3.3 V supply is switched by the Dot's C5 over the radio link, so
  `CONFIG_KODEOS_RADIO=y` is set, and `CONFIG_UART_ISR_IN_IRAM=y` keeps the
  module's UART interrupts reachable while flash is written.
- **The SDK does not enforce country limits.** Frequencies, power, duty cycle
  and the kind of transmission allowed are the app's responsibility. If you
  extend this template to transmit (C5 Wi-Fi probe requests, nRF 2.4 GHz ping
  or echo, CC1101 sub-GHz), check local law first, fit an antenna or 50 Ω
  load on the correct SMA, and only transmit to remotes you own. Rolling
  codes are read-only and refused for transmission.
- Typed calls need compatible module firmware (`fck_firmware()`). While the
  GNSS receiver runs it can take over the module's I2C expander after about
  0.42 s, so nRF reset/power and some sub-GHz calls may fail until
  `fck_gnss_end()`.

## Build and flash

Requires ESP-IDF 6.1 and internet access on the first build to fetch kode-sdk,
the F\*CK SDK and kbsp's board settings (the first configure fetches them and
configures twice).

```bash
idf.py build
# image: build/app_fck.bin
idf.py -p /dev/cu.usbmodem* flash monitor
```

## Buttons

| Button | Action |
|---|---|
| top | Run the passive 2.4 GHz Wi-Fi channel survey, then the passive BLE scan |
| bottom (short) | `fck_end()` then `kode_exit()` |
| bottom (hold) | kodeOS returns home |

## Files

| File | What it does |
|---|---|
| `main/app_main.c` | manifest, module wait, top-button passive survey, clean end |
| `main/idf_component.yml` | pins `kodediy/kode` v0.1.6 and `kodediy/fck` v0.2.3 |
| `main/CMakeLists.txt` | `REQUIRES kode fck` |
| `sdkconfig.defaults` | app role, console, radio on, Wi-Fi/net off, UART ISR in IRAM |
| `appdata/app.json` | catalog colour and description |

## Validation caveat

F\*CK SDK v0.2.3 release notes fix each band passing through the leg the
schematic labels, and the module lends J3 by IO under kode-sdk v0.1.6. This
template is passive-only and was checked against the v0.2.3 headers and built for ESP32-P4
with ESP-IDF 6.1.1 in CI. Hardware testing remains pending. Radio
tests and any later transmit path need a real module, antennas as appropriate
and local legal review.

## References

- `references/module-recipes.md` — F\*CK task-layer calls, passive scans and radio caveats
- `references/project-setup.md` — ESP-IDF setup, build and flash
- `references/versions.md` — module SDK tags and kode-sdk v0.1.6
- `references/emulator-and-modules.md` — emulator and catalog module rules
- `references/publishing.md` — adding icon, screenshots and catalog metadata

# app_mesh

A complete, buildable Kode Dot app for the **Mesh module** (LR2021 LoRa and
GNSS) on J3, using the task layer `mesh.h` from kode-mesh-sdk v0.1.1.

- receive-only LoRa demo: **no transmit call is made anywhere in the app**;
- finds the module on J3 (upright only);
- nothing is configured or received at start-up: press **top** once to
  configure 868 MHz at SF9 with the region's power cap and turn continuous
  receive on; press **top** again to toggle the receiver off or on;
- logs each packet's length, RSSI, SNR and CRC verdict, never the payload;
- **bottom (Back)** calls `mesh_stop()` and `mesh_end()` and returns to
  kodeOS; holding **bottom** goes home through kodeOS.

## Wiring, antenna and safety

- Plug the Mesh module into J3 with the Dot switched off. This release
  recognises the module upright only.
- **No antenna is required to run the receiver**, though an antenna on the
  sub-GHz SMA (J501) extends range.
- J3's 3.3 V supply is switched by the Dot's C5 over the radio link, so
  `CONFIG_KODEOS_RADIO=y` is set. Wi-Fi/net/channel are off, and
  `CONFIG_UART_ISR_IN_IRAM=y` keeps the module's UART interrupts reachable
  while flash is written.
- If you add transmission later, fit an antenna or 50 Ω load on the SMA of
  the band used, confirm it only after the person says so, respect the
  868 MHz duty budget, and check local radio rules (868 MHz is a European
  band). This template never transmits.

## Build and flash

Requires ESP-IDF 6.1 and internet access on the first build to fetch kode-sdk,
the Mesh SDK and kbsp's board settings (the first configure fetches them and
configures twice).

```bash
idf.py build
# image: build/app_mesh.bin
idf.py -p /dev/cu.usbmodem* flash monitor
```

## Buttons

| Button | Action |
|---|---|
| top (before radio is set) | Configure 868 MHz SF9 and start continuous receive |
| top (after radio is set) | Toggle the continuous receiver off or on |
| bottom (short) | `mesh_stop()`, `mesh_end()` then `kode_exit()` |
| bottom (hold) | kodeOS returns home |

## Files

| File | What it does |
|---|---|
| `main/app_main.c` | manifest, module wait, radio setup, receive poll, clean end |
| `main/idf_component.yml` | pins `kodediy/kode` v0.1.6 and `kodediy/mesh` v0.1.1 |
| `main/CMakeLists.txt` | `REQUIRES kode mesh` |
| `sdkconfig.defaults` | app role, console, radio on, Wi-Fi/net off, UART ISR in IRAM |
| `appdata/app.json` | catalog colour and description |

## Validation caveat

Mesh SDK v0.1.1 validation: the module was found, the radio was begun, both
bands received and GNSS NMEA streamed on a module; **transmitting has not
been run on a module with this version**. This template is receive-only and
was checked against the v0.1.1 headers and built for ESP32-P4
with ESP-IDF 6.1.1 in CI. Hardware testing remains pending.

## References

- `references/module-recipes.md` — Mesh task-layer calls, antenna notes and validation caveats
- `references/project-setup.md` — ESP-IDF setup, build and flash
- `references/versions.md` — module SDK tags and kode-sdk v0.1.6
- `references/emulator-and-modules.md` — emulator and catalog module rules
- `references/publishing.md` — adding icon, screenshots and catalog metadata

# app_minimal_c

A complete, buildable Kode Dot app in plain C, with no Active Object:

- one value widget with the number of Action-button presses;
- one button on the glass that resets the count;
- the Back button toggles the RGB status LED;
- the simple screen (`kode_screen`) and its widgets, no LVGL in this file.

## Build

Requires ESP-IDF 6.1 active and the kode SDK fetched by the component manager.

```bash
idf.py build
# image: build/app_minimal_c.bin
```

Flash with the Kode Dot on a data USB-C cable:

```bash
idf.py -p /dev/cu.usbmodem* flash monitor
```

## Files

| File | What it does |
|---|---|
| `main/app_main.c` | The whole app: manifest, `kode_init()`, screen and loop |
| `main/idf_component.yml` | Pins `kodediy/kode` and `kodediy/kode_screen` at v0.1.6 |
| `main/CMakeLists.txt` | `REQUIRES kode kode_screen` |
| `sdkconfig.defaults` | App role, console, radio off |
| `appdata/app.json` | Catalog colour and description (add an icon and screenshots to publish) |

## What to change first

1. `project(app_minimal_c)` in `CMakeLists.txt` to your project name.
2. `KODE_APP_MANIFEST("Minimal", "tools")` to your display name and category.
3. `appdata/app.json` and the app icon for publishing.

The full API is in the skill's `references/standard-api.md`; the screen rules
are in `references/ui-and-display.md` and `references/lvgl-cookbook.md`.

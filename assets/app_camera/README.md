# app_camera

A complete, buildable Kode Dot app for the **Camera module** (OV5640) on J3,
using the task layer `camera.h` from kode-camera-sdk v0.1.2.

- finds the camera on J3 (either way up) and waits for preview frames;
- nothing is photographed at start-up: press the **top (Action)** button to
  take an upright 800 x 600 preview JPEG at quality 90 to
  `/sdcard/photo.jpg`;
- recovers a save interrupted by a power cut before saving the same path;
- logs the result or the failure reason via `kode_print()` and
  `camera_error()`;
- **bottom (Back)** ends the camera and returns to kodeOS; holding **bottom**
  goes home through kodeOS.

## Wiring and safety

- Plug the Camera module into J3 with the Dot switched off. It fits either
  way up; the SDK turns photos upright.
- Insert a FAT32 microSD card: `/sdcard/photo.jpg` is the card's root.
  `camera_photo_save_with_options()` checks the folder before the shutter.
- No extra wiring. J3's 3.3 V supply is switched by the Dot's C5 over the
  radio link, so `CONFIG_KODEOS_RADIO=y` is required.
- The template takes the 800 x 600 preview path only and never reserves the
  23.4 MB PSRAM block needed for 2 MP or 5 MP stills.

## Build and flash

Requires ESP-IDF 6.1 and internet access on the first build to fetch kode-sdk,
the Camera SDK and kbsp's board settings (the first configure fetches them
and configures twice).

```bash
idf.py build
# image: build/app_camera.bin
idf.py -p /dev/cu.usbmodem* flash monitor
```

The Kconfig lines the Camera SDK needs (`CONFIG_CAMERA_OV5640=y` and the four
format-table lines) are in `sdkconfig.defaults`, together with
`CONFIG_KODEOS_RADIO=y` and Wi-Fi/net/channel off.

## Buttons

| Button | Action |
|---|---|
| top | Take and save `/sdcard/photo.jpg` (800 x 600, quality 90) |
| bottom (short) | `camera_end()` then `kode_exit()` |
| bottom (hold) | kodeOS returns home |

## Files

| File | What it does |
|---|---|
| `main/app_main.c` | manifest, `camera_begin()`, button loop, photo save, clean end |
| `main/idf_component.yml` | pins `kodediy/kode` v0.1.6 and `kodediy/camera` v0.1.2 |
| `main/CMakeLists.txt` | `REQUIRES kode camera` |
| `sdkconfig.defaults` | app role, console, radio on, Wi-Fi/net off, OV5640 tables |
| `appdata/app.json` | catalog colour and description |

## Validation caveat

Camera SDK v0.1.2 has **partial hardware validation**: its `module`, `photo`
and `settings` examples ran on a module, while `viewer`, `video`,
`console_actions`, a v1.1 module and the movie audio offset against picture
had not run on a module with this version when reviewed. This template uses
the task-layer preview photo-save path; it was checked against the v0.1.2
headers and built with ESP-IDF 6.1.1 for ESP32-P4. This template has
not been tested on a board in this environment.

## References

- `references/module-recipes.md` — Camera task-layer calls and validation notes
- `references/project-setup.md` — ESP-IDF setup, build and flash
- `references/versions.md` — module SDK tags and kode-sdk v0.1.6
- `references/emulator-and-modules.md` — emulator and catalog module rules
- `references/publishing.md` — adding icon, screenshots and catalog metadata

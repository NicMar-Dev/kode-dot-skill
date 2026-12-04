# Kode Dot app templates

Four complete ESP-IDF projects to copy instead of starting from an empty
folder. All are written against **kode SDK v0.1.6** and **ESP-IDF 6.1**.

| Folder | What it shows | Screen stack |
|---|---|---|
| `app_minimal_c/` | value, button, LED, button polling | `kode_screen` widgets |
| `app_canvas/` | a bouncing ball, partial repaint, full-glass canvas | `kode_screen` canvas |
| `app_lvgl_ui/` | heading, pills, level, sheet, critical battery | `kscreen` + LVGL + `kui` |
| `app_imu/` | IMU readout, `NAN` handling, status LED | `kode_screen` widgets |

## Use one

```bash
cp -r app_minimal_c ~/Desktop/my_app
cd ~/Desktop/my_app
```

Then:

1. Change `project(<folder>)` in `CMakeLists.txt` to your name
   (`a-z`, `0-9`, `_`, 1–31 chars).
2. Change `KODE_APP_MANIFEST("Minimal", "tools")` in `main/app_main.c`.
3. Raise `PROJECT_VER` in `CMakeLists.txt` for each release.
4. `idf.py build`, then flash or run in `kode-emu`.

## What is included

- `CMakeLists.txt` with the board-settings bootstrap;
- `sdkconfig.defaults` with the app role, console and radio off;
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

The templates are checked against the v0.1.6 headers (`kode.h`, `kode_sys.h`,
`kscreen.h`, `kui.h`, `kui_tokens.h`) and LVGL 9.6 with
`gcc -fsyntax-only -Wall -Wextra -Werror`. They have not been linked with
ESP-IDF in this environment because ESP-IDF is not installed here; the macOS
setup script builds the template project, and `idf.py build` is the final
check.

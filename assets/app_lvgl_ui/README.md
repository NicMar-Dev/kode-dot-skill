# app_lvgl_ui

A complete, buildable Kode Dot app with a real UI:

- `kscreen` puts LVGL 9.6 on the 410 x 502 glass from one Active Object;
- `kui` draws the heading, three pills and a brightness level;
- tapping a pill opens a `kui_sheet_create()` card over the glass;
- the sheet's answer button closes it;
- the critical-battery notice is wired to `kscreen_critical()`.

It is the template to copy for a settings screen, a list, a dialog or any UI
that needs LVGL rather than the simple `kode_screen` widgets.

## Build

```bash
idf.py build
# image: build/app_lvgl_ui.bin
```

Flash with the Kode Dot on a data USB-C cable:

```bash
idf.py -p /dev/cu.usbmodem* flash monitor
```

## Files

| File | What it does |
|---|---|
| `main/app_main.c` | Manifest, `kode_init()`, AO construction and start |
| `main/app_ao.c` | The state machine: open the panel, build the UI, feed touch/tick |
| `main/app_ao.h` | The AO's two public calls |
| `main/idf_component.yml` | `kodediy/kode` + `kodediy/kscreen` at v0.1.6 |
| `main/CMakeLists.txt` | `REQUIRES kode`, `PRIV_REQUIRES kscreen` |
| `sdkconfig.defaults` | App role, console, radio off |
| `appdata/app.json` | Catalog metadata (add icon and screenshots to publish) |

## The parts worth copying

- `kscreen_ctor()`, `kscreen_start()`, `kscreen_open()` and the five event
  routes (`tick`, `touch`, `repaint`, `park`, `critical`).
- `kui_flex_create()` for the page and `kui_flex_create()` again for a row.
- `kui_pill_create()` for the rows, with `lv_event_get_user_data()` carrying
  the index.
- `kui_sheet_create()` children looked up by the documented names:
  `card/hdr_title`, `card/hdr_sub`, `card/body`, `card/actions/btn/btn_text`.
- `kui_level_create()` with `LV_EVENT_VALUE_CHANGED`.

## Rules this template follows

- The AO never blocks; LVGL runs only on its thread.
- One renderer at `KODE_PRIO_USER_GUI`.
- The glass is built only after `kscreen_open()` returns `KODE_OK`.
- The sheet starts hidden and is shown on a tap.
- Nothing sits in the 114 px corners; the page uses the safe margins.

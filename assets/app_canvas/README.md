# app_canvas

A complete, buildable Kode Dot app that draws on the full 410 x 502 canvas:

- a blue ball bounces inside the glass;
- the Action button switches it between blue and yellow;
- the Back button resets it;
- only the old and new discs are repainted each frame, not the whole screen.

It uses `kode_screen_add_canvas()` and the `kode_draw_*` / `kode_fill_*` calls
from `kode.h`, with no LVGL in this file.

## Build

```bash
idf.py build
# image: build/app_canvas.bin
```

Flash with the Kode Dot on a data USB-C cable:

```bash
idf.py -p /dev/cu.usbmodem* flash monitor
```

## Files

| File | What it does |
|---|---|
| `main/app_main.c` | The canvas, the ball, the bounds and the loop |
| `main/idf_component.yml` | `kodediy/kode` + `kodediy/kode_screen` at v0.1.6 |
| `sdkconfig.defaults` | App role, console, radio off |

## Notes

- The play area starts at y = 90 so the title and the controls are never
  painted over by the ball.
- `paint_hud()` is called once and after a reset; the animation only paints
  two discs per frame.
- For a game that draws whole frames, see `kscreen_present()` in
  `references/ui-and-display.md` and the LVGL template.

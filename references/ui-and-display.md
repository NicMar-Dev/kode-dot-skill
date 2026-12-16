# Display and UI

Source: <https://docs.kode.diy/device/display>, [sdk/kscreen](https://docs.kode.diy/sdk/kscreen), [sdk/kui](https://docs.kode.diy/sdk/kui),
[internals/gui/*](official.md), and the catalog's `RULES.md`.

This page is the API reference. For layout, widgets, sheets, events, fonts,
performance and recipes, read `references/lvgl-cookbook.md`. For Kody/Lottie
and Kody animation packs, read `references/kody-and-assets.md`. For the C
dialect and memory rules, read `references/c-for-kode.md`. Complete projects:
`assets/app_minimal_c/`, `assets/app_canvas/`, `assets/app_lvgl_ui/`.

## Two ways to draw

| Stack | API | Threading | Use |
|---|---|---|---|
| **Simple screen** | `kode_screen_new()`, widgets, canvases | blocking task | menus, readouts, a canvas game, a drawing pad |
| **LVGL** | `kscreen` + LVGL 9.6 + `kui` | one AO, non-blocking | scrolling lists, sheets, animations, rich layout |

Both target the same 410 × 502 AMOLED. Never mix them in one app.

## The glass

- **410 × 502 pixels**, origin top-left, x right, y down.
- Visible corners have **114 px radius**; anything under the silk screen is
  invisible.
- A full-width row stays between **y 53 and y 448**, with **18 px side
  margins**. No hairline on the very edge.
- Pixels come from the panel in RGB565 (16-bit). Black pixels are off and cost
  no power; white costs the most.
- Brightness: `kode_display_set_brightness(pct)`, 0 (black but touch works) or
  5–100. Not stored; the user's level returns when the app ends.
- Sleep: `kode_display_sleep(true)`. The panel and its link go off; touch still
  reads. When the app jumps in, KodeOS has switched the screen off — **draw
  something or set brightness, or the screen stays black**.

## Simple screen (`kode_screen`)

Needs the component:

```yaml
# main/idf_component.yml
  kodediy/kode_screen:
    git: https://github.com/kodediy/kode-sdk.git
    path: components/kode_screen
    version: v0.1.6
```

```cmake
idf_component_register(SRCS "app_main.c" INCLUDE_DIRS "." REQUIRES kode kode_screen)
```

### Widgets

One screen at a time. Widgets stack under the last one, top-to-bottom, centred.
A title header is optional. Up to 32 widgets, 4 canvases, 4 images.

```c
(void)kode_screen_new("Settings");                       /* or NULL for no header */
kode_widget_t temp = kode_screen_add_value("21.5", "°C");
kode_widget_t go   = kode_screen_add_button("Start");
(void)kode_screen_add_text("Hold the Action button");

if (kode_widget_was_pressed(go)) { /* ... */ }
(void)kode_widget_set_text(temp, "%.1f", value);
(void)kode_widget_set_color(temp, KODE_YELLOW);
```

- `add_value(number, unit)`: number ≤9 chars, unit ≤15. The big face draws
  digits and space; a sign or point falls back to a smaller face.
- Buttons keep their label readable; colour changes fill, not label.
- Adding a widget checks limits and copies the string.
- `kode_screen_new()` invalidates old widget/canvas handles.

### Canvases

A canvas is a widget with its own pixels. `(0,0)` is its top-left. It starts
black and lives until the next `kode_screen_new()`.

```c
kode_canvas_t c = kode_screen_add_canvas(KODE_CANVAS_WIDTH_MAX,
                                         KODE_CANVAS_HEIGHT_MAX);
(void)kode_canvas_fill(c, KODE_BLACK);
(void)kode_fill_circle(c, 205, 251, 40, KODE_BLUE);
(void)kode_draw_text(c, 205, 240, "Ready", KODE_WHITE, KODE_ALIGN_CENTER);
```

- Full glass: `(410, 502)`, covers the header.
- Body canvas: width ≤346, height ≤264 with a title or ≤422 without, minus what
  widgets above take (one text = one line).
- Coordinates/sizes ≤32767.
- Draw over the old frame instead of clearing everything each frame; clearing
  then drawing can show a blank frame.
- `kode_draw_text()` waits until the text is drawn, so shapes drawn afterwards
  land on top. Supports ASCII, `·`, `°`, and `\n`.
- `kode_draw_png()` accepts non-interlaced gray, gray+alpha, RGB, palette or
  RGBA PNG, 1–16 bits, within the glass.
- v0.1.6 adds `kode_draw_pixels()` for RGB565 pixels you already hold, and
  `kode_jpeg_encode/decode()` with `CONFIG_KODE_JPEG=y`.

### Simple-screen gotchas

| Symptom | Cause |
|---|---|
| Black screen | no `kode_screen_new()` / nothing drawn, or brightness 0 |
| No touches | app neither draws nor sets brightness; the panel stays off |
| Flicker | clearing the whole canvas every frame |
| First touch missing | `kode_touch_read()` starts the controller on its first call; poll in a loop |
| Text missing | string longer than `KODE_WIDGET_TEXT_MAX-1` or not ASCII-ish |

## LVGL stack (`kscreen` + `kui`)

Needs `kodediy/kscreen` at the SDK tag; it brings `kui` and LVGL 9.6.

```cmake
idf_component_register(SRCS "app_main.c" "app_ao.c" INCLUDE_DIRS "."
                       REQUIRES kode PRIV_REQUIRES kscreen)
```

Only the owning AO's thread may call `lv_*` and `kui_*`. LVGL has no lock. A
task that wants a redraw posts an event to the AO or leaves data it reads on
the tick.

### The nine `kscreen` calls

| Call | When | What it does |
|---|---|---|
| `kscreen_ctor(&s, owner, tick_sig)` | AO constructor | binds renderer to owner and its private tick |
| `kscreen_start(&s)` | initial transition | subscribes to `DISPLAY_STATE_SIG`, `DISPLAY_REPAINT_SIG`, `DISPLAY_PARK_SIG`, `POWER_CRITICAL_SIG`, `TOUCH_EVT_SIG`, then asks AO_Display |
| `kscreen_open(&s, DisplayStateEvt*)` | on `DISPLAY_STATE_SIG` | `lv_init()`, display, flush, touch, `kui_init()`; `KODE_OK` when up |
| `kscreen_tick(&s)` | on the tick signal | one `lv_timer_handler()`, re-arms the one-shot |
| `kscreen_touch(&s, TouchEvt*)` | on `TOUCH_EVT_SIG` | feeds one touch sample |
| `kscreen_repaint(&s)` | on `DISPLAY_REPAINT_SIG` | invalidates and redraws |
| `kscreen_park(&s, seq)` | on `DISPLAY_PARK_SIG` | stops drawing for display sleep, answers `kode_sys_screen_parked(seq)` |
| `kscreen_critical(&s, PowerCriticalEvt*)` | on `POWER_CRITICAL_SIG` | shows/hides the critical-battery card |
| `kscreen_set_rotation(&s, rot)` | after open | `LV_DISPLAY_ROTATION_0/90/180/270` |

Ordering in the state machine:

```c
if (e->sig == DISPLAY_STATE_SIG) {
    if (kscreen_open(&s_screen, (DisplayStateEvt const *)e) == KODE_OK) {
        build_screens();
    }
} else if (e->sig == TICK_SIG) {
    kscreen_tick(&s_screen);
} else if (e->sig == TOUCH_EVT_SIG) {
    kscreen_touch(&s_screen, (TouchEvt const *)e);
} else if (e->sig == DISPLAY_REPAINT_SIG) {
    kscreen_repaint(&s_screen);
} else if (e->sig == POWER_CRITICAL_SIG) {
    kscreen_critical(&s_screen, (PowerCriticalEvt const *)e);
} else if (e->sig == DISPLAY_PARK_SIG) {
    kscreen_park(&s_screen, ((DisplayParkEvt const *)e)->seq);
}
```

A state that handles the tick and forgets `kscreen_tick()` stops the screen for
good: the tick is a one-shot that only `kscreen_tick()` re-arms. A child state
that needs it must return `Q_SUPER()` to the state that calls it.

### Display modes and performance

- Panel has two framebuffers → **direct mode**: LVGL draws straight into the
  back buffer; one flush event per frame; 59.4 Hz.
- One framebuffer → two partial buffers of 41,024 bytes each in PSRAM; one
  flush per band.
- Turned glass → bands are turned into a third buffer; full-screen redraws run
  ~20 fps instead of ~59.
- Draw threads: 2 × 32 KB stacks in PSRAM at priority 3.
- For compute-heavy frames add `CONFIG_COMPILER_OPTIMIZATION_PERF=y`; the
  default app build is `-Og`.

### Presenting a whole frame (games)

With `CONFIG_KODE_COMPOSE=y`:

```c
kscreen_present(&s, pic, sixteenths, border);  /* scale + flip, bypasses LVGL */
kscreen_present_end(&s);                        /* give the glass back */
```

One pass scales the picture into the back framebuffer and flips. The border
colour fills the rest. The first present takes the glass from LVGL; LVGL shows
nothing new until `kscreen_present_end()`. Refused while the battery notice is
up, the glass is asleep, or turned. A 272 × 332 frame drawn in 27.8 ms ran at
31.2 fps presented this way on a DVT board.

### Compose API

`CONFIG_KODE_COMPOSE=y`, after a successful open, from the owner's thread:

| Call | Does |
|---|---|
| `kscreen_pic_create(w,h)` | black RGB565 picture in PSRAM, 1–502 px/side |
| `kscreen_pic_delete(pic)` | free it (no object may still show it) |
| `kscreen_pic_grab(s,dst)` | copy the visible glass |
| `kscreen_pic_fill(dst,area,colour)` | fill an area |
| `kscreen_pic_scale(dst,x,y,src,from,sixteenths)` | 1–256 sixteenths; 16 = 1:1 |
| `kscreen_pic_blend(dst,x,y,fg,from,opa)` | alpha blend |
| `kscreen_pic_dim(dst,src,level)` | dim towards black |
| `kscreen_frame_create(parent,pic)` | LVGL image showing the picture; plain frames are copied by the accelerator |
| `kscreen_present(s,pic,sixteenths,border)` | show full frame |
| `kscreen_present_end(s)` | return the glass to LVGL |

### `kui` — the UI kit

`kui_init(disp)` is called by `kscreen_open()`. Include `kui.h` (it brings
LVGL first).

**Components**

```c
lv_obj_t *kui_flex_create(parent, flow, gap, grow, main_place, cross_place, track_place);
lv_obj_t *kui_pill_create(parent, title, subtitle);   /* full-width row */
lv_obj_t *kui_cat_pill_create(parent, title);         /* category tab */
lv_obj_t *kui_sheet_create(parent);                   /* full-glass card */
lv_obj_t *kui_level_create(parent, colour);           /* 0..100 slider */
lv_obj_t *kui_swatch_create(parent, colour);
lv_obj_t *kui_lamp_create(parent, diameter);
void      kui_lamp_set(lamp, colour, on);
void      kui_level_set_colour(level, colour);
```

A sheet's children (all under its `card`): `handle`, `hdr_disc` (`hdr_img`,
`hdr_text`), `hdr_title`, `hdr_sub`, `body`, `line1..line3`, `note`, `code`
(`code_l1`, `code_l2`), `actions` (`btn`, `btn_text`). Header disc at (32,56),
body at (32,188), answer button at y 395. One answer button per sheet.

**Shared styles** — `extern lv_style_t` initialised by `kui_init()`:

| Group | Names |
|---|---|
| Page | `kui_style_screen`, `_scrollbar`, `_scrollbar_hidden` |
| Pill | `kui_style_pill`, `_pill_pressed`, `_pill_off`, `_pill_name`, `_pill_sub`, `_slot`, `_slot_text`, `_fill` |
| Cursor | `kui_style_ring`, `_ring_dark` |
| Sheet | `kui_style_sheet_card`, `_handle`, `_handle_on_bg`, `_hdr_disc`, `_hdr_text`, `_hdr_title`, `_hdr_sub`, `_hdr_title_on_bg`, `_sheet_line`, `_sheet_line_c`, `_sheet_note`, `_sheet_code` |
| Action | `kui_style_action`, `_action_text`, `_action_pressed`, `_action_ring` |

The focus ring is 4 px wide, 4 px outside the object, in Bold Yellow
(`KUI_COLOR_FOCUS`). Leave 8 px around a ringed object.

**Tokens** (`kui_tokens.h`, `KUI_*`)

| Role | Value |
|---|---|
| `KUI_COLOR_BG` | page black `0x000000` |
| `KUI_COLOR_TEXT_ON_BG` | Light Grey `0xDED7CD` |
| `KUI_COLOR_TEXT_MUTED` | Medium Grey `0xC2BAB3` |
| `KUI_COLOR_SURFACE` | Row Dark `0x212121` |
| `KUI_COLOR_SHEET` | page black |
| `KUI_COLOR_ACCENT` | Kody Blue `0x028AC2` |
| `KUI_COLOR_LEVEL`, `_ACTION`, `_FOCUS`, `_WARN` | Bold Yellow `0xFFAC00` |
| `KUI_COLOR_OK` | `0x31C45A` |
| `KUI_COLOR_CHARGE` | `0x67EA94` |
| `KUI_COLOR_DANGER` | `0xC9303D` |
| `KUI_COLOR_OFF` | `0x2A2A2A` |
| `KUI_COLOR_REST` | `0x5C5A56` |
| `KUI_COLOR_ON_ACCENT` | Soft Black `0x191919` |

Sizes: side 32, top 40, bottom 40; pill 346 × 80; icon slot 56; category tab
44; header disc 112; action 160 × 60; ring 4 + 4 gap; level height 12; swatch
48; glass radius 114.

**Faces** (Outfit for words, DM Sans Bold for numbers): `kui_font_caption` 22,
`body` 28, `button` 26, `name` 28, `title` 34, `heading` 34, `display_40`,
`title_60`, `code` 64, `clock` 104, `code_80`, `hero_160`, plus digit-only
faces `digits_22/26/28/34/40/60`. **Use a face that holds your characters**:
clock/code/hero faces are digits-only and draw blanks for letters.

**Images**: 13 glyphs 40×40 ARGB8888 (`kui_glyph_wifi`, `_ble`, `_battery`,
`_power`, `_check`, `_x`, `_info`, `_lock`, `_usb`, `_bolt`, `_sd`, `_radio`,
`_sun`), 48 line glyphs `kui_glyph_<name>_<size>` in A8 recoloured with
`lv_obj_set_style_image_recolor()`, and `kui_wordmark`.

**Glass helpers**:

```c
kui_glass_t kui_glass_kode_dot(void);            /* 410x502, r=114 */
int  kui_glass_inset(glass, depth);              /* x where the glass starts */
bool kui_glass_rect_inside(glass, x1,y1,x2,y2);
int  kui_panel_check(glass, root, cb, user);     /* objects under a corner */
void kui_panel_draw_bezel(glass, layer, colour, edge_line);
```

**Touch maths** (no LVGL): `kui_gesture_*` (tap vs claimed drag vs rejection),
`kui_spring_*`, `kui_drag_*` (page follows finger, lands on a spring),
`kui_multitap_*` (phone keypad, draws secrets as dots).

**Kody**: `kui_kody_create/play/then/react/freeze/pause/resume/stop`. Needs
`CONFIG_LV_USE_THORVG=y`, `CONFIG_LV_USE_THORVG_INTERNAL=y`,
`CONFIG_LV_USE_LOTTIE=y`, or linking fails. One player per canvas size. Kody's
pack lives in `/kode/kode.json` on the SD card or internal FAT.

### LVGL gotchas

| Symptom | Cause |
|---|---|
| Screen freezes after a frame | a state handles the tick without calling `kscreen_tick()` |
| Sheared/striped screen | calling `lv_display_set_rotation()` instead of `kscreen_set_rotation()` |
| Crash/assert at start | a second AO started at `KODE_PRIO_USER_GUI` (one kscreen per image) |
| Text draws blanks | digits-only face used for words |
| Widgets invisible after present | create them after `kscreen_present_end()` |
| Link error `kui_kody_create` | Lottie options missing |
| Everything in the corners hidden | object under the 114 px corner; use `kui_glass_inset()` |

## UI rules to follow

- Build with **kui** components, styles and tokens; do not invent a second
  visual language.
- Nothing inside the R114 corners. Full-width rows between y 53 and y 448, 18 px
  side margins, no edge hairline.
- **Only a tap acts**: a press that travels more than ~10 px must not trigger.
- A destructive action asks, then confirms. Before something greys out or
  fails, say why.
- Holding BOT must always return to KodeOS; do not give the 3 s hold another
  meaning.
- One accent: Bold Yellow is the cursor/action colour, Kody Blue is for
  connections and selected things. Do not use both for the same role.

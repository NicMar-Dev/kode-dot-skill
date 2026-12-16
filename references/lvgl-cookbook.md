# LVGL and kui cookbook

Source: [sdk/kscreen](https://docs.kode.diy/sdk/kscreen), [sdk/kui](https://docs.kode.diy/sdk/kui), [device/display](https://docs.kode.diy/device/display), kui and kscreen v0.1.6,
LVGL 9.6.

This is the "how to build a screen" companion to `references/ui-and-display.md`
(the API). It assumes C and the AO model. For Kody/Lottie animation players and
Kody packs (`kui_pack`), read `references/kody-and-assets.md`.

## 1. Choose the stack first

| Need | Use | Why |
|---|---|---|
| A value, a few buttons, a text line | `kode_screen` | 32 widgets, no LVGL in your code |
| A full-glass drawing or game | `kode_screen` + canvas | direct draw calls, simple loop |
| A list, sheet, settings, keyboard, animation | `kscreen` + LVGL + `kui` | real widgets, scroll, focus, themes |
| A game that draws whole frames | `kscreen_present()` | bypasses LVGL for one scaled flip |

Do not mix the two stacks in one app. `kode_screen` is blocking and runs in a
task; `kscreen` runs in one AO at `KODE_PRIO_USER_GUI`.

## 2. `kode_screen` recipes

### Widgets

```c
(void)kode_screen_new("Settings");
kode_widget_t value = kode_screen_add_value("21.5", "C");
kode_widget_t button = kode_screen_add_button("Start");
(void)kode_screen_add_text("Action starts. Back leaves.");
(void)kode_widget_set_text(value, "%.1f", temperature);
(void)kode_widget_set_color(value, KODE_YELLOW);
```

- Widgets stack top-to-bottom, centred; no coordinates.
- Up to 32 widgets; 4 canvases; 4 images.
- `add_value` number ≤9 chars, unit ≤15.
- Adding a widget checks limits and copies the string.
- A button's label cannot be changed; only text/value widgets.
- `kode_widget_was_pressed()` reports a tap since the last ask.

### Canvas

```c
kode_canvas_t c = kode_screen_add_canvas(KODE_CANVAS_WIDTH_MAX,
                                         KODE_CANVAS_HEIGHT_MAX);
(void)kode_canvas_fill(c, KODE_BLACK);
(void)kode_fill_circle(c, 205, 251, 40, KODE_BLUE);
(void)kode_draw_text(c, 205, 450, "tap to move", KODE_GREY, KODE_ALIGN_CENTER);
```

- Full glass 410 x 502, or body 346 x 264 (with title) / 346 x 422 (bare).
- A full-glass canvas covers the header.
- Draw over the old frame; clearing the whole canvas each frame flickers.
- `kode_draw_text()` returns after drawing, so later shapes land on top.
- Text supports ASCII, `·`, `°` and `\n`.
- `kode_draw_png()` decodes in the caller's task and waits.
- v0.1.6: `kode_draw_pixels()` copies RGB565 pixels you hold; `kode_jpeg_*`
  encodes/decodes with `CONFIG_KODE_JPEG=y`.

### Touch loop

```c
int16_t x, y;
if (kode_touch_read(&x, &y)) {
    /* a finger is down at x, y */
}
kode_delay(30);
```

The first call starts the touch controller. Poll in a loop; a drag leaves a
trail if you connect the points.

## 3. `kscreen` lifecycle

```c
QActive_ctor(&s_ao.super, Q_STATE_CAST(&App_initial));
kscreen_ctor(&s_ao.screen, &s_ao.super, APP_TICK_SIG);
QActive_setAttr(&s_ao.super, TASK_NAME_ATTR, "app_ao");
QACTIVE_START(&s_ao.super, KODE_PRIO_USER_GUI, s_queue, Q_DIM(s_queue),
              s_stack, sizeof(s_stack), (void *)0);
```

- `APP_TICK_SIG` must be `>= MAX_SIG`.
- `kscreen_start()` subscribes to the display, touch and power signals, then
  asks AO_Display for the panel.
- Build the UI **only** in the `DISPLAY_STATE_SIG` handler when
  `kscreen_open()` returns `KODE_OK`.
- Route `APP_TICK_SIG` to `kscreen_tick()`; a state that forgets it stops the
  screen for good.
- Route `TOUCH_EVT_SIG` to `kscreen_touch()`.
- Route `DISPLAY_REPAINT_SIG` to `kscreen_repaint()`.
- Route `DISPLAY_PARK_SIG` to `kscreen_park(&s, ((DisplayParkEvt *)e)->seq)`.
- Route `POWER_CRITICAL_SIG` to `kscreen_critical()`.
- One `kscreen` per image: `KODE_PRIO_USER_GUI` holds one AO.

## 4. Layout and the glass

The glass is 410 x 502 with **114 px corners**. Keep content inside:

- side margin `KUI_SCREEN_SIDE` = 32 px;
- first row at `KUI_SCREEN_TOP` = 40 px;
- last row ends at `KUI_SCREEN_BOTTOM` = 40 px;
- full-width rows between y 53 and y 448, 18 px sides.

Check a screen with:

```c
kui_panel_check(kui_glass_kode_dot(), root, on_corner, user);
```

A surface that bleeds off an edge is allowed only if its name starts `bleed_`;
the words on it still may not.

### Flex

```c
lv_obj_t *page = kui_flex_create(screen, LV_FLEX_FLOW_COLUMN, KUI_SPACE_LG, 1U,
                                 LV_FLEX_ALIGN_START, LV_FLEX_ALIGN_CENTER,
                                 LV_FLEX_ALIGN_CENTER);
lv_obj_set_size(page, LV_PCT(100), LV_PCT(100));
lv_obj_set_style_pad_all(page, KUI_SCREEN_SIDE, 0);
lv_obj_set_style_pad_top(page, KUI_SCREEN_TOP, 0);
lv_obj_set_style_pad_bottom(page, KUI_SCREEN_BOTTOM, 0);
```

- `LV_PCT(100)` for full width/height; `LV_SIZE_CONTENT` for content size.
- A flex row with `LV_FLEX_ALIGN_SPACE_BETWEEN` separates a label and a value.
- Leave 8 px around a focus-ringed object.

## 5. `kui` components

| Call | Use |
|---|---|
| `kui_flex_create()` | every layout container |
| `kui_pill_create(parent, title, sub)` | a full-width row, 346 x 80 |
| `kui_cat_pill_create()` | a category tab |
| `kui_sheet_create(parent)` | a full-glass card with header, body and answer |
| `kui_level_create(parent, colour)` | a 0–100 slider |
| `kui_swatch_create(parent, colour)` | a round colour to tap |
| `kui_lamp_create(parent, diameter)` | a disc with a glow |

### The sheet's children

`kui_sheet_create()` builds `root -> card` and these children of `card`:

```text
handle
hdr_disc -> hdr_img, hdr_text
hdr_title, hdr_sub
body
line1, line2, line3
note
code, code_l1, code_l2
actions -> btn -> btn_text
```

- The header is visible; the rest starts hidden.
- `body` is a flex container, not a label. Add your own label or widgets.
- `actions` holds the answer button; show it to offer one action.
- Look children up by path (requires `LV_USE_OBJ_NAME`, which the board sets):

```c
lv_obj_t *title   = lv_obj_get_child_by_name(sheet, "card/hdr_title");
lv_obj_t *body    = lv_obj_get_child_by_name(sheet, "card/body");
lv_obj_t *actions = lv_obj_get_child_by_name(sheet, "card/actions");
lv_obj_t *btn     = lv_obj_get_child_by_name(sheet, "card/actions/btn");
lv_obj_t *btn_txt = lv_obj_get_child_by_name(sheet, "card/actions/btn/btn_text");
```

- Hide the whole sheet with `lv_obj_set_hidden(sheet, true)`; show it with
  `false` and `lv_obj_move_to_index(sheet, -1)` on open.
- A sheet carries one answer button. Use `kui_style_action` for the fill;
  for a destructive action set `KUI_COLOR_DANGER` and ask first.

### Focus and states

- `kui_style_ring` is the cursor: 4 px outline, 4 px outside, Bold Yellow.
- `LV_STATE_CHECKED` rings a pill or swatch.
- `LV_STATE_USER_1` wears `kui_style_pill_off`.
- Pressed states come from the kit; do not hand-roll them.

## 6. Events

```c
static void on_pill(lv_event_t *e)
{
    if (LV_EVENT_CLICKED != lv_event_get_code(e)) { return; }
    uintptr_t index = (uintptr_t)lv_event_get_user_data(e);
    lv_obj_t *pill = (lv_obj_t *)lv_event_get_target(e);
    /* ... */
}

lv_obj_add_event_cb(pill, on_pill, LV_EVENT_CLICKED, (void *)(uintptr_t)i);
```

- `LV_EVENT_CLICKED` for taps; `LV_EVENT_VALUE_CHANGED` for sliders,
  switches and dropdowns; `LV_EVENT_READY` / `LV_EVENT_CANCEL` for keyboards.
- Only a tap acts: a press that travels more than **10 px** must not trigger.
  `kui_gesture` uses a 12 px claim and a 16 px tap radius.
- Do not delete an object inside its own event; use `lv_obj_delete_async()`.
- LVGL runs on the AO thread. A task sends an event to the AO; it never calls
  `lv_*` directly.

## 7. Fonts

- Words: `kui_font_caption`, `body`, `button`, `name`, `title`, `heading`,
  `display_40`, `title_60`.
- Numbers: `kui_font_digits_22/26/28/34/40/60`, `clock` 104, `code` 64,
  `code_80`, `hero_160`.
- **Digits-only faces draw blanks for letters.** `clock`, `code`, `code_80`,
  `hero_160` and `digits_*` are for digits and punctuation only.
- Outfit faces fall back to DM Sans for digits, so a mixed string is fine.
- To add Montserrat, set `CONFIG_LV_FONT_MONTSERRAT_<size>=y` and rebuild.
- Compressed fonts: the board sets two draw units; an app with compressed
  fonts sets `CONFIG_LV_DRAW_SW_DRAW_UNIT_CNT=1` (a board exception) or the
  large letters come out broken.
- Text length: use `LV_LABEL_LONG_MODE_WRAP` or `DOTS`; a long label without
  a long mode overflows.

## 8. Images

- PNGs load with `kode_draw_png()` (simple screen) or `lv_image_set_src()`
  with an `lv_image_dsc_t`.
- The kit's 13 glyphs are 40 x 40 ARGB8888; the 48 line glyphs are A8 and are
  recoloured:

```c
lv_obj_t *icon = lv_image_create(parent);
lv_image_set_src(icon, &kui_glyph_wifi_40);
lv_obj_set_style_image_recolor(icon, KUI_COLOR_TEXT_ON_BG, 0);
lv_obj_set_style_image_recolor_opa(icon, LV_OPA_COVER, 0);
```

- A picture shown by `kscreen_frame_create()` must stay alive while the object
  exists; delete the object before the picture.
- The LVGL image cache lives in PSRAM; large PNGs cost both flash and PSRAM.

## 9. Animations

- `lv_anim_t` for a property animation; `lv_anim_start()`.
- `lv_timer_create()` for periodic work; keep the callback short.
- Kody/Lottie: `kui_kody_create/play/then/react`; requires
  `CONFIG_LV_USE_THORVG`, `_THORVG_INTERNAL` and `_LOTTIE`.
- One player per canvas size; a player refuses an animation for another size.
- No allocation per frame. Build the screen once; update labels and values.
- A one-shot animation hold its last frame; `kui_kody_is_still()` tells you.

## 10. Performance

| Thing | Value |
|---|---|
| Panel refresh | 16.8 ms, 59.4 Hz |
| Direct mode | LVGL draws into the back framebuffer, one flush per frame |
| Partial mode | two 41 KB buffers in PSRAM, one flush per band |
| Turned glass | ~20 fps for a full redraw, faster for smaller changes |
| Draw threads | 2, 32 KB stacks in PSRAM, priority 3 |
| Render tick | at most every `KODE_GUI_TICK_MS` (10 ms) |

- Build compute-heavy apps with `CONFIG_COMPILER_OPTIMIZATION_PERF=y`.
- Avoid `lv_obj_invalidate()` on the whole screen; invalidate the label or
  area that changed.
- A full-screen redraw is expensive; a turned screen is more expensive.
- For a game, draw into a `kscreen_pic_t` and present it with
  `kscreen_present()`; end the present before building a menu.
- Keep the AO step short: no file, network or audio calls in an LVGL event.

## 11. Memory

- LVGL's heap is PSRAM (`kui_mem.c`); it never falls back to internal RAM.
- Delete screens you no longer need with `lv_obj_delete()` (or
  `lv_obj_delete_async()` from an event); `lv_obj_clean()` keeps the object.
- Delete a screen's objects before its images/pictures.
- A widget tree that does not fit returns `NULL`; check it.
- The `ram_budget.txt` line for LVGL is `lv_global lv_init.c 17408`.
- `kscreen` framebuffers and partial buffers are PSRAM; internal RAM is for
  stacks and DMA.

## 12. Common bugs

| Symptom | Cause | Fix |
|---|---|---|
| Screen freezes after one frame | tick handler does not call `kscreen_tick()` | call it, or `Q_SUPER()` to the state that does |
| Nothing appears | built before `kscreen_open()` succeeded | build in the `DISPLAY_STATE_SIG` handler |
| Text blanks | digits-only face used for words | use an Outfit face |
| Sheet is invisible | root left hidden, or `actions` not shown | `lv_obj_set_hidden(root, false)` and `lv_obj_set_hidden(actions, false)` |
| Sheet body empty | `body` is a container, not a label | add a label inside `body` |
| Tap does nothing | object not clickable or covered by a transparent layer | check `LV_OBJ_FLAG_CLICKABLE`, foreground order |
| Crash deleting a screen | deleted inside its own event | `lv_obj_delete_async()` |
| Sheared screen | `lv_display_set_rotation()` used | `kscreen_set_rotation()` |
| Full-screen animation stutters | full invalidate + -Og | invalidate areas, `CONFIG_COMPILER_OPTIMIZATION_PERF=y` |
| Corners clipped | content in the 114 px corner | `kui_glass_inset()` / safe margins |
| Two renderers assert | a second AO at `KODE_PRIO_USER_GUI` | one `kscreen` per image |

## 13. Recipes

### Settings list + sheet

Copy `assets/app_lvgl_ui/`. It has:

- a heading, three pills and a level;
- a hidden `kui_sheet_create()` on the top layer;
- child lookups by path;
- a Close button;
- the critical-battery route.

### Confirm before a destructive action

1. Open a sheet with the question in `hdr_title` / `body`.
2. Set the answer button's text to "Delete".
3. Paint the button `KUI_COLOR_DANGER` and its text `KUI_COLOR_ON_ACCENT`.
4. Only on `LV_EVENT_CLICKED` of that button do the action.
5. Provide a second way out (a "Cancel" pill or Back) that changes nothing.

### Phone keypad

`kui_multitap_*` holds the text rules, not the drawing:

- `kui_multitap_init(&m, KUI_MULTITAP_SSID_MAX)`;
- `kui_multitap_press(&m, key, now_ms)`;
- `kui_multitap_tick(&m, now_ms)`;
- `kui_multitap_text()`, `_len()`, `_pending()`;
- show the pending character plain and the rest as dots;
- `kui_multitap_clear()` zeroes the buffer.

### Game loop

```c
kscreen_pic_t *pic = kscreen_pic_create(272, 332);
/* draw the frame into pic with kscreen_pic_fill/scale/blend or your own code */
kscreen_present(&s, pic, 24, KODE_BLACK);   /* 1.5x, centred */
/* ... next frame ... */
kscreen_present_end(&s);                    /* before a menu or a sheet */
```

- `kscreen_present` takes the glass from LVGL; LVGL shows nothing new until
  `kscreen_present_end()`.
- `sixteenths` is 16 = 1:1; 24 = 1.5x.
- Touch still arrives at the AO; use it for game input.

## 14. UI rules

1. Build with kui; do not invent a second look.
2. Nothing in the R114 corners; rows within y 53–448 and 18 px sides.
3. Only a tap acts; >10 px is a drag.
4. Destructive actions ask, then confirm.
5. Holding BOT always returns to KodeOS.
6. One accent: yellow for action/focus, Kody Blue for connections/selected.
7. Leave 8 px around a ringed object.
8. Text uses a face that holds its characters.

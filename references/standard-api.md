# The standard API (`kode.h`)

Source: <https://docs.kode.diy/sdk/kode>, [device/*](official.md), and `kode.h` v0.1.6.

`kode.h` is for **tasks**: `app_main()` or a task you create. Every call blocks
until the owner answers. A call from an Active Object or an ISR is refused, and
`kode_error()` says to use `kode_sys_*` instead.

A failed call returns `false`, `NULL`, `NAN`, `0` or an empty struct, depending
on its type. `kode_error()` returns a short English reason, valid until the
task's next `kode.h` call, and `""` when nothing failed.

## What changed in v0.1.6 (3 Dec 2026)

These are the differences from v0.1.5 that break code or change a limit:

- **J3 pins are IO8–IO21**, not 1–14: `kode_pin_*`, `kode_i2c_/spi_/uart_begin`
  and `kode_sys_exp_*` take the IO number printed on the case. The pin events
  are `pin_8_changed` … `pin_21_changed`.
- **HTTP headers**: `kode_http_get(url, headers)`, `kode_http_post(url, body,
  headers)`, `kode_http_get_range(..., headers)`. Pass `NULL` for none.
- **NFC limits** rise to 255 B of text/link, 256 field, 491 B of message; new
  `kode_nfc_read_message/record/add_message_profile`.
- **Audio** records up to 2 h (`KODE_AUDIO_RECORD_MAX_MS`) and has a microphone
  stream (`kode_audio_mic_open/read/close`).
- **Files**: listing names are 96 B with `name_cut`; a whole-file write path is
  87 B with the NUL (`KODE_FILE_WRITE_PATH_MAX`).
- **New**: `kode_draw_pixels`, `kode_jpeg_encode/decode` (`CONFIG_KODE_JPEG`),
  `kode_led_set_max_current`, `pin_power_5v_cut`, and name constants
  (`KODE_BUTTON_*`, `KODE_EVENT_*`, `KODE_IMU_*`, `KODE_MAG_*`,
  `KODE_HAPTIC_*`, `KODE_IR_*`, `KODE_NFC_*`).
- `KODE_MAG_CALIBRATE_MS` is 60 s.

## Status codes

`kode_status_t` (`kode_defs.h`):

| Value | Meaning |
|---|---|
| `KODE_OK` | Worked |
| `KODE_ERROR` | Failed, no more specific code |
| `KODE_TIMEOUT` | Far end did not answer in time |
| `KODE_DENIED` | Refused: bad argument, wrong state, busy, or owner not built |
| `KODE_NO_RESOURCES` | No memory, slot or handle |
| `KODE_IO_ERROR` | Device refused the operation |
| `KODE_EXISTS` | Name already taken / already open |
| `KODE_NOT_DIR` | A path component is not a folder |
| `KODE_IS_DIR` | Path is a folder, call wanted a file |

`KODE_DENIED` on an NVS/setting read is normal: nothing was stored. It also
means "try again later" for busy owners.

## System, time, identity

```c
void        kode_delay(uint32_t ms);              /* under 1 tick only yields */
uint32_t    kode_uptime_ms(void);                 /* wraps ~49 days */
int64_t     kode_time_unix(void);                 /* seconds UTC; -1 if unset */
bool        kode_time_local(kode_time_t *out);    /* board's zone */
const char *kode_device_id(void);                 /* serial, never NULL */
void        kode_exit(void);                      /* back to KodeOS; no return */
void        kode_print(const char *fmt, ...);     /* one line, ≤199 bytes */
uint32_t    kode_random(uint32_t min, uint32_t max); /* both ends included */
```

```c
typedef struct {
    uint16_t year;    /* 2026 */
    uint8_t  month;   /* 1-12 */
    uint8_t  day;     /* 1-31 */
    uint8_t  hour;    /* 0-23 */
    uint8_t  minute;  /* 0-59 */
    uint8_t  second;  /* 0-59, 60 leap */
    uint8_t  weekday; /* 0=Sunday */
} kode_time_t;
```

## Buttons

Names: `"up"`, `"down"`, `"left"`, `"right"`, `"top"` (Action), `"bottom"`
(Back), any case. Any other name fails and `kode_error()` names it.

```c
bool          kode_button_is_pressed(const char *name);
bool          kode_button_was_pressed(const char *name);
uint32_t      kode_button_get_presses(const char *name);
kode_buttons_t kode_button_read_all(void);
```

```c
typedef struct { bool up, down, left, right, top, bottom; } kode_buttons_t;
```

`was_pressed()` and `get_presses()` share one count per button with every
task: asking consumes the news. Read from one task, or use `is_pressed()`.

Presses are debounced at 30 ms. A round button held 600 ms produces
`button_top_held` / `button_bottom_held`. **Back held 3 s always returns to
KodeOS**; Back + Left 2 s is the hardware reset.

## Events

```c
typedef struct {
    const char *name;   /* "button_top_pressed" */
    const char *source; /* who sent it; "" if none */
    int32_t     value;  /* numeric payload; 0 if none */
    const char *text;   /* text payload; "" if none */
    int16_t     x, y;   /* touch only */
} kode_event_t;

typedef void (*kode_listener_t)(const kode_event_t *e);

bool kode_event_add_listener(const char *event, kode_listener_t fn);
bool kode_event_remove_listener(const char *event, kode_listener_t fn);
bool kode_event_wait(const char *event, uint32_t ms, kode_event_t *out);
```

Listeners run one at a time in the standard layer's own AO task, in event
order. Up to 32 listeners; queue depth 16; a listener may call anything except
`kode_event_wait()`. Strings are valid until the listener returns.

Names (`<name>` in any case):

| Event | Source / value / text |
|---|---|
| `button_<name>_pressed`, `_released` | — |
| `button_top_held`, `button_bottom_held` | after 600 ms |
| `touch_pressed`, `touch_moved`, `touch_released` | x, y in glass pixels |
| `battery_low` | percent when below 15 %, re-arms 5 % higher |
| `wifi_connected`, `wifi_lost` | — |
| `mqtt_message` | source topic, text payload, value length |
| `ir_received` | source `"NEC"`, value command, text address |
| `nfc_tag` | text UID |
| `pin_<n>_changed`, n=8..21 | new level, read 30 ms after the edge |
| `pin_power_5v_cut` | source `"cell"`, `"fault"` or `"off"`; value cell mV |
| `ble_connected`, `ble_disconnected` | — |
| `ble_written` | source characteristic name, text bytes |
| `ble_taken` | source characteristic, value remaining queued |
| `ble_pair_code` | value code, text zero-padded 6 digits |
| `ble_pair_done` | value 1 bonded, 0 not |

Some events (IR, Wi-Fi, touch, BLE) have no other call that links their owner.
Use the constants so the owner is linked: `KODE_EVENT_IR_RECEIVED`,
`KODE_EVENT_WIFI_CONNECTED`, `KODE_EVENT_WIFI_LOST`,
`KODE_EVENT_TOUCH_PRESSED/MOVED/RELEASED`, `KODE_EVENT_BLE_*`.

v0.1.6 adds named constants for every event and every text name: `KODE_BUTTON_*`,
`KODE_EVENT_BUTTON_*`, `KODE_EVENT_PIN_*`, `KODE_IMU_*`, `KODE_MAG_*`,
`KODE_HAPTIC_*`, `KODE_IR_*`, `KODE_NFC_*`. Prefer them over string literals.
The pin events are `pin_8_changed` … `pin_21_changed`; v0.1.5 used 1–14.

The first event call starts the standard layer's AO at priority 3
(`KODE_PRIO_USER_GUI`); an app's own AO cannot then take that level. So:
either use events, or use `kscreen` at that level, not both.

## Colours and LED

```c
typedef uint32_t kode_color_t;               /* 0xRRGGBB */
kode_color_t kode_rgb(uint8_t r, uint8_t g, uint8_t b);

bool kode_led_set_color(kode_color_t c);
bool kode_led_set_rgb(uint8_t r, uint8_t g, uint8_t b);
bool kode_led_off(void);
bool kode_led_toggle(void);

/* v0.1.6: current of a colour at level 255; 5 mA default, 24 mA max. */
bool kode_led_set_max_current(uint32_t ma);   /* KODE_LED_CURRENT_*_MA */
```

Palette in `kode_colors.h` (through `kode.h`):

| Macro | Value | Use |
|---|---|---|
| `KODE_BLACK` | `0x000000` | AMOLED page |
| `KODE_SOFT_BLACK` | `0x191919` | dark ink/surface |
| `KODE_LIGHT_GREY` | `0xDED7CD` | primary text |
| `KODE_GREY` | `0xC2BAB3` | secondary text, borders |
| `KODE_YELLOW` | `0xFFAC00` | accent / warning |
| `KODE_BLUE` | `0x028AC2` | Kody Blue, connections |
| `KODE_DARK_GREY` | `0x212121` | row surface |
| `KODE_CHARCOAL` | `0x2A2A2A` | control at rest |
| `KODE_WARM_GREY` | `0x5C5A56` | track / disabled |
| `KODE_GREEN` | `0x31C45A` | OK |
| `KODE_LIGHT_GREEN` | `0x67EA94` | charging / paired |
| `KODE_DEEP_RED` | `0xC9303D` | destructive |
| `KODE_WHITE` | `0xFFFFFF` | white |
| `KODE_RED`, `KODE_MAGENTA`, `KODE_CYAN`, `KODE_PURE_GREEN`, `KODE_PURE_BLUE`, `KODE_PURE_YELLOW` | pure LED colours |

The LED is 5 mA per channel by default and looks dim in daylight; v0.1.6's
`kode_led_set_max_current()` takes it to 24 mA (white then draws 72 mA). To match a
screen colour, gamma-correct: `255 * powf(level / 255.0f, 2.2f)`.

## Display and touch (simple screen)

> **v0.1.6 only:** upstream `develop` (16 Dec, PRs #396–#398) has unreleased
> `kode_screen` additions (several screens, widget placement, new widgets,
> `kode_screen_wait_frame()`, the `kstage` node stage). They are not in
> v0.1.6 or the docs site; see `references/versions.md`.

```c
bool kode_display_set_brightness(uint8_t pct);  /* 0, or 5..100; not stored */
bool kode_display_sleep(bool sleep);            /* waits up to 2 s */
bool kode_touch_read(int16_t *x, int16_t *y);   /* true while a finger is down */
```

Screen calls need the `kode_screen` component in `idf_component.yml` **and**
`CMakeLists.txt`.

```c
bool          kode_screen_new(const char *title);       /* NULL/"" = no header */
kode_widget_t kode_screen_add_text(const char *text);
kode_widget_t kode_screen_add_value(const char *number, const char *unit);
kode_widget_t kode_screen_add_button(const char *label);
kode_widget_t kode_screen_add_image(const char *path);
bool          kode_widget_set_text(kode_widget_t w, const char *fmt, ...);
bool          kode_widget_set_color(kode_widget_t w, kode_color_t c);
bool          kode_widget_was_pressed(kode_widget_t w);
```

Widgets are stacked top-to-bottom, centred. Up to 32 widgets, 4 canvases,
4 images per screen.

```c
#define KODE_WIDGETS_MAX       32U
#define KODE_WIDGET_TEXT_MAX   128U
#define KODE_VALUE_NUMBER_MAX  10U
#define KODE_VALUE_UNIT_MAX    16U
#define KODE_BUTTON_LABEL_MAX  32U

kode_canvas_t kode_screen_add_canvas(uint32_t width, uint32_t height);
bool kode_canvas_fill(kode_canvas_t c, kode_color_t color);
bool kode_draw_pixel (kode_canvas_t c, int32_t x, int32_t y, kode_color_t color);
bool kode_draw_line  (kode_canvas_t c, int32_t x0, int32_t y0, int32_t x1, int32_t y1, kode_color_t color);
bool kode_draw_rect  (kode_canvas_t c, int32_t x, int32_t y, int32_t w, int32_t h, kode_color_t color);
bool kode_fill_rect  (kode_canvas_t c, int32_t x, int32_t y, int32_t w, int32_t h, kode_color_t color);
bool kode_draw_circle(kode_canvas_t c, int32_t x, int32_t y, int32_t r, kode_color_t color);
bool kode_fill_circle(kode_canvas_t c, int32_t x, int32_t y, int32_t r, kode_color_t color);
bool kode_draw_text(kode_canvas_t c, int32_t x, int32_t y, const char *text,
                    kode_color_t color, kode_align_t align);
bool kode_draw_png (kode_canvas_t c, int32_t x, int32_t y, const char *path);
/* v0.1.6: copy RGB565 pixels the app already holds; no transparency. */
bool kode_draw_pixels(kode_canvas_t c, int32_t x, int32_t y, int32_t w, int32_t h,
                      const uint16_t *rgb565, size_t stride_px);
```

```c
typedef enum { KODE_ALIGN_LEFT, KODE_ALIGN_CENTER, KODE_ALIGN_RIGHT } kode_align_t;
```

Canvas sizes:

| Constant | Value | Meaning |
|---|---|---|
| `KODE_CANVAS_WIDTH_MAX` | 410 | glass width |
| `KODE_CANVAS_HEIGHT_MAX` | 502 | glass height |
| `KODE_CANVAS_BODY_W` | 346 | width among widgets |
| `KODE_CANVAS_BODY_H_TITLE` | 264 | body height with a header |
| `KODE_CANVAS_BODY_H_BARE` | 422 | body height without a header |
| `KODE_CANVAS_MAX` | 4 | canvases per screen |

A full-glass canvas is `(410, 502)` and covers the header too. A body canvas
must fit among the widgets already added (a text counts one line).

## JPEG (v0.1.6)

Built with `CONFIG_KODE_JPEG=y`; the chip's codec compresses a glass-sized
picture in ~3 ms and decompresses it in ~15 ms. Both calls block.

```c
size_t kode_jpeg_encode(const uint16_t *rgb565, uint32_t w, uint32_t h,
                        uint32_t quality, uint8_t *jpeg, size_t cap);
bool   kode_jpeg_decode(const uint8_t *jpeg, size_t len, uint16_t *rgb565,
                        size_t cap, uint32_t *w, uint32_t *h);
```

- Pixels are RGB565, row after row, as `kode_draw_pixels()` takes them.
- Encode: quality 1–100, `KODE_JPEG_BYTES_MIN` (1280) room, size ≤16383 a side.
- Decode: baseline JPEG, gray or 4:4:4/4:2:2/4:2:0; not progressive; a picture
  under 32×32 may be refused. `rgb565 = NULL` with `cap = 0` asks the size.

## Files

```c
const char    *kode_file_read(const char *path);           /* text, ≤4 MiB */
const uint8_t *kode_file_read_bytes(const char *path, uint32_t *len);
bool kode_file_read_at(const char *path, uint32_t offset, void *buf, uint32_t cap, uint32_t *got);
bool kode_file_write(const char *path, const char *text);
bool kode_file_append(const char *path, const char *text);
bool kode_file_write_bytes(const char *path, const void *data, uint32_t len);
bool kode_file_append_bytes(const char *path, const void *data, uint32_t len);
kode_file_status_t kode_file_status(const char *path);
bool kode_file_exists(const char *path);
bool kode_file_space(const char *volume, uint64_t *total, uint64_t *free);
const kode_file_list_t *kode_file_list(const char *folder);
const kode_file_list_t *kode_file_list_from(const char *folder, uint32_t skip);
bool kode_file_create_folder(const char *path);
bool kode_file_delete(const char *path);
bool kode_file_rename(const char *path, const char *new_name);
bool kode_file_move(const char *from, const char *to);
```

Paths: `"sd"` or `"flash"`, then nothing or `/` + rest. No leading `/`, no
`.`/`..`, ≤90 bytes (91 with the NUL). A whole-file write needs room for its
`.tmp`, so its path is at most **86 bytes** (87 with the NUL,
`KODE_FILE_WRITE_PATH_MAX`). Writing does **not** create parent folders. FAT32,
≤4 GiB per file, cards >32 GB arrive as exFAT and do not mount. A listing holds
24 entries, names up to **95 bytes** (96 with the NUL); a longer name is cut and
`name_cut` is set.

```c
typedef struct {
    char     name[96];   /* cut at a whole UTF-8 character when name_cut */
    bool     is_folder;
    uint32_t size;
    bool     name_cut;   /* the name is longer than the field holds */
} kode_file_entry_t;
typedef struct { uint32_t count; bool more; kode_file_entry_t entries[24]; } kode_file_list_t;
```

A file call waits up to 5 s for another task's file call. `sd/` calls can fail
while the radio switches on/off; retry. Insert the card before opening the app.

**v0.1.6 has only `sd/` and `flash/`.** The unreleased `develop` (15 Dec) adds
`data/` for files installed with the app and a files block in `.kfw`; a
v0.1.6 board refuses that package. Do not use `data/` with a v0.1.6 pin.

## Motion: IMU and compass

```c
typedef struct {
    float accel_x, accel_y, accel_z; /* g */
    float gyro_x, gyro_y, gyro_z;    /* degrees/s */
    float temp;                      /* °C */
} kode_imu_t;

typedef struct { float x, y, z; } kode_mag_t; /* microtesla */

kode_imu_t kode_imu_read(void);
float      kode_imu_read_axis(const char *axis);   /* "accel_x", "gyro_z", "temp" */
kode_mag_t kode_mag_read(void);
float      kode_mag_read_axis(const char *axis);
float      kode_mag_heading(void);                 /* NAN without calibration */
bool       kode_mag_is_calibrated(void);
bool       kode_mag_clear_calibration(void);
bool       kode_mag_calibrate(void);               /* needs kode_screen, replaces screen */
```

Failed reads return `NAN`. Test with `isnan()`. The IMU sleeps after 2 s
without a read; waking takes ~200 ms. Axes are the chip's: screen facing you,
x grows left, y down, z out of the screen. Standing on its bottom edge,
`accel_y ≈ -1 g`. `kode_mag_heading()` returns degrees clockwise from north.
`kode_mag_calibrate()` gives the user **60 s** in v0.1.6 (30 s in v0.1.5).

## Haptics

```c
bool kode_haptic_play(const char *profile);
bool kode_haptic_vibrate(bool on);
bool kode_haptic_add_profile(const char *name, const uint16_t *pattern_ms,
                             uint32_t n, uint8_t intensity);
```

Built-ins: `"click"`, `"tick"`, `"double"`, `"success"`, `"warning"`,
`"error"`. Up to 8 custom profiles, 16 segments, name ≤15 chars. Play returns
when the vibration starts. While `vibrate(true)` holds the motor, `play()`
fails until `vibrate(false)`. A stored 0–100 haptic setting scales intensity.

## Audio

Everything is 48 kHz, 16-bit, mono. Speaker and microphone share the codec
and cannot run at once.

```c
bool kode_audio_play(const char *path);                 /* WAV; waits until heard */
bool kode_audio_play_start(const char *path);
bool kode_audio_is_playing(void);
bool kode_audio_play_stop(void);
bool kode_audio_play_samples(const int16_t *samples, uint32_t count);
bool kode_audio_stream_open(uint8_t channels);          /* 1 or 2 (mean to mono) */
bool kode_audio_stream_write(const int16_t *frames, uint32_t count,
                             uint32_t ms, uint32_t *taken);
bool kode_audio_stream_close(void);
bool kode_audio_tone(uint16_t hz, uint32_t ms);         /* 400..3400 Hz */
bool kode_audio_set(const char *setting, uint32_t value); /* "volume", "mic_gain", "mute" */
uint32_t kode_audio_get(const char *setting);
bool kode_audio_record_file(const char *path, uint32_t ms);
bool kode_audio_record_samples(int16_t *buf, uint32_t cap, uint32_t ms, uint32_t *frames);
bool kode_audio_record_start(uint32_t max_ms);
kode_audio_record_status_t kode_audio_record_status(void);
bool kode_audio_record_stop(void);
bool kode_audio_record_save(const char *path);

/* v0.1.6: the microphone as a stream, no recording limit of 30 s. */
bool kode_audio_mic_open(void);
bool kode_audio_mic_read(int16_t *frames, uint32_t count, uint32_t ms, uint32_t *got);
bool kode_audio_mic_close(void);
```

Volume 0–100 (`KODE_AUDIO_VOLUME`), mic gain 0–42 dB in 6 dB steps
(`KODE_AUDIO_MIC_GAIN`), mute 0/1 (`KODE_AUDIO_MUTE`). v0.1.6 raises the
recording limit to **2 hours** (`KODE_AUDIO_RECORD_MAX_MS`); that is PSRAM,
96 KB/s, so the real limit is memory. The mic stream has no time limit; a read
that falls `KODE_AUDIO_MIC_LATE_MS` (5 s) behind ends it.
`kode_audio_tone()` snaps to one of eight detector frequencies; for exact pitch
synthesize samples and use `play_samples()`. With `CONFIG_KODEOS_RADIO=n` the
amplifier takes ~1.5 s to come on, so wait before the first sound. A WAV must
be exactly 48 kHz / 16-bit / mono.

## Wi-Fi, BLE, HTTP, MQTT

All of this needs the radio built in. Bluetooth on/off is the user's setting;
an app never switches it.

```c
bool kode_wifi_connect(const char *ssid, const char *password); /* waits ≤30 s */
bool kode_wifi_is_connected(void);
bool kode_wifi_disconnect(void);
int  kode_wifi_scan(kode_wifi_network_t *out, size_t cap);       /* count or -1 */

int  kode_ble_scan(kode_ble_device_t *out, size_t cap, uint32_t ms);
bool kode_ble_set_name(const char *name);
bool kode_ble_set_manufacturer_data(const uint8_t *data, size_t len);

const char *kode_http_get(const char *url, const kode_http_header_t *headers);
const char *kode_http_post(const char *url, const char *body,
                           const kode_http_header_t *headers);
uint16_t    kode_http_status(void);
bool kode_http_get_range(const char *url, kode_http_off_t offset,
                         void *buf, uint32_t cap, uint32_t *got,
                         kode_http_off_t *total, const kode_http_header_t *headers);

kode_net_ping_t kode_net_ping(const char *host, uint32_t count);
bool kode_net_resolve(const char *host, uint32_t *ip4);
bool kode_udp_send(const char *host, uint16_t port, const void *data, uint32_t len);

bool kode_mqtt_connect(const char *uri);
bool kode_mqtt_publish(const char *topic, const char *text);
bool kode_mqtt_subscribe(const char *topic);
bool kode_mqtt_unsubscribe(const char *topic);
bool kode_mqtt_is_connected(void);
bool kode_mqtt_disconnect(void);
```

v0.1.6 adds the app's own request headers in both layers. The list ends at a
header whose `name` is NULL; at most 8 (`KODE_HTTP_HEADERS_MAX`), 4000 bytes
together (`KODE_HTTP_HEADER_MAX`). Pass `NULL` for none:

```c
static const kode_http_header_t s_auth[] = {
    { "Authorization", "Bearer …" },
    { "X-Api-Key",     "…" },
    { NULL, NULL },
};
const char *body = kode_http_get("https://api.example.com/me", s_auth);
```

A Wi-Fi scan usually takes under 40 s (the sweep's ceiling is 90 s; the call
waits up to `KODE_WIFI_SCAN_MS`, 110 s) and ends any scan in flight. The radio
does one thing at
a time: a scan can make BLE scan / IR fail "busy". Right after boot the C5
also searches for remembered networks. Retry after a few seconds.

HTTP body ≤64 KiB. A 404 is an answer; redirects are not followed. POST body
is JSON if it starts `{`/`[`, else `text/plain`. MQTT messages arrive as the
`mqtt_message` event; with the app's own MQTT client, set
`CONFIG_KODEOS_CHANNEL=n`. Up to 16 topics (`KODE_MQTT_SUBS_LIMIT`); v0.1.6
resubscribes them after a reconnect.

### App BLE service

```c
static const kode_ble_characteristic_t s_chars[] = {
    { "temp", "6e400002-b5a3-f393-e0a9-e50e24dcca9e", KODE_BLE_READ | KODE_BLE_NOTIFY },
    { "cmd",  "6e400003-b5a3-f393-e0a9-e50e24dcca9e", KODE_BLE_WRITE },
};
KODE_BLE_SERVICE("6e400001-b5a3-f393-e0a9-e50e24dcca9e", s_chars);

bool   kode_ble_set_value(const char *chr, const void *data, size_t len);
bool   kode_ble_notify(const char *chr, const void *data, size_t len);
bool   kode_ble_queue_push(const char *chr, const void *data, size_t len);
size_t kode_ble_queue_room(const char *chr);
bool   kode_ble_queue_clear(const char *chr);
```

Up to 4 characteristics, name 1–15 bytes, 128-bit UUID text, at least one
property. Value ≤ `CONFIG_KODE_BLE_APP_VALUE_MAX` (default 244). Needs
`CONFIG_KODEOS_BLE_CONSOLE=y` (pairing/security come from the console).
New pairing is refused in an app; only HID apps can open pairing with
`kode_ble_pair_open()`.

### Bluetooth mouse/keyboard

```c
bool kode_ble_hid_select(uint8_t kinds);  /* KODE_BLE_HID_MOUSE | _KEYBOARD */
bool kode_ble_hid_ready(void);
bool kode_ble_hid_mouse(uint8_t buttons, int8_t dx, int8_t dy, int8_t wheel);
bool kode_ble_hid_click(uint8_t buttons);
bool kode_ble_hid_keys(uint8_t modifiers, const uint8_t *keys);
bool kode_ble_hid_tap(uint8_t modifiers, uint8_t key);
bool kode_ble_pair_open(void);            /* 5 minutes, code via ble_pair_code */
```

Choose kinds on the app's first call of each boot; the radio reads it once.

## Battery, power, settings

```c
uint8_t  kode_battery_level(void);          /* percent */
bool     kode_battery_is_charging(void);
uint32_t kode_battery_voltage_mv(void);
bool     kode_power_is_usb_connected(void);
bool     kode_power_off(void);              /* deep sleep; BOT wakes */
bool     kode_power_set_charging(bool on);
bool     kode_power_set_charge_current(uint16_t ma); /* 64..896 in 64 mA steps */

bool        kode_setting_set(const char *key, const char *value);
const char *kode_setting_get(const char *key);
```

Battery values are the last AO_Power reading (every 2 s). `power_off()` needs
`CONFIG_KODE_LOWPOWER=y` and does not return on battery; refused while USB is
in. Charge current is not stored.

Settings: key ≤15 bytes, value ≤191 bytes, shared pool 16 KiB across all apps.
Not a vault. Fails on a task whose stack is in PSRAM. `kode_setting_get()`
returns `""` both for "not stored" and for a stored empty string; check
`kode_error()` to tell them apart.

## J3 expansion pins and buses

In **v0.1.6** every `kode_pin_*` and `kode_i2c_/spi_/uart_begin()` takes an
**IO number from 8 to 21**, as printed on the case (`IO8` … `IO21`). This is
the P4 GPIO behind the pin. `KODE_PIN_FIRST` is 8 and `KODE_PIN_LAST` is 21.

> **v0.1.5 and the current docs use 1–14 instead.** If the app pins v0.1.5,
> `kode_pin_write(1, …)` is IO8; in v0.1.6 the same call is
> `kode_pin_write(8, …)`. Check the SDK tag before writing a pin number.

```c
bool     kode_pin_write(uint8_t io, bool level);
bool     kode_pin_read(uint8_t io);
uint32_t kode_pin_read_analog(uint8_t io);              /* IO16..IO21 */
bool     kode_pin_write_pwm(uint8_t io, uint32_t hz, uint8_t duty_pct);
bool     kode_pin_power_3v3(bool on);                   /* needs radio */
bool     kode_pin_power_5v(bool on);                    /* refused on USB */
```

PWM 1 Hz–40 kHz, 0–100 %, up to 8 outputs / 4 frequencies. Analog pins IO16–IO21
in millivolts. 3.3 V rail: up to 1 A, switched by the C5, state unknown at app
start — always ask. 5 V: from USB or cell, 0.5 A from cell, 2 A fuse; the board
may cut it and publish `pin_power_5v_cut`.

Buses take the same IO numbers; `begin` lends the pins and takes the
controller, `end` returns them. One bus of each kind for the whole app.

```c
bool   kode_i2c_begin(uint8_t sda, uint8_t scl, uint32_t hz); /* 10k..400k */
bool   kode_i2c_probe(uint8_t addr);
bool   kode_i2c_write(uint8_t addr, const uint8_t *data, size_t len);
bool   kode_i2c_read(uint8_t addr, uint8_t *data, size_t len);
bool   kode_i2c_write_read(uint8_t addr, const uint8_t *out, size_t out_len,
                           uint8_t *in, size_t in_len);
bool   kode_i2c_end(void);

bool   kode_spi_begin(uint8_t sck, uint8_t miso, uint8_t mosi, uint8_t cs,
                      uint32_t hz, uint8_t mode);
bool   kode_spi_transfer(const uint8_t *out, uint8_t *in, size_t len); /* ≤64 B */
bool   kode_spi_end(void);

bool   kode_uart_begin(uint8_t tx, uint8_t rx, uint32_t baud); /* 1200..921600 */
size_t kode_uart_write(const uint8_t *data, size_t len);
size_t kode_uart_read(uint8_t *data, size_t cap, uint32_t ms);
bool   kode_uart_end(void);
```

A pin lent to a bus or a module refuses `kode_pin_*` with `pin N is lent to …`.
A pin someone listens to (`pin_<n>_changed`, n = IO8..IO21) is an input and refuses driving.
The first J3 call claims the header for the app for the rest of the boot.

If driving LEDC directly, clock timers from the PLL
(`.clk_cfg = LEDC_USE_PLL_DIV_CLK`): XTAL-clocked timers fault on this P4
revision with ESP-IDF 6.1.

## Infrared

Needs the radio. NEC only for the protocol calls.

```c
bool          kode_ir_send(const char *protocol, uint32_t address, uint32_t command);
kode_ir_code_t kode_ir_receive(uint32_t ms);
kode_ir_code_t kode_ir_last(void);
const kode_ir_raw_t *kode_ir_receive_raw(uint32_t ms);
bool          kode_ir_send_raw(const uint16_t *us, uint32_t n, uint32_t carrier_hz);
bool          kode_ir_capture_start(const char *path);
bool          kode_ir_capture_stop(void);
bool          kode_ir_send_file(const char *path);
```

```c
typedef struct {
    bool ok; char protocol[8]; uint32_t address; uint32_t command;
} kode_ir_code_t;

typedef struct {
    uint32_t count; uint32_t carrier_hz; uint16_t us[512];
} kode_ir_raw_t;
```

NEC is 16+16 bits, leader 9000/4500 µs, bit 560 µs + 560/1690 µs. Raw frames
hold ≤512 durations (256 marks + spaces). A gap >12 ms splits frames. Capture
files hold ≤32 signals, 100 ms apart. The receiver ignores its own echo for
120 ms after sending. A capture always plays at 38 kHz.

## NFC (13.56 MHz)

Needs `CONFIG_KODEOS_NFC=y`, or the calls do not link.

```c
typedef struct { bool ok; char id[32]; char name[32]; } kode_tag_t;

bool         kode_nfc_scan_start(void);     /* every tag → nfc_tag event */
bool         kode_nfc_scan_stop(void);
kode_tag_t   kode_nfc_read_id(uint32_t ms);
const char  *kode_nfc_read(const char *type, uint32_t ms);  /* KODE_NFC_TEXT | KODE_NFC_URI */
bool         kode_nfc_write(const char *type, const char *data, uint32_t ms);
bool         kode_nfc_add_profile(const char *name, const char *type, const char *data);
bool         kode_nfc_emulate_start(const char *profile);
bool         kode_nfc_emulate_stop(void);

/* v0.1.6: whole NDEF messages, every record. */
bool kode_nfc_read_message(void *buf, uint32_t cap, uint32_t *len, uint32_t ms);
kode_nfc_record_t kode_nfc_record(const void *message, uint32_t len, uint32_t index);
bool kode_nfc_add_message_profile(const char *name, const void *message, uint32_t len);
```

Reads NFC-A (UID/model); NTAG Type 2 / Type 4 data. **v0.1.6 limits**: a
text/link is up to **255 bytes** (`KODE_NFC_TAG_DATA_MAX`), its field 256
(`KODE_NFC_TEXT_MAX`), a whole message **491 bytes**
(`KODE_NFC_MESSAGE_MAX`). Emulate a Type 2 tag with a 4- or 7-byte UID (not
10). Up to 8 profiles, shared by text and message profiles. v0.1.5's limit was
95/96 bytes. Mifare Classic: UID only. Scanning draws ~109 mA; stop it when
done. Stop emulation before reading/writing (one reader).

`kode_nfc_record_t` points into the message: `ok`, `kind` (`KODE_NFC_TEXT`,
`KODE_NFC_URI`, else `""`), `type`/`type_len`, `prefix`, `data`/`len`.

## RFID (125 kHz, EM4100)

```c
kode_tag_t kode_rfid_read_id(uint32_t ms);
bool       kode_rfid_write(const char *id, uint32_t ms);   /* T5577 */
bool       kode_rfid_emulate_start(const char *id);
bool       kode_rfid_emulate_stop(void);
```

IDs are five hex bytes, `"01:02:03:04:05"`; `:`/`-`/space separators optional.
The field stays up ≤1 minute. Carrier draws ~17 mA.

## Refusal checklist

When a call fails, check these before changing code:

1. Is the feature built in? `CONFIG_KODEOS_RADIO`, `_WIFI`, `_NET`, `_MQTT`,
   `_NFC`, `_BLE`, `KODE_LOWPOWER`.
2. Is the component in `idf_component.yml` and `REQUIRES`?
3. Is the app in `app_main()`/a task, not an AO?
4. Is the owner busy (radio scanning, audio playing, file listing)?
5. Is the pin lent, listened to, or the header claimed by someone else?
6. Is the value within the documented limit?

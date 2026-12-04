# Recipes

Short, compile-shaped snippets for the calls that do not have a complete
template. They assume `app_main()`, `kode_init()` and the Kconfig lines named
in each section.

## BLE peripheral

A GATT service of the app's own: one value a phone reads and subscribes to,
one the phone writes.

```c
#include <stdio.h>
#include <string.h>
#include "kode.h"

static const kode_ble_characteristic_t s_chars[] = {
    { "temp", "6e400002-b5a3-f393-e0a9-e50e24dcca9e", KODE_BLE_READ | KODE_BLE_NOTIFY },
    { "cmd",  "6e400003-b5a3-f393-e0a9-e50e24dcca9e", KODE_BLE_WRITE },
};
KODE_BLE_SERVICE("6e400001-b5a3-f393-e0a9-e50e24dcca9e", s_chars);

static void on_ble(const kode_event_t *e)
{
    if ( (NULL != e) && (NULL != e->source) && (0 == strcmp(e->source, "cmd")) )
    {
        kode_print("BLE wrote %d bytes", (int)e->value);
    }
}

void app_main(void)
{
    kode_init();
    (void)kode_event_add_listener(KODE_EVENT_BLE_WRITTEN, on_ble);
    (void)kode_ble_set_value("temp", "21.5", 4);

    uint32_t n = 0U;
    while ( true )
    {
        char text[16];
        (void)snprintf(text, sizeof(text), "%lu", (unsigned long)n++);
        (void)kode_ble_notify("temp", text, strlen(text));
        kode_delay(1000);
    }
}
```

Kconfig: `CONFIG_KODEOS_RADIO=y`, `CONFIG_BT_ENABLED=y`, `CONFIG_KODEOS_BLE=y`,
`CONFIG_KODEOS_BLE_CONSOLE=y`. A new pairing is refused in an app; a phone
bonded in kodeOS reconnects. A value is ≤`CONFIG_KODE_BLE_APP_VALUE_MAX` (244
by default), and a queued characteristic holds 8 values.

## HTTP with the app's own headers

```c
static const kode_http_header_t s_auth[] = {
    { "Authorization", "Bearer YOUR_TOKEN" },
    { "X-Api-Key",     "YOUR_KEY" },
    { NULL, NULL },
};

void app_main(void)
{
    kode_init();
    if ( !kode_wifi_connect("MyWiFi", "secret") )
    {
        kode_print("wifi: %s", kode_error());
        return;
    }

    const char *body = kode_http_get("https://api.example.com/me", s_auth);
    if ( NULL == body )
    {
        kode_print("GET: %s", kode_error());
        return;
    }
    kode_print("status %u: %s", (unsigned)kode_http_status(), body);

    const char *json = "{\"value\":42}";
    (void)kode_http_post("https://api.example.com/value", json, s_auth);
    kode_print("POST status %u", (unsigned)kode_http_status());
}
```

- `headers` is a `NULL`-name-terminated array; at most 8, 4000 bytes together.
- Pass `NULL` for no custom headers.
- A 404 is an answer; redirects are not followed; POST is JSON if the body
  starts `{`/`[`, else `text/plain`.
- Kconfig: `KODEOS_RADIO`, `KODEOS_WIFI`, `KODEOS_NET`.

## NFC: whole message, record by record

```c
uint8_t message[KODE_NFC_MESSAGE_MAX];
uint32_t len = 0U;

if ( kode_nfc_read_message(message, sizeof(message), &len, 3000) )
{
    for ( uint32_t i = 0U; ; ++i )
    {
        kode_nfc_record_t rec = kode_nfc_record(message, len, i);
        if ( !rec.ok )
        {
            break;
        }
        kode_print("record %lu: kind=%s len=%lu",
                   (unsigned long)i, rec.kind, (unsigned long)rec.len);
    }
}
else
{
    kode_print("nfc: %s", kode_error());
}
```

- Write a text or link: `kode_nfc_write(KODE_NFC_TEXT, "hello", 3000)`.
- Emulate a message: `kode_nfc_add_message_profile("contact", message, len)`,
  then `kode_nfc_emulate_start("contact")`.
- v0.1.6: text/link 255 B, message 491 B; v0.1.5 was 95 B.
- Kconfig: `KODEOS_NFC`.

## Audio: play, record, stream the microphone

```c
/* Play a WAV and wait until it is heard. 48 kHz, 16-bit, mono. */
(void)kode_audio_set(KODE_AUDIO_VOLUME, 80U);
(void)kode_audio_play("sd/hello.wav");

/* Record 10 s to a WAV; the folder must exist. */
(void)kode_audio_record_file("sd/rec.wav", 10000U);

/* Stream the microphone: 4,800 frames = 100 ms at 48 kHz. */
if ( kode_audio_mic_open() )
{
    int16_t frames[4800];
    for ( uint32_t i = 0U; i < 50U; ++i )   /* about 5 s */
    {
        uint32_t got = 0U;
        if ( !kode_audio_mic_read(frames, 4800U, 200U, &got) )
        {
            break;
        }
        /* process frames[0..got) */
    }
    (void)kode_audio_mic_close();
}
```

- The speaker and microphone share the codec: never at once.
- A microphone read that falls 5 s behind ends the stream
  (`KODE_AUDIO_MIC_LATE_MS`).
- v0.1.6 records up to 2 h, but memory is the real limit for the in-memory
  recorder (96 KB/s).

## IMU readout

```c
#include <math.h>
#include "kode.h"

void app_main(void)
{
    kode_init();
    (void)kode_screen_new("IMU");
    kode_widget_t accel = kode_screen_add_text("accel: -");
    kode_widget_t gyro  = kode_screen_add_text("gyro: -");
    kode_widget_t temp  = kode_screen_add_text("temp: -");

    while ( true )
    {
        kode_imu_t s = kode_imu_read();
        if ( isnan(s.accel_x) )
        {
            (void)kode_widget_set_text(accel, "accel: %s", kode_error());
            (void)kode_led_set_color(KODE_RED);
        }
        else
        {
            (void)kode_widget_set_text(accel, "X %+.2f Y %+.2f Z %+.2f g",
                                       (double)s.accel_x, (double)s.accel_y, (double)s.accel_z);
            (void)kode_widget_set_text(gyro, "gyro %+.0f %+.0f %+.0f dps",
                                       (double)s.gyro_x, (double)s.gyro_y, (double)s.gyro_z);
            (void)kode_widget_set_text(temp, "%.1f C", (double)s.temp);
            (void)kode_led_set_color(KODE_GREEN);
        }
        kode_delay(200);
    }
}
```

- A failed read returns `NAN`; test with `isnan()`.
- The IMU sleeps after 2 s without a read; waking takes ~200 ms.
- The axes are the chip's: screen facing you, x left, y down, z out.
- For a heading, `kode_mag_heading()`; calibrate first with
  `kode_mag_calibrate()` (60 s in v0.1.6).

## Complete projects

| Folder | What it adds |
|---|---|
| `assets/app_minimal_c/` | widgets, buttons, LED |
| `assets/app_canvas/` | full-glass canvas |
| `assets/app_lvgl_ui/` | `kscreen` + `kui` sheet |
| `assets/app_imu/` | IMU readout |

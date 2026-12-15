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

## BLE HID mouse and keyboard

The board can advertise as a standard Bluetooth mouse, keyboard or both. The
choice is read once per boot when AO_Radio registers its GATT table: make
`kode_ble_hid_select()` the **first SDK call** in `app_main()`, before
`kode_init()` or anything that can start Bluetooth. It is not stored; call it
every boot. HID needs `CONFIG_KODEOS_BLE_CONSOLE_PAIRING=y` (every kind is
refused without it) and the console's pairing setup.

```c
#include <string.h>
#include "kode.h"

static void on_pair(const kode_event_t *e)
{
    if (strcmp(e->name, KODE_EVENT_BLE_PAIR_CODE) == 0)
    {
        /* e->text is six digits with leading zeroes; e->value is the passkey. */
        kode_print("BLE pair code: %s", e->text);
    }
    else
    {
        /* e->value: 1 bonded, 0 not. */
        kode_print("BLE pair done: bonded=%ld", (long)e->value);
    }
}

void app_main(void)
{
    /* First SDK call: records the kinds before Bluetooth starts. The call
     * then brings kode_init() up; calling kode_init() again is harmless. */
    if (!kode_ble_hid_select(KODE_BLE_HID_MOUSE | KODE_BLE_HID_KEYBOARD))
    {
        kode_print("HID select: %s", kode_error());
    }
    kode_init();

    if (!kode_event_add_listener(KODE_EVENT_BLE_PAIR_CODE, on_pair) ||
        !kode_event_add_listener(KODE_EVENT_BLE_PAIR_DONE, on_pair))
    {
        kode_print("pair listener: %s", kode_error());
    }

    if (kode_button_was_pressed("top"))
    {
        /* Opens a five-minute pairing window (starts when a device leaves). */
        if (!kode_ble_pair_open())
        {
            kode_print("pair open: %s", kode_error());
        }
    }

    if (kode_ble_hid_ready())
    {
        (void)kode_ble_hid_mouse(0U, 10, 0, 0);   /* buttons, dx, dy, wheel */
        (void)kode_ble_hid_click(0x01U);          /* left button */
        (void)kode_ble_hid_tap(0U, 4U);           /* usage 4 = 'a' */
        {
            const uint8_t keys[1] = { 4U };
            (void)kode_ble_hid_keys(0U, keys);    /* hold 'a' */
            (void)kode_ble_hid_keys(0U, NULL);    /* release all keys */
        }
    }
}
```

Task-layer API (`kode.h`), all non-blocking:

| Call | Notes |
|---|---|
| `bool kode_ble_hid_select(uint8_t kinds)` | `KODE_BLE_HID_MOUSE` (`0x01`), `_KEYBOARD` (`0x02`), both or 0. False if the table is already registered, a kind is invalid, or the firmware lacks pairing. |
| `bool kode_ble_hid_ready(void)` | True when a host is connected and takes reports of every chosen kind. Sets no error. |
| `bool kode_ble_hid_mouse(uint8_t buttons, int8_t dx, int8_t dy, int8_t wheel)` | One mouse report. `buttons`: bit 0 left, 1 right, 2 middle; `dx/dy/wheel` -127..127. |
| `bool kode_ble_hid_click(uint8_t buttons)` | Press + release, both queued or neither; at least one button. |
| `bool kode_ble_hid_keys(uint8_t modifiers, const uint8_t *keys)` | One keyboard report: up to 6 usage IDs (1..101) held down, copied; `NULL` releases all. Modifier bits: left Control first. |
| `bool kode_ble_hid_tap(uint8_t modifiers, uint8_t key)` | Press + release one key, both or neither; usage 4 is `a`. |
| `bool kode_ble_pair_open(void)` | Ask for a five-minute pairing window. False when Bluetooth is off, no HID kind was chosen, or the radio is busy. |

Limits and behaviour:

- Reports are queued for one BLE link; the ring holds
  `KODE_BLE_HID_RING_SLOTS` (16) reports. A full queue fails the call
  (`KODE_NO_RESOURCES` in the AO layer). A keyboard release report
  (`kode_ble_hid_keys(0, NULL)`) is never refused for a full ring; still send
  it after any held `keys()` report. `click()`/`tap()` use two slots, both or
  neither.
- A mouse report is 4 bytes, a keyboard report 8 bytes (modifiers, zero, six
  keys). The board takes one BLE link: while a host uses HID, the console and
  console phone cannot connect. A device bonded while HID was served is a host
  and never gets the console; a console phone bonded without HID never gets
  reports. Forget/re-pair to change role. A firmware serving no HID hangs up on
  a HID host.
- Pairing security is the console's: with
  `CONFIG_KODEOS_BLE_PAIRING_PASSKEY=y` (default) the host pairs with a
  six-digit passkey shown by the app via `ble_pair_code`; without it pairing is
  Just Works (encrypted, not authenticated). Kconfig help for pairing notes
  `CONFIG_BT_NIMBLE_SM_SC_ONLY=0`. The AO event `BLE_PAIR_SIG` also carries
  `KODE_SYS_BLE_PAIR_REFUSED` (a device asked outside the window); the task
  layer exposes only `ble_pair_code` and `ble_pair_done` events.
- Kconfig:
  `CONFIG_KODEOS_RADIO=y`, `CONFIG_BT_ENABLED=y`, `CONFIG_KODEOS_BLE=y`,
  `CONFIG_KODEOS_BLE_CONSOLE=y`, `CONFIG_KODEOS_BLE_CONSOLE_PAIRING=y`, and
  normally `CONFIG_KODEOS_BLE_PAIRING_PASSKEY=y`. Bluetooth on/off is the
  user's Settings switch; calls fail or wait for it to turn on.

AO layer (`kode_sys.h`): call `kode_sys_ble_hid_select(kinds)` **before**
`kode_init()`; subscribe with `kode_sys_ble_pair_subscribe(me)` in the AO's
initial transition; call `kode_sys_ble_pair_open()` on a button and handle
`BLE_PAIR_SIG`:

```c
case BLE_PAIR_SIG: {                       /* kode_sys_ble_pair_t = BlePairEvt */
    BlePairEvt const *p = Q_EVT_CAST(BlePairEvt);
    if (p->phase == KODE_SYS_BLE_PAIR_SHOW) {
        char code[7];
        (void)snprintf(code, sizeof(code), "%06u",
                       (unsigned)(p->passkey % 1000000U));
        KLOG_I("app", "pair code: %s", code);   /* show it on the glass */
    } else if (p->phase == KODE_SYS_BLE_PAIR_DONE) {
        KLOG_I("app", "pair done: %d",
               (p->outcome == KODE_SYS_BLE_PAIR_OK) ? 1 : 0);
    } else {
        /* KODE_SYS_BLE_PAIR_REFUSED: happened outside the open window. */
    }
    return Q_HANDLED();
}
```

AO report commands are `kode_sys_ble_hid_mouse(buttons, dx, dy, wheel)`,
`kode_sys_ble_hid_click(buttons)`, `kode_sys_ble_hid_keys(modifiers, keys)`,
`kode_sys_ble_hid_tap(modifiers, key)` and immediate
`kode_sys_ble_hid_ready()`; bit and limit constants are `KODE_SYS_BLE_HID_*`.
They return `KODE_OK` when queued, `KODE_DENIED` when the kind is not served or
no host subscribes, `KODE_NO_RESOURCES` when the ring is full.

## MQTT

Task-layer MQTT is in `kode.h`: connect, publish, subscribe and receive inbound
payloads as `mqtt_message` events (there is no callback API in v0.1.6). It needs
a Wi-Fi address first.

```c
#include "kode.h"

static void on_mqtt(const kode_event_t *e)
{
    /* e->source = topic; e->value = payload bytes; e->text = NUL-terminated
     * payload copy (at most 240 bytes). The event is already "mqtt_message". */
    kode_print("mqtt %s (%ld B): %s", e->source, (long)e->value, e->text);
}

void app_main(void)
{
    kode_init();
    if (!kode_wifi_connect("MyWiFi", "secret"))     /* or (NULL, NULL): remembered */
    {
        kode_print("wifi: %s", kode_error());
        return;
    }
    if (!kode_event_add_listener(KODE_EVENT_MQTT_MESSAGE, on_mqtt))
    {
        kode_print("listener: %s", kode_error());
        return;
    }
    if (!kode_mqtt_connect("mqtt://broker.example.com:1883"))
    {
        kode_print("mqtt connect: %s", kode_error());
        return;
    }
    if (!kode_mqtt_subscribe("kode/demo/cmd"))
    {
        kode_print("subscribe: %s", kode_error());
    }
    if (!kode_mqtt_publish("kode/demo/status", "online"))
    {
        kode_print("publish: %s", kode_error());
    }

    while (kode_mqtt_is_connected())
    {
        kode_delay(1000U);
    }
    (void)kode_mqtt_disconnect();
}
```

Task-layer calls and limits (`kode.h`):

| Call | Notes |
|---|---|
| `bool kode_mqtt_connect(const char *uri)` | `mqtt://host[:port]` or `mqtts://host[:port]`, ≤`KODE_MQTT_URI_LIMIT` (95) bytes. Blocks up to `KODE_MQTT_WAIT_MS` (20 s). No user/password arguments in this layer. `mqtts://` checks the certificate against the wall clock and fails while `kode_time_unix()` is -1. |
| `bool kode_mqtt_publish(const char *topic, const char *text)` | Queue/accept a publish; true is not delivery. Topic 1..`KODE_MQTT_TOPIC_LIMIT` (79) bytes; text ≤`KODE_MQTT_TEXT_LIMIT` (240) bytes; `""` sends none. Waits up to `KODE_MQTT_BUSY_MS` (5 s) for network queue room. |
| `bool kode_mqtt_subscribe(const char *topic)` | Ask the broker for a topic. Up to `KODE_MQTT_SUBS_LIMIT` (16) at once; AO_Net resubscribes after a reconnect. Messages arrive as the `mqtt_message` event (`KODE_EVENT_MQTT_MESSAGE`). |
| `bool kode_mqtt_unsubscribe(const char *topic)` | Stop receiving a topic; same length limit and queue wait. |
| `bool kode_mqtt_is_connected(void)` | Never waits; false while the Kode channel holds the client. |
| `bool kode_mqtt_disconnect(void)` | Leave the broker; blocks up to 20 s; credentials/remembered Wi-Fi are unaffected. |

- The standard layer listener runs in kodeOS's listener task, one event at a
  time, not in `app_main`; `kode_event_wait()` and settings calls are refused
  there, other `kode.h` calls are allowed, and shared state needs a lock. At
  most 32 listeners and 16 queued events exist across all events; a full event
  queue drops events (`KODE_LISTENERS_MAX`, `KODE_EVENT_QUEUE_DEPTH`).
- The event carries `e->source` (topic) and `e->text` (payload, up to 240 B);
  the AO event `MqttMsgEvt` additionally carries `topic_cut`, `data_cut` and
  `retained` (`topic[80]`, `len` ≤240, `data[240]`).
- Kconfig for task layer (same for AO layer):
  `CONFIG_KODEOS_RADIO=y`, `CONFIG_KODEOS_WIFI=y`, `CONFIG_KODEOS_NET=y`,
  `CONFIG_KODEOS_MQTT=y`, and **`CONFIG_KODEOS_CHANNEL=n`** because the Kode
  channel holds the one MQTT client (a connect otherwise fails busy).
  `CONFIG_KODEOS_WIFI_AUTOJOIN=y` optionally joins a remembered network at
  boot; `CONFIG_KODEOS_CONSOLE=y` is useful for `wifi_join` and `time set`.

AO layer (`kode_sys.h`; full request map in `references/kode-sys.md`):

```c
/* Initial transition of the AO: subscribe to the published state/messages. */
QActive_subscribe(&me->super, MQTT_STATE_SIG);
QActive_subscribe(&me->super, MQTT_MSG_SIG);

/* Once Wi-Fi has an address: commands post and return KODE_OK (accepted). */
(void)kode_sys_mqtt_connect("mqtt://broker.example.com:1883", NULL, NULL);

/* In the AO switch: */
case MQTT_STATE_SIG: {
    MqttStateEvt const *st = Q_EVT_CAST(MqttStateEvt);
    if (st->state == KODE_SYS_MQTT_STATE_UP) {
        (void)kode_sys_mqtt_subscribe("kode/demo/cmd");
        (void)kode_sys_mqtt_publish("kode/demo/status", "online", 6U);
    }
    return Q_HANDLED();
}
case MQTT_MSG_SIG: {
    MqttMsgEvt const *m = Q_EVT_CAST(MqttMsgEvt);
    /* m->topic, m->data[0..m->len); inspect m->topic_cut/m->data_cut/retained */
    return Q_HANDLED();
}
```

AO commands are `kode_sys_mqtt_connect(uri, user, pass)` (user <33,
pass <65 bytes incl. NUL; `NULL`/`""` anonymous),
`kode_sys_mqtt_disconnect()`, `kode_sys_mqtt_publish(topic, data, len)`
(payload cut to `KODE_MQTT_PAYLOAD_MAX`, 240), `kode_sys_mqtt_subscribe(topic)`,
`kode_sys_mqtt_unsubscribe(topic)`; URI <96, topic <80 bytes incl. NUL.
`kode_sys_mqtt_is_connected()` and `kode_sys_mqtt_status(&st)`
(`kode_sys_mqtt_status_t { state, err, answers, uri, channel }`) are immediate;
`MQTT_STATE_SIG` carries `MqttStateEvt { state, err, uri }`. Subscribe only
once UP (or from the UP handler); AO_Net resubscribes up to 16 topics after a
reconnect. Messages are published to `MQTT_MSG_SIG`; a subscriber must not
block and must size its queue for the broker's bursts — a full QP queue is an
assert, not a drop. AO_Net is at priority `KODE_PRIO_NET` (2); an app AO at
`KODE_PRIO_USER_LOW` (1) is below it and needs a deeper queue. `kode_mqtt_*`
blocks and must not be called from an AO.

## RFID: write a T5577 and emulate a tag

Task layer (`kode.h`) uses five-byte EM4100 IDs such as `"01:02:03:04:05"`
(`:`, `-` and space separators optional). No Kconfig option is needed; AO_Rfid
starts when the app calls one of these doors. A missing antenna board cannot be
detected: a read simply times out.

```c
#include "kode.h"

void app_main(void)
{
    kode_init();

    kode_tag_t tag = kode_rfid_read_id(3000U);
    if (!tag.ok)
    {
        kode_print("no card: %s", kode_error());
        return;
    }
    kode_print("read %s (%s)", tag.id, tag.name);

    /* Clone the ID onto a T5577. Put the T5577 on the antenna BEFORE this
     * call: the write starts at once, then reads back; it does not search. */
    if (!kode_rfid_write(tag.id, 10000U))
    {
        kode_print("write: %s", kode_error());   /* not a T5577? no tag? */
    }
    else
    {
        kode_print("T5577 written and verified");
    }

    /* Present the Dot as an EM4100 tag at RF/64 until stopped. */
    if (!kode_rfid_emulate_start("01:02:03:04:05"))
    {
        kode_print("emulate: %s", kode_error());
    }
    else
    {
        kode_delay(10000U);
        if (!kode_rfid_emulate_stop())
        {
            kode_print("emulate stop: %s", kode_error());
        }
    }
}
```

- Signatures: `kode_tag_t kode_rfid_read_id(uint32_t ms)`;
  `bool kode_rfid_write(const char *id, uint32_t ms)`;
  `bool kode_rfid_emulate_start(const char *id)`;
  `bool kode_rfid_emulate_stop(void)`.
- A read loops windows for up to `ms` (field up while reading; read never
  boosts VO4). A write writes to a T5577, boosts VO4 to 3.3 V for the write,
  and reads back up to four windows; `ms` is the facade wait/deadline (field
  kept up at most one minute; 0 writes none). `KODE_TIMEOUT` on a write means
  the tag did not take the ID; `KODE_DENIED` means the front end is busy or the
  Dot is emulating. A call that finds the front end held waits up to
  `KODE_RFID_BUSY_MS` (5 s).
- Emulation starts as an EM4100 tag at RF/64, raises no field of its own, and
  drives `RFID_PULL` for as long as it plays; `kode_rfid_emulate_start()`
  replaces an already playing tag. While emulating, reads and writes fail; call
  `kode_rfid_emulate_stop()` first. The task-layer stop returns true when
  nothing plays any more (including when none played); if the front end is
  still releasing it returns false with an error telling you to call stop
  again. Emulation raises no field; a read or write's 125 kHz carrier uses one
  of the P4's four PWM timers (with expansion-header PWM: keep to at most three
  distinct frequencies and seven pins while reading/writing).
- AO layer (`kode_sys.h`; see `references/kode-sys.md`):
  `kode_sys_rfid_read(me, ms)` -> `RFID_OP_RSP_SIG`
  (`RfidOpRspEvt { write=false, rc, id[5], rf_div }`);
  `kode_sys_rfid_write(me, id, ms)` -> `RFID_OP_RSP_SIG`
  (`write=true`, `rc=KODE_OK` when read-back matched; `id` is copied and written
  back, `id[5]` most-significant nibble first);
  `kode_sys_rfid_emulate_start(me, id)` -> `RFID_EMU_RSP_SIG`
  (`RfidEmuRspEvt { rc, stop=false }`);
  `kode_sys_rfid_emulate_stop(me)` -> `RFID_EMU_RSP_SIG` (`stop=true`).
  Only the AO that started emulation may stop it (`KODE_DENIED` if another
  opened it or none plays; the tag plays on). `kode_sys_rfid_is_emulating()`
  is immediate. A request while the front end is busy answers `KODE_DENIED`;
  the AO layer never blocks the AO step.

## Infrared: NEC, raw capture and replay

Needs `CONFIG_KODEOS_RADIO=y` (the IR block is wired to the ESP32-C5). Only NEC
is decoded/encoded by the protocol calls; everything else is raw timing.

```c
#include "kode.h"

void app_main(void)
{
    kode_init();

    if (!kode_ir_send("nec", 0x1234U, 0x0001U))
    {
        kode_print("NEC send: %s", kode_error());
    }

    /* Wait up to 2 s for one frame; us[] holds mark/space durations in us. */
    const kode_ir_raw_t *raw = kode_ir_receive_raw(2000U);
    if (raw->count > 0U)
    {
        kode_print("heard %lu durations at %lu Hz",
                   (unsigned long)raw->count, (unsigned long)raw->carrier_hz);
        /* Replay with an explicit carrier; 38 kHz is the board's receiver. */
        if (!kode_ir_send_raw(raw->us, raw->count, 38000U))
        {
            kode_print("raw send: %s", kode_error());
        }
    }

    /* Capture up to 32 signals in the background to a text file, then replay
     * them 100 ms apart. The folder (here "sd") must exist. */
    if (kode_ir_capture_start("sd/key.ir"))
    {
        kode_delay(5000U);
        (void)kode_ir_capture_stop();
        (void)kode_ir_send_file("sd/key.ir");
    }
}
```

Task-layer calls and limits (`kode.h`):

| Call | Notes |
|---|---|
| `bool kode_ir_send(const char *protocol, uint32_t address, uint32_t command)` | Blocks until sent; only `"nec"` (any case); address/command 0..65535; 38 kHz carrier. |
| `kode_ir_code_t kode_ir_receive(uint32_t ms)` | Wait up to `ms` (or `KODE_FOREVER`) for a frame. Returns `{ ok, protocol[8], address, command }`; non-NEC frames return `ok=true` with `protocol="unknown"`. |
| `kode_ir_code_t kode_ir_last(void)` | Last frame heard, without waiting. |
| `const kode_ir_raw_t *kode_ir_receive_raw(uint32_t ms)` | Wait for a frame; result is task-owned and valid until the next raw read. `{ uint32_t count; uint32_t carrier_hz; uint16_t us[512]; }`; `carrier_hz` is 38000 when a frame arrives (the receiver cannot measure it) and 0 when nothing was heard; `us` is mark, space, mark, …; `count=0` on timeout/failure. |
| `bool kode_ir_send_raw(const uint16_t *us, uint32_t n, uint32_t carrier_hz)` | `n` 1..`KODE_IR_RAW_MAX` (512 durations = 256 marks/spaces); each ≤`KODE_IR_DURATION_MAX_US` (32767 µs); frame ≤`KODE_IR_FRAME_MAX_MS` (1500 ms, zero space counted as 32767 µs); carrier 20000..2000000 Hz. Odd `n` ends on a mark. |
| `bool kode_ir_capture_start(const char *path)` | Background capture of the first `KODE_IR_FILE_SIGNALS_MAX` (32) signals; `path` is `"sd/..."` or `"flash/..."` ≤`KODE_FILE_WRITE_PATH_MAX`, folder must exist. While capturing, reads fail at once; sends still work. |
| `bool kode_ir_capture_stop(void)` | Ends capture and writes the text file (`# kode ir capture v1`, blank line, `nec 0x… 0x…` or `raw <carrier>` + durations); blocks ~0.5 s. On write failure the capture is kept; fix and stop again. |
| `bool kode_ir_send_file(const char *path)` | Reads/validates the whole file before sending anything; sends all signals in order, `KODE_IR_FILE_GAP_MS` (100 ms) apart; a raw frame >1500 ms is not sent and the send ends there. Captured frames replay at 38 kHz. |

- Limits and receiver behaviour: raw receiver captures up to 256 symbols
  (`KODE_IR_RX_MAX_SYMBOLS`, exposed as 512 durations); a gap >12 ms splits
  frames; sending suppresses the receiver for the frame time + 120 ms so the
  unit does not hear its own echo. `kode_ir_last()` still holds the last frame
  the receiver produced.
- A call that finds the path busy waits `KODE_IR_BUSY_MS` (5 s); the first
  call of a boot waits for the C5 link to come up. Without `CONFIG_KODEOS_RADIO`
  every `kode_ir_*` call fails with `"this firmware has no infrared"`.
- AO layer (`kode_sys.h`; details in `references/kode-sys.md`):
  `kode_sys_ir_send_nec(addr, cmd)` is a command (no answer; `uint16_t` args);
  `kode_sys_ir_send_raw(me, sym, n, carrier_hz)` answers `IR_SEND_RAW_RSP_SIG`
  (`StatusRspEvt { rc }`; `sym` is `kode_sys_ir_symbol_t` = `IrSymbol
  { uint16_t mark_us, space_us }`, `n` 1..256, lent until answer);
  `kode_sys_ir_capture(me, out, cap, ms)` answers `IR_CAPTURE_RSP_SIG`
  (`{ rc, n }`, `out` lent, at most 256 symbols, `ms` capped at 10 minutes);
  `kode_sys_ir_last(me)` answers `IR_LAST_RSP_SIG` (`{ rc, have, frame }`,
  `kode_sys_ir_frame_t` = `IrFrame { uint16_t addr, cmd, symbols; bool nec }`).
  Heard frames are published as `IR_RX_SIG` (`IrRxEvt { addr, cmd, symbols, nec }`)
  to AOs subscribed to it, or as `KODE_EVENT_IR_RECEIVED` to task-layer
  listeners.

## Speaker stream

The task layer (`kode.h`) has a streaming speaker API as well as the whole-WAV
calls above. Everything is **48 kHz, 16-bit**; mono (`channels=1`) or stereo
left-right pairs (`channels=2`) which play as their mono mean.

```c
#include "kode.h"

#define STREAM_CHUNK_FRAMES 480U   /* 10 ms mono at 48 kHz */

void app_main(void)
{
    kode_init();
    (void)kode_audio_set(KODE_AUDIO_VOLUME, 80U);

    if (!kode_audio_stream_open(1U))        /* 1 mono, 2 stereo pairs */
    {
        kode_print("stream open: %s", kode_error());
        return;
    }

    int16_t frames[STREAM_CHUNK_FRAMES];
    for (uint32_t i = 0U; i < 100U; ++i)
    {
        for (uint32_t n = 0U; n < STREAM_CHUNK_FRAMES; ++n)
        {
            frames[n] = 0;                 /* put 48 kHz mono samples here */
        }
        uint32_t taken = 0U;
        if (!kode_audio_stream_write(frames, STREAM_CHUNK_FRAMES, 200U, &taken))
        {
            kode_print("stream write: %s (taken %lu)",
                       kode_error(), (unsigned long)taken);
            break;
        }
    }
    (void)kode_audio_stream_close();
}
```

- Signatures (`kode.h`, tasks only; they block):
  `bool kode_audio_stream_open(uint8_t channels)`,
  `bool kode_audio_stream_write(const int16_t *frames, uint32_t count, uint32_t ms, uint32_t *taken)`,
  `bool kode_audio_stream_close(void)`.
- `open(1)` takes mono samples; `open(2)` takes left-right pairs and plays
  their mean. `write()` blocks only while the stream is full, up to `ms`
  (`ms=0` takes what fits and returns); it holds **200 ms** of sound
  (`KODE_SYS_AUDIO_STREAM_FRAMES` = 9600 frames). `taken` reports how many
  frames went in. One task writes at a time.
- The open stream holds the codec exclusively: every other sound or recording
  is refused at once with `"audio is busy: a stream is open"`. A stream left
  `KODE_AUDIO_STREAM_IDLE_MS` (10 s) without a write that put frames in is
  closed automatically; the next write says so. `close()` blocks until the ring
  drains and has been heard. The speaker and microphone share the codec and
  never run at once. Ramp the last ~10 ms of synthesized audio to zero to avoid
  a click.
- Kconfig: no audio-specific option is required; AO_Audio is linked when an
  audio call is named. The speaker amplifier is enabled by the C5: with
  `CONFIG_KODEOS_RADIO=n` the first ~1.5 s of sound after app start is lost
  (wait about 2 s before the first stream); with `CONFIG_KODEOS_C5_HOLD=y` the
  first open waits for the C5 to boot (about 600 ms).
- AO layer (`kode_sys.h`; full answer map in `references/kode-sys.md`):
  `kode_sys_audio_stream_open(me)` is a request answered by
  `AUDIO_STREAM_OPEN_RSP_SIG` (`kode_sys_audio_answer_t` = `AudioDoneEvt { rc,
  frames }`); `kode_sys_audio_stream_write(me, frames, n, channels, &taken)` is
  immediate and may be called from the opener AO or its own task with `channels`
  `KODE_SYS_AUDIO_CHANNELS_MONO` or `_STEREO`, returning `KODE_OK`,
  `KODE_TIMEOUT` (partial, `taken`) or `KODE_DENIED` (wrong AO/bad arg);
  `kode_sys_audio_stream_close(me)` is a request answered by
  `AUDIO_STREAM_CLOSE_RSP_SIG`. Only the AO that opened the stream writes and
  closes it; AO_Audio closes after 10 s without a write that put frames in and
  the next write returns `KODE_DENIED`.

## Low power and rest

Task layer (`kode.h`): `kode_rest()` / `kode_rest_end()` for named parts, and
`kode_power_off()` for deep sleep. There is **no `kode_power_sleep()`** in
`kode.h` v0.1.6: request ASLEEP with the extended-layer command
`kode_sys_power_sleep()` (callable from a task or an AO). All three board
states need `CONFIG_KODE_LOWPOWER=y`, which depends on `CONFIG_KODEOS_RADIO=y`.
The current docs power page requires these five lines even if the app does not
use Bluetooth:

```ini
CONFIG_KODE_LOWPOWER=y
CONFIG_KODEOS_RADIO=y
CONFIG_BT_ENABLED=y
CONFIG_KODEOS_BLE=y
CONFIG_KODEOS_BLE_CONSOLE=y
```

`CONFIG_KODE_LOWPOWER_IDLE` (default y with lowpower) lets AO_LowPower send the
board to ASLEEP after `sleep_after` of idle time; KodeOS disables it. Without
`CONFIG_KODE_LOWPOWER`, `kode_rest()` returns false with a `kode_error()` naming
the lowpower option, `kode_sys_rest()`/`kode_sys_power_sleep()` return
`KODE_DENIED` and log `low power not built`, and `kode_power_off()` is refused.

```c
#include "kode.h"
#include "kode_sys.h"   /* for kode_sys_power_sleep() and the LOWPOWER_* events */

void app_main(void)
{
    kode_init();

    /* Rest named parts while the board stays AWAKE. PANEL implies SCREEN and
     * TOUCH; RADIO needs SOUND beside it; CPU needs the screen at rest and no
     * USB cable. Use wake=NULL for buttons only. */
    const kode_rest_wake_t wake = {
        .touch = false,       /* refused if TOUCH or PANEL is at rest */
        .pin = 8U,            /* J3 IO8..IO21; must be free/no listener */
        .pin_level = false,   /* wake on low level */
        .after_ms = 30000U,   /* wake after 30 s; 0 = none */
    };
    uint32_t parts = KODE_REST_SCREEN | KODE_REST_PANEL | KODE_REST_TOUCH |
                     KODE_REST_SOUND | KODE_REST_RADIO | KODE_REST_CPU;

    if (!kode_rest(parts, &wake))
    {
        kode_print("rest: %s", kode_error());
    }
    else
    {
        /* With KODE_REST_CPU the system clock stops; wait for a button/wake
         * with kode_event_wait(), not by polling the board. */
        kode_event_t ev;
        (void)kode_event_wait(KODE_EVENT_BUTTON_TOP_PRESSED, 60000U, &ev);
        if (kode_rest_end()) {
            kode_print("rest ended");
        } else {
            kode_print("rest end: %s", kode_error());
        }
    }

    /* ASLEEP: extended-layer command; outcome appears on LOWPOWER_STATE_SIG
     * (or LOWPOWER_REFUSED_SIG if a cable/owner refuses). Returns at once. */
    (void)kode_sys_power_sleep();

    /* Later, on a user action, OFF: deep sleep, only BOT wakes; on battery
     * kode_power_off() does not return, on USB it returns false and leaves
     * the board running. */
    if (!kode_power_off()) {
        kode_print("off refused: %s", kode_error());
    }
}
```

- `bool kode_rest(uint32_t parts, const kode_rest_wake_t *wake)` blocks until
  every named part has answered, up to `KODE_REST_BOUND_MS` (37000 ms): each
  owner gets 3 s per step, and a busy owner is asked again every 1 s for up to
  10 s from the call. `bool kode_rest_end(void)` brings them back. Return true
  only when every named part rested/returned; false leaves already-rested parts
  at rest and sets `kode_error()` to the failing part. One asker at a time.

| Part mask (`kode.h`) | `kode_sys.h` constant | Bit | Meaning |
|---|---|---|---|
| `KODE_REST_SCREEN` | `KODE_SYS_REST_SCREEN` | `0x01` | Panel in sleep-in, link down (as `kode_display_sleep(true)`). Held until end. |
| `KODE_REST_PANEL` | `KODE_SYS_REST_PANEL` | `0x02` | Panel supply off; automatically also takes screen and touch. Held until end. |
| `KODE_REST_TOUCH` | `KODE_SYS_REST_TOUCH` | `0x04` | Touch auto-sleep, no interrupt; reports nothing. Held until end. |
| `KODE_REST_SOUND` | `KODE_SYS_REST_SOUND` | `0x08` | Amplifier off/codec closed once; next sound brings it back. Never reported at rest. |
| `KODE_REST_CARD` | `KODE_SYS_REST_CARD` | `0x10` | Card unmounted/unpowered once; next file brings it back. Never reported at rest. |
| `KODE_REST_RADIO` | `KODE_SYS_REST_RADIO` | `0x20` | C5 sleeps between wakes, Wi-Fi/BT sessions kept; needs `SOUND` in the same request; scans refused while resting. Held until end. |
| `KODE_REST_CPU` | `KODE_SYS_REST_CPU` | `0x40` | P4 light-sleeps when every task is idle; needs screen at rest and no USB cable. Ends at first wake. |

- Parts go down in the order sound, card, touch, screen, panel, radio, CPU, and
  come back CPU, radio, panel, screen, touch. With `CPU` the QP tick and
  `QTimeEvt`s stop, so finish file/network work first. Wake sources besides
  every button: `wake.touch` (not with touch/panel at rest), `wake.pin` +
  `wake.pin_level` (J3 IO8..21, must be free or input with no interrupt; after
  wake the pin returns to free or its prior input/pull), and `wake.after_ms`
  from return. A USB cable, console line, MQTT message and battery protection
  also end the CPU part; `off_after` keeps counting and can switch the board
  OFF. A wake ends only the CPU part; the other parts stay away until
  `kode_rest_end()`. Calling `kode_rest()` again adds parts/wake sources and
  lets the CPU sleep again. `kode_display_sleep(false)` wakes a rested
  display and makes `KODE_REST_CPU` refused until the screen rests again.
- `kode_power_off()`: deep sleep; needs `CONFIG_KODE_LOWPOWER=y`; runs an
  owner-rest round with up to `KODE_LOWPOWER_ORDER_MS` grace (10 s); refused
  while USB is connected; on battery it does not return. BOT wakes from OFF
  (hold about 1 s for the boot gate). It does not enter battery ship mode
  (console `ship_mode` only).
- ASLEEP (`kode_sys_power_sleep()`): light sleep with radios kept, screen dark
  showing the minute; wakes on BOT/TOP, a BLE/Kode-channel/MQTT message, a
  console line, a cable, an owner's time or an AWAKE request; after `off_after`
  it can proceed to OFF. `kode_sys_power_off()` is the non-blocking OFF command.
  Outcomes are published as `LOWPOWER_STATE_SIG` (`LowPowerStateEvt { state,
  cause, prev }`, states `KODE_LP_AWAKE`, `_ASLEEP`, `_OFF`, `_DARK`) or
  `LOWPOWER_REFUSED_SIG` (`LowPowerRefusedEvt { src, why }`); a USB cable
  refuses with `cable: external power`.

AO layer (`kode_sys.h`; full map in `references/kode-sys.md` and
<https://docs.kode.diy/sdk/kaos/part-rest>):

```c
/* Commands to AO_LowPower. Subscribe in the AO's initial transition:
 * QActive_subscribe(&me->super, LOWPOWER_PART_SIG); */
(void)kode_sys_rest(KODE_SYS_REST_SCREEN | KODE_SYS_REST_CPU,
                    &(const kode_sys_rest_wake_t){ .after_ms = 30000U });

case LOWPOWER_PART_SIG: {
    LowPowerPartEvt const *p = Q_EVT_CAST(LowPowerPartEvt);
    if (p->what == KODE_LP_PART_ANSWER) {
        /* p->rc, p->parts (KODE_LP_PART_* still at rest), p->why */
    } else if (p->what == KODE_LP_PART_WOKE) {
        /* p->cause: KODE_LP_WAKE_*; other parts stay at rest */
    }
    return Q_HANDLED();
}
```

`kode_sys_rest(parts, wake)` / `kode_sys_rest_end()` are commands: `KODE_OK`
means the request was posted and exactly one `LOWPOWER_PART_SIG` with
`what == KODE_LP_PART_ANSWER` follows; its `rc` is `KODE_OK` or `KODE_DENIED`
with `why` such as `rest: underway`, `radio: needs sound at rest`,
`cpu: needs the screen at rest` or `cable: external power`. `KODE_OK` is not
the outcome and `KODE_LP_PART_WOKE`/`KODE_LP_PART_TAKEN` can also arrive
unasked. The immediate return is `KODE_DENIED` in a build without
`CONFIG_KODE_LOWPOWER`, and `KODE_NO_RESOURCES` if the queue margin/pool is
full. The wake struct is `kode_sys_rest_wake_t { bool touch; uint8_t pin;
bool pin_level; uint32_t after_ms; }`. `LOWPOWER_PART_SIG` is published;
`LowPowerPartEvt` fields are `what, rc, parts, cause, src, why` (`why` is
`"part: reason"` on refusal). `kode_sys_power_sleep()`/`kode_sys_power_off()`
are commands whose outcome is published as `LOWPOWER_STATE_SIG` or
`LOWPOWER_REFUSED_SIG`.

## Complete projects

| Folder | What it adds |
|---|---|
| `assets/app_minimal_c/` | widgets, buttons, LED |
| `assets/app_canvas/` | full-glass canvas |
| `assets/app_lvgl_ui/` | `kscreen` + `kui` sheet |
| `assets/app_imu/` | IMU readout |
| `assets/app_camera/` | Camera: button-triggered JPEG |
| `assets/app_mesh/` | Mesh: receive-only LoRa |
| `assets/app_robotics/` | Robotics: watchdog-fed motor demo |
| `assets/app_fck/` | F*CK: passive Wi-Fi/BLE survey |

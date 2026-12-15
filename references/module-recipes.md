# Module recipes — Camera, Mesh, Robotics, F\*CK

Source: the module SDK repositories at their published tags —
**kode-camera-sdk v0.1.2**, **kode-mesh-sdk v0.1.1**,
**kode-robotics-sdk v0.1.1**, **kode-fck-sdk v0.2.3** — their public headers,
READMEs and examples. Reviewed 2026-12-15. For install choices, version table,
emulator notes and catalog rule B1, read `references/emulator-and-modules.md`.
Complete projects to copy are `assets/app_camera/`, `assets/app_mesh/`,
`assets/app_robotics/` and `assets/app_fck/`; they use the task layer and
keep all actions behind an explicit button press (receive/passive or
watchdog-guarded demos). The recipes below cover both task and AO layers.

## Shared setup

An app pins `kodediy/kode` at **v0.1.6** once in `main/idf_component.yml`, then
adds one module component. The module components do not pin kode-sdk
themselves. Pick the task or AO layer, pin it at one published tag, add its
component name to `REQUIRES`, and use no `override_path` in your app
manifest.

| Module | Task layer (`*.h`) | AO layer (`*_sys.h`) | Tag |
|---|---|---|---|
| Camera | `kodediy/camera` — `path: components/camera` | `kodediy/camera_sys` — `path: components/camera_sys` | v0.1.2 |
| Mesh | `kodediy/mesh` — `path: components/mesh` | `mesh_sys.h` comes with `kodediy/mesh` | v0.1.1 |
| Robotics | `kodediy/robotics` — `path: components/robotics` | `kodediy/robotics_sys` — `path: components/robotics_sys` | v0.1.1 |
| F\*CK | `kodediy/fck` — `path: components/fck` | `kodediy/fck_sys` — `path: components/fck_sys` | v0.2.3 |

```yaml
# main/idf_component.yml — example: Camera task layer
dependencies:
  kodediy/kode:
    git: https://github.com/kodediy/kode-sdk.git
    path: components/kode
    version: v0.1.6
  kodediy/camera:
    git: https://github.com/kodediy/kode-camera-sdk.git
    path: components/camera
    version: v0.1.2
```

```cmake
# main/CMakeLists.txt
idf_component_register(SRCS "app_main.c" INCLUDE_DIRS "."
                       REQUIRES kode camera)   # camera_sys, mesh, robotics, or fck
```

Copy the module example's top-level `CMakeLists.txt` (it fetches `kbsp`'s
board settings) and its `sdkconfig.defaults`. At minimum the app needs
`CONFIG_KODEOS_RADIO=y` because the Dot's C5 switches J3's 3.3 V supply and
the microSD's supply. The examples also disable Wi-Fi/net when unused because
a Wi-Fi scan can hold the C5 link for tens of seconds; Mesh and F\*CK add
`CONFIG_UART_ISR_IN_IRAM=y` so lent UART pins do not lose bytes during flash
writes.

- **Two layers, one owner.** The task layer blocks and returns `bool` plus
  `*_error()`. The AO layer returns `KODE_OK` for "taken" and delivers an
  answer on a `*_RSP_SIG`; commands have no answer. Never mix a blocking call
  into an AO handler.
- **Subscribe before relying on news.** News signals are posted to AOs that
  called `*_sys_subscribe(me)`; request answers are posted to the asker only
  and are never published. Each SDK reserves its own signal range above
  `MAX_SIG`; the app's own signals start at `MAX_SIG`.
- **No autonomous action.** Finding a module never starts a motor, takes a
  photo or keys a radio; an explicit call (normally after a user action) does.
- **Power/radio links.** The module's 3.3 V comes through the C5. Without
  `CONFIG_KODEOS_RADIO=y` the SDK cannot switch that supply (an image with no
  radio leaves J3 powered).

## Camera — OV5640 on J3

Camera paths are absolute virtual paths (`"/sdcard/photo.jpg"`). `kode.h`'s
file calls name the same card `"sd/..."` (`kode_file_create_folder("sd/photos")`
creates the folder that camera calls see as `"/sdcard/photos"`). A path holds
at most `CAMERA_PATH_MAX` bytes including its NUL terminator (90 characters
plus the terminator). Add the five OV5640
Kconfig lines from `kode-camera-sdk/README.md` (`CONFIG_CAMERA_OV5640=y` and
its DVP/RGB565 format selections), plus `CONFIG_KODEOS_RADIO=y`.

### Task layer: save a photo

```c
#include "kode.h"
#include "camera.h"

KODE_APP_MANIFEST("Camera photo", "tools");

void app_main(void)
{
    kode_init();
    if (!camera_begin())
    {
        kode_print("camera start: %s", camera_error());
        return;
    }
    /* Keep the 5 MP block while PSRAM is still whole. */
    (void)camera_big_photo_memory_reserve();

    if (!camera_wait_present(5000U))
    {
        kode_print("no camera: %s", camera_error());
    }
    else
    {
        /* Mend a save cut by power loss, then take an upright 5 MP JPEG. */
        (void)camera_photo_recover("/sdcard/photo.jpg");
        camera_photo_options_t shot = {
            .resolution = CAMERA_RESOLUTION_5MP,
            .quality = 90U,
            .focus = true,          /* run a focus pass before the shutter */
        };
        if (!camera_photo_save_with_options("/sdcard/photo.jpg", &shot))
        {
            kode_print("photo: %s", camera_error());
        }
    }

    (void)camera_end();
    kode_exit();
}
```

For a JPEG in RAM instead of a file:

```c
camera_photo_t photo;
if (camera_photo_with_options(&shot, &photo))
{
    /* photo.jpeg / photo.length; photo.width, height, quality_applied,
       zoom_applied, degraded say what was actually produced. */
    camera_photo_free(&photo);       /* frees the JPEG and zeroes the struct */
}
```

`camera_photo_options_t` keys: `resolution` `PREVIEW` (800×600), `2MP`
(1616×1208) or `5MP` (2592×1944); optional `width`/`height` crop (both or
neither, never above the resolution's pixels); `fill` (`CAMERA_COVER`,
`CONTAIN`, `STRETCH`); `mirror`; `zoom_x16` (16 = 1×, 256 = 16×, crop only);
`pan_x`/`pan_y` in thousandths; `quality` 1–100 (0 = 90); `focus`; `no_exif`;
`gps` pointer for EXIF. A big photo pauses the preview for a few seconds.
A JPEG that does not fit the 3.1 MB block is re-encoded at lower quality and
reported with `quality_applied`/`degraded`.

### Task layer: video with sound

```c
uint32_t mended = 0U;
(void)camera_video_repair("/sdcard", &mended);   /* close clips cut by power loss */

camera_video_options_t opts = {
    .quality = 70U,
    .audio = true,
    .max_ms = 30000U,          /* 0 = 60 s default; KODE_FOREVER for no limit */
    .audio_delay_ms = 0,       /* measure with the clap test */
    .fps = 0U,                 /* 0 = lowest grid losing no sensor frame: 15 */
};
if (camera_video_start("/sdcard/clip.mov", &opts))
{
    kode_delay(1000U);
    camera_video_info_t info;
    camera_video_info(&info);          /* recording, frames, dropped, bytes, ... */
    (void)camera_video_zoom(32U);      /* 32 = 2x; apply to next frame */
    (void)camera_video_stop();         /* waits up to 10 s for the last write */
}
```

The movie is QuickTime/MJPEG plus PCM audio. `fps` must be 1–30 and a
divisor of 48000 (1, 2, 3, 4, 5, 6, 8, 10, 12, 15, 16, 20, 24, 25, 30);
the sensor gives 14.3 distinct frames/s, so 15 repeats about one slot in
twenty and a lower value skips frames. Sound is recorded in 0.5 s pieces;
gaps are filled with silence and counted in `silence_ms`. `camera_video_stop`
and `camera_end` take time to close the file. The folder must exist.

### Task layer: autofocus and touch-to-focus

```c
/* Default is CAMERA_FOCUS_AUTO: one sweep at start and on scene changes. */
(void)camera_focus_mode(CAMERA_FOCUS_MANUAL);
if (!camera_focus_at(200U)) {          /* lens 0 far .. 1023 near, rest 21 */
    kode_print("focus: %s", camera_error());
}
bool focused = camera_focus(1500U);    /* pass on the current window */
/* Or one point in the upright 800 x 600 frame: */
bool point_focused = camera_focus_point(400U, 300U, 1500U);
camera_focus_info_t fi;
camera_focus_info(&fi);                /* mode, engine, searching, focused, lens, why */

/* For a touch on a fitted preview, map glass to frame first. */
camera_fit_options_t fit = { .width = 410U, .height = 502U, .fill = CAMERA_COVER };
uint16_t fx = 0U, fy = 0U;
if (camera_fit_point(&fit, touch_x, touch_y, &fx, &fy))
{
    (void)camera_focus_point(fx, fy, 1500U);
}
```

`camera_focus()`/`camera_focus_point()` return `true` when the pass ended,
but the result is in `camera_focus_info_t.focused`. A flat scene may find no
focus. The optional OV5640 focus microcontroller firmware (4077 bytes,
separate licence) is not required; the default contrast autofocus is in the
SDK. `CAMERA_FOCUS_CENTRE` is the centre sentinel for `camera_focus_point`.

### AO layer: camera without blocking

Start in `app_main`:

```c
kode_init();
if (KODE_OK != camera_sys_begin())
{
    KLOG_E(TAG, "camera did not start");
}
/* Then construct and start the app AO. */
```

In the AO initial transition subscribe to the news
(`camera_sys_subscribe(&me->super)`), subscribe to buttons if needed, and
size the queue for the doors you use: `CAMERA_SYS_DOORS` is 13, plus room for
news and own events (the photo example uses `CAMERA_SYS_DOORS + news + own`).
Then handle requests and answers:

```c
case CAMERA_MODULE_FOUND_SIG:
    /* news: value 1 upright, 2 turned; camera_sys_is_present() is true */
    break;

case BUTTON_EVT_SIG: {
    ButtonEvt const *be = (ButtonEvt const *)e;
    if (be->pressed && (KODE_SYS_BUTTON_TOP == (uint32_t)be->id) && camera_sys_is_present())
    {
        /* Door "recover" is released before its answer is posted, so the
           answer handler may immediately open door "save". */
        (void)camera_sys_photo_recover(&me->super, "/sdcard/photo.jpg");
    }
    break;
}

case CAMERA_PHOTO_RECOVER_RSP_SIG: {
    camera_sys_answer_t const *a = Q_EVT_CAST(camera_sys_answer_t);
    if (KODE_OK == a->rc)
    {
        static camera_photo_options_t const shot = {
            .resolution = CAMERA_RESOLUTION_5MP, .quality = 90U, .focus = true,
        };
        (void)camera_sys_photo_save(&me->super, "/sdcard/photo.jpg", &shot);
    }
    else
    {
        KLOG_W(TAG, "recover: %s", a->why);
    }
    break;
}

case CAMERA_PHOTO_SAVE_RSP_SIG: {
    camera_sys_answer_t const *a = Q_EVT_CAST(camera_sys_answer_t);
    if (KODE_OK == a->rc) { KLOG_I(TAG, "photo saved"); }
    else { KLOG_W(TAG, "save: %s", a->why); }
    break;
}

case CAMERA_PHOTO_RSP_SIG: {
    /* In-memory photo: answer is camera_sys_photo_answer_t. */
    camera_sys_photo_answer_t const *a = Q_EVT_CAST(camera_sys_photo_answer_t);
    if (KODE_OK == a->rc)
    {
        /* use a->photo.jpeg / a->photo.length, then: */
        camera_photo_t copy = a->photo;
        camera_sys_photo_free(&copy);
    }
    break;
}

case CAMERA_VIDEO_START_RSP_SIG: {
    camera_sys_answer_t const *a = Q_EVT_CAST(camera_sys_answer_t);
    if (KODE_OK == a->rc) { KLOG_I(TAG, "recording"); }
    break;
}
case CAMERA_VIDEO_ENDED_SIG:
    /* news: value 0 stopped or reached length, else a kode_status_t;
       read camera_sys_video_info() for final numbers */
    break;

case CAMERA_FOCUS_RSP_SIG: {
    /* answer to camera_sys_focus() / _focus_point(): */
    camera_sys_focus_answer_t const *a = Q_EVT_CAST(camera_sys_focus_answer_t);
    KLOG_I(TAG, "focus rc=%d focused=%d", (int)a->rc, (int)a->focused);
    break;
}
```

AO-layer summary for Camera:

| Kind | Calls |
|---|---|
| Requests | `camera_sys_photo` (`CAMERA_PHOTO_RSP_SIG`, `camera_sys_photo_answer_t`), `_photo_save` (`CAMERA_PHOTO_SAVE_RSP_SIG`, `camera_sys_answer_t`), `_photo_recover` (`CAMERA_PHOTO_RECOVER_RSP_SIG`), `_get` (`CAMERA_GET_RSP_SIG`, `camera_sys_value_answer_t`), `_sensor_info` (`CAMERA_SENSOR_RSP_SIG`, `camera_sys_sensor_answer_t`), `_register_read` (`CAMERA_REGISTER_RSP_SIG`, value), `_focus`/`_focus_point` (`CAMERA_FOCUS_RSP_SIG`, `camera_sys_focus_answer_t`), `_video_start` (`CAMERA_VIDEO_START_RSP_SIG`), `_video_stop` (`CAMERA_VIDEO_STOP_RSP_SIG`), `_video_repair` (`CAMERA_VIDEO_REPAIR_RSP_SIG`, value = count), `_big_photo_memory` (`CAMERA_MEMORY_RSP_SIG`), focus firmware/lab requests. All answers carry `rc` and `why` (`const char *`); free any JPEG with `camera_sys_photo_free()`. |
| Commands | `camera_sys_standby(on)`, `_set(s, value)`, `_settings_reset()`, `_focus_mode(mode)`, `_focus_at(lens)`, `_video_zoom(zoom_x16)`. |
| Immediates | `camera_sys_is_present()`, `_status_read(&st)`, `_focus_info(&fi)`, `_video_info(&vi)`, `_setting_info(s, &si)`, `_status_text(rc)`, `_state_name(state)`, `_frame_take(&f)` + `_frame_give(&f)`, `_fit`/`_fit_with_options`/`_fit_point`/`_pixel`. `camera_sys_frame_take` never waits: use it in a render timer, fit to the LVGL canvas, then give the frame back. |
| News | `CAMERA_MODULE_FOUND_SIG`, `_MODULE_LOST_SIG`, `_WRONG_MODULE_SIG`, `_FOCUS_DONE_SIG`, `_VIDEO_ENDED_SIG`, `_MEMORY_EXHAUSTED_SIG`, `_AUDIO_LOST_SIG`, `_SETTING_LOST_SIG`, `_SETTING_RESTORED_SIG`, `_PHOTO_TAKEN_SIG` (`camera_sys_news_t { value }`). |

Settings: `camera_set/get/setting_info` expose 23 `camera_setting_t` values
(use `CAMERA_SETTING_COUNT` and `camera_setting_info()` for a menu's name,
range and default). Defaults include `CAMERA_VIVID=1` and white balance
`NEUTRAL`. Settings survive `camera_end`/re-`begin` until
`camera_settings_reset()`. Turning off `CAMERA_LENS_CORRECTION`,
`CAMERA_PIXEL_CORRECTION` and `CAMERA_GAMMA` together may restart the
camera; the SDK restores kept settings when it returns.

Camera validation note for v0.1.2: `module`, `photo` and `settings` have run
on a module; `viewer`, `video` and `console_actions`, a v1.1 module, plus the
movie audio offset against picture, had not run on a module with this version
when reviewed.

## Mesh — LR2021 LoRa (868 MHz / 2.4 GHz) + GNSS

Add `CONFIG_KODEOS_RADIO=y` and `CONFIG_UART_ISR_IN_IRAM=y`. Use an antenna
or 50 Ω load on the SMA of every band used for transmitting: sub-GHz is J501
(868 MHz), 2.4 GHz is J502. The SDK enforces the 868 MHz 1 % duty budget and
caps power to the region's limit; asking beyond it is held down, not
exceeded. Until the app calls `mesh_radio_antennas_confirm(true)` every
transmit is held to the safe power; the app should give that confirmation
only after the person confirms the antenna/load. Transmitting is the app's
legal responsibility: 868 MHz is a European band and local rules vary.
`mesh.h` task layer and `mesh_sys.h` AO layer share one owner, `AO_Mesh`.

### Task layer: receive LoRa packets (no transmit)

```c
#include "kode.h"
#include "mesh.h"

KODE_APP_MANIFEST("Mesh receive", "tools");

void app_main(void)
{
    kode_init();
    if (!mesh_begin())
    {
        kode_print("mesh start: %s", mesh_error());
        return;
    }
    while (!mesh_wait_present(5000U))
    {
        kode_print("no Mesh on J3 yet: %s", mesh_error());
    }

    /* 868.3 MHz, SF9, region power cap; receiver stays off until asked. */
    if (!mesh_radio_begin(MESH_BAND_SUB_GHZ, 9U, MESH_REGION_SUB_GHZ_DBM_X10))
    {
        kode_print("radio: %s", mesh_error());
    }
    else if (!mesh_radio_receive(true))
    {
        kode_print("receive: %s", mesh_error());
    }
    else
    {
        for (;;)
        {
            mesh_packet_t rx;
            if (mesh_radio_read(&rx))
            {
                kode_print("packet %u B  RSSI %.0f  SNR %.1f  CRC %s",
                           (unsigned)rx.length, (double)rx.rssi_dbm,
                           (double)rx.snr_db, rx.crc_valid ? "ok" : "bad/none");
            }
            kode_delay(20U);
        }
    }

    (void)mesh_end();
    kode_exit();
}
```

`mesh_radio_read()` copies the oldest queued packet; the `packet_received`
event (or `MESH_PACKET_RECEIVED_SIG` in an AO) only announces that one is
waiting. `MESH_PAYLOAD_MAX` is 255 bytes. `mesh_radio_begin()` blocks under a
second to calibrate; `mesh_radio_receive(true)` turns on continuous receive.
For whole custom LoRa settings: `mesh_radio_config_default(band, &cfg)`,
edit `frequency_hz`, `bandwidth_hz`, `spreading_factor` (5–12; 7–12 unless
`CONFIG_MESH_LAB`), `coding_rate`, `preamble`, `sync_word`, `power_dbm_x10`,
then `mesh_radio_configure(&cfg)`; `mesh_radio_calibrate(freqs, count)` keeps
up to `MESH_CALIBRATIONS_MAX` (3) frequencies and `mesh_radio_retune(&cfg)`
retunes among them quickly. `mesh_radio_standby()` stops activity but keeps
the setting; `mesh_radio_end()` sleeps the chip and forgets the setting.
`mesh_radio_channel_busy(&busy)` and `mesh_radio_cad(symbols, fast,
&detected)` / `mesh_radio_cad_receive(...)` inspect the channel before
talking. `mesh_radio_test()` is lab-build only (`CONFIG_MESH_LAB`).

### Task layer: transmit one packet (only on a user action)

```c
/* Call only after the person confirms an antenna or 50 ohm load is on J501,
   and only from a task (never an AO step). */
if (!mesh_radio_antennas_confirm(true))
{
    kode_print("antennas: %s", mesh_error());
}
else
{
    uint32_t wait_ms = mesh_radio_send_wait_ms();
    if (wait_ms > 0U)
    {
        kode_print("duty budget busy for %lu ms more", (unsigned long)wait_ms);
    }
    else
    {
        static uint8_t const payload[] = "hello from Kode";
        bool ok = mesh_radio_send(payload, (uint8_t)(sizeof(payload) - 1U));
        kode_print("send: %s", ok ? "gone" : mesh_error());
    }
}
```

`mesh_radio_send()` blocks until the packet is gone (up to ~10 s on the
longest setting). A second send while one is on air is refused. `send_wait_ms`
is 0 when the 868 MHz duty budget has room, and always 0 on
`MESH_BAND_2_4_GHZ`. Do not transmit on a duty refusal; wait the reported
time and ask again. `mesh_radio_send_preamble()` sends with a custom preamble;
`mesh_radio_listen(ms)` (1–1000 ms) listens for one packet without
continuous receive.

### Task layer: GNSS fix

```c
if (!mesh_gnss_begin())
{
    kode_print("gnss: %s", mesh_error());
}
else
{
    for (;;)
    {
        mesh_status_t st;
        mesh_gnss_fix_t fix;
        if (mesh_status(&st))
        {
            kode_print("gnss: %s, %lu sentences, %lu baud, %u sats",
                       st.gnss_talking ? "talking" : "silent",
                       (unsigned long)st.gnss_sentences,
                       (unsigned long)st.gnss_baud,
                       (unsigned)st.fix.satellites_in_view);
            /* st.fix.valid, latitude_deg, longitude_deg, altitude_m,
               horizontal_dilution, speed_knots, age_ms. */
        }
        if (mesh_gnss_fix(&fix))
        {
            /* Valid fix: use fix.latitude_deg / longitude_deg; do not log
               a person's position unnecessarily. */
        }
        kode_delay(2000U);
    }
}
```

`mesh_gnss_fix(&fix)` returns `true` only for a valid fix and `false` when
the receiver is off, none yet, or argument NULL; `mesh_status()` exposes the
latest fix regardless (`st.fix.valid`, `st.gnss_on`, `st.gnss_talking`,
`st.gnss_baud`, `st.pps_high`). `mesh_gnss_end()` sends the receiver's sleep
command and forgets the fix; `mesh_gnss_reset()` restarts it (losing the fix
until a new one); `mesh_gnss_pps()` reads the 1PPS line. The receiver draws
about 17.5 mA while on. The I2C pair can be lent to the app with
`mesh_i2c_lend(&scl_gpio, &sda_gpio)` and returned with `mesh_i2c_return()`;
the stock GNSS firmware drives SDA push-pull, so sharing that bus deliberately
is risky.

### AO layer: non-blocking Mesh

Use `mesh_sys.h` (include `kode_sys.h` indirectly). Subscribe before or right
after `mesh_sys_begin()`; queue 16 slots is enough for one request in flight
plus a timer, buttons and news (as in the SDK examples). Requests and answers:

| Request | Answer signal | Answer type / fields |
|---|---|---|
| `mesh_sys_radio_begin(me, band, sf, power_x10)` | `MESH_RADIO_BEGIN_RSP_SIG` | `mesh_sys_answer_t { rc, why }` |
| `mesh_sys_radio_configure(me, &cfg)` / `_retune` / `_calibrate` / `_end` | `MESH_RADIO_*_RSP_SIG` | `mesh_sys_answer_t { rc, why }` |
| `mesh_sys_radio_send(me, data, len)` / `_send_preamble` | `MESH_RADIO_SEND_RSP_SIG` / `_SEND_PREAMBLE_RSP_SIG` | `mesh_sys_send_answer_t { rc, why, airtime_ms, wait_ms }` |
| `mesh_sys_radio_cad(me, symbols, fast)` / `_cad_receive` | `MESH_RADIO_CAD_RSP_SIG` / `_CAD_RECEIVE_RSP_SIG` | `mesh_sys_cad_answer_t { rc, why, detected }` |
| `mesh_sys_radio_test(me, mode, ms)` | `MESH_RADIO_TEST_RSP_SIG` | `mesh_sys_answer_t`; lab builds only |
| `mesh_sys_gnss_begin/end/reset(me)` | `MESH_GNSS_*_RSP_SIG` | `mesh_sys_answer_t { rc, why }` |
| `mesh_sys_i2c_lend(me)` | `MESH_I2C_LEND_RSP_SIG` | `mesh_sys_i2c_answer_t { rc, why, scl_gpio, sda_gpio }` |
| `mesh_sys_i2c_return(me)` | `MESH_I2C_RETURN_RSP_SIG` | `mesh_sys_answer_t` |

Commands: `mesh_sys_radio_receive(on)`, `mesh_sys_radio_listen(ms)`,
`mesh_sys_radio_standby()`, `mesh_sys_stop()`, `mesh_sys_radio_antennas_confirm(fitted)`.
Immediates: `mesh_sys_is_present()`, `mesh_sys_status_read(&st)`,
`mesh_sys_radio_read(&pkt)`, `mesh_sys_radio_rssi(&dbm)`,
`mesh_sys_radio_channel_busy(&busy)`, `mesh_sys_radio_send_wait_ms()`,
`mesh_sys_radio_config_default(band, &cfg)`, `mesh_sys_gnss_fix(&fix)`,
`mesh_sys_gnss_pps()`, `mesh_sys_why_text(why)`. News signals:
`MESH_MODULE_FOUND_SIG`, `_MODULE_LOST_SIG`, `_WRONG_MODULE_SIG`,
`_SETTING_LOST_SIG`, `_SETTING_RESTORED_SIG`, `_PACKET_RECEIVED_SIG`,
`_LISTEN_ENDED_SIG`, `_RADIO_FAILED_SIG`, `_TEST_ENDED_SIG`,
`_PREAMBLE_DETECTED_SIG`, `_HEADER_RECEIVED_SIG`, `_HEADER_FAILED_SIG`
(`mesh_sys_news_t { value }`).

```c
/* Inside the AO state switch */
case MESH_MODULE_FOUND_SIG:
    (void)mesh_sys_radio_begin(&me->super, MESH_BAND_SUB_GHZ, 9U,
                               MESH_REGION_SUB_GHZ_DBM_X10);
    return Q_TRAN(&App_setting_up);

case MESH_RADIO_BEGIN_RSP_SIG: {
    mesh_sys_answer_t const *a = Q_EVT_CAST(mesh_sys_answer_t);
    if (KODE_OK == a->rc)
    {
        (void)mesh_sys_radio_receive(true);     /* command, no answer */
    }
    else
    {
        KLOG_W(TAG, "radio: %s", mesh_sys_why_text(a->why));
    }
    return Q_HANDLED();
}

case MESH_PACKET_RECEIVED_SIG:
    while (KODE_OK == mesh_sys_radio_read(&me->packet))
    {
        /* me->packet.length, data, crc_valid, rssi_dbm, snr_db */
    }
    return Q_HANDLED();

case MESH_RADIO_SEND_RSP_SIG: {
    mesh_sys_send_answer_t const *a = Q_EVT_CAST(mesh_sys_send_answer_t);
    if (MESH_WHY_DUTY == a->why)
    {
        /* retry after a->wait_ms; do not send immediately */
    }
    else if (KODE_OK == a->rc)
    {
        KLOG_I(TAG, "airtime %lu ms", (unsigned long)a->airtime_ms);
    }
    return Q_HANDLED();
}
```

`mesh_sys_radio_send()` copies the payload before returning; its answer
arrives when the packet is gone, so a send occupies its door for the airtime.
A 2.4 GHz band uses `MESH_BAND_2_4_GHZ` and J502; the 868 MHz duty wait is 0
there. `mesh_sys_stop()` drops pending setup/send work;
`mesh_sys_radio_standby()` is also a command and has no answer, so use a
send's answer or poll `mesh_sys_status_read().sending/arriving/cad_running/testing`
to confirm silence. In the AO layer `mesh_sys_radio_receive()` is a command;
do not call the blocking task-layer `mesh_radio_receive()` from an AO.

Mesh validation note for v0.1.1: the module was found, radio begun, both
bands received and GNSS NMEA streamed on a module; **transmitting has not
been run on a module with this version**.

## Robotics — AT8833 motors, stepper, servo, outputs, I2C

Add `CONFIG_KODEOS_RADIO=y`; copy the example's sdkconfig (and optionally
`CONFIG_KODEOS_SCREENSHOT=n` for a headless app). The SDK never turns on the
battery's 5 V boost (0.5 A): run moving loads from a USB-C charger (5 V, 3 A).
One micro servo may sit on J402 (SG90 class); its first commanded angle is a
jump because a servo starts limp. The two bridges give two DC motors, or a
bipolar stepper (one coil per bridge), or four switched/PWM outputs; the
outputs share each bridge's ~400 mA limit. Use only the module's own +5 V for
output loads. Nothing moves until the app asks, and every app that can move
something should set a watchdog.

### Task layer: motors and watchdog

```c
#include "kode.h"
#include "robotics.h"

KODE_APP_MANIFEST("Robotics motors", "tools");

void app_main(void)
{
    /* robotics_begin() calls kode_init() itself; makes the owner and J3 supply. */
    if (!robotics_begin())
    {
        kode_print("robotics: %s", robotics_error());
        return;
    }
    (void)robotics_watchdog_set(5000U);      /* all off after 5 s of silence */
    while (!robotics_wait_present(5000U))
    {
        kode_print("no Robotics on J3 yet: %s", robotics_error());
    }

    /* Wait for an explicit user action; nothing moves before this. */
    (void)kode_button_was_pressed("top");
    while (!kode_button_was_pressed("top"))
    {
        (void)robotics_watchdog_set(5000U);
        kode_delay(50U);
    }

    if (robotics_motor_drive(ROBOTICS_MOTOR_A, 60))
    {
        /* A long delay needs feeding: kode_delay alone does not feed it. */
        for (uint32_t t = 0U; t < 3000U; t += 200U)
        {
            (void)robotics_watchdog_set(5000U);
            kode_delay(200U);
        }
        (void)robotics_motor_brake(ROBOTICS_MOTOR_A);
    }
    else
    {
        kode_print("motor: %s", robotics_error());
    }

    (void)robotics_stop();          /* coast motors, coils off, servo limp, watchdog rests */
    (void)robotics_end();
    kode_exit();
}
```

Motor calls return once the owner has taken the request (usually a short
wait for the verdict), not when the ramp finishes. `robotics_motor_drive()`
takes `-100..100`; changing direction ramps down, pauses braked and ramps up
again. `robotics_motor_brake()` stops immediately, `robotics_motor_coast()`
ramps to 0. `robotics_motor_tone(motor, hz, ms)` plays a tone on a winding
while both motors are still (100–10000 Hz, ≤10 s); a drive/brake/stop ends
it. Ramp default 500 ms (`robotics_motor_set_ramp`), decay fast/slow
(`_set_decay`), speed ceiling 1–100 % (`_set_limit`), start kick
(`_set_kick`). `robotics_stop()` is the safety call that stops everything and
puts the watchdog to rest; `robotics_fault_clear()` clears a latched fault
(if the short remains, the next drive trips it again). Faults arrive as
`ROBOTICS_EVENT_FAULT_TRIPPED` / `ROBOTICS_FAULT_TRIPPED_SIG`.

### Task layer: stepper, servo, outputs

```c
/* Stepper: coils on MOTOR A/B; half-step default = 400 half-steps/turn
   for a 1.8-degree motor, max 4000 steps/s. */
static const robotics_stepper_config_t step_cfg = ROBOTICS_STEPPER_DEFAULT;
if (robotics_stepper_begin(&step_cfg))
{
    (void)robotics_stepper_move(400, 1000U);      /* taken; returns before end */
    (void)robotics_stepper_wait(5000U);            /* block until still */
    if (robotics_stepper_run(1200))
    {
        kode_delay(500U);                          /* feed watchdog as needed */
        (void)robotics_stepper_stop();             /* ramp stop */
        (void)robotics_stepper_wait(2000U);
    }
    (void)robotics_stepper_reset_position();
    (void)robotics_stepper_release();              /* coils off, free shaft */
    (void)robotics_stepper_end();                  /* bridge back to motors */
}

/* Servo on J402 (ROBOTICS_SERVO_1): 0..180 degrees or 300..2700 us. */
(void)robotics_servo_set_speed(ROBOTICS_SERVO_1, 90U);
(void)robotics_servo_angle(ROBOTICS_SERVO_1, 90U);
(void)robotics_servo_pulse(ROBOTICS_SERVO_1, 1500U);
(void)robotics_servo_release(ROBOTICS_SERVO_1);   /* limp */

/* Four outputs (ROBOTICS_OUTPUT_1..4): take the bridge from the motors first. */
if (robotics_outputs_begin())
{
    (void)robotics_output_set(ROBOTICS_OUTPUT_1, 50U);
    (void)robotics_output_set(ROBOTICS_OUTPUT_2, 0U);
    (void)robotics_outputs_end();                   /* all off, bridge back */
}
```

While a motor is driven or braked the bridge is not available for the
stepper or outputs; coast/stop first. `robotics_stepper_move(steps, speed)`
and `_move_to(position, speed)` return when taken; wait with
`robotics_stepper_wait(ms)` or the `stepper_done` event/`ROBOTICS_STEPPER_DONE_SIG`.
`_halt()` stops on the step without a ramp; `_release()` turns coils off;
`_get_position()` returns the current step count. The stepper's settings
include `mode` (`ROBOTICS_STEP_HALF`, `_FULL`, `_MICRO`), acceleration, start
speed, `hold_ms` (`ROBOTICS_HOLD_FOREVER` keeps coils on after stop) and
`micro_pct`. `robotics_servo_set_range(servo, us_at_0, us_at_180)` changes
endpoints (300–2700 µs, not equal); `robotics_servo_release()` makes it limp.
Calling `robotics_stop()` also clears the stepper/outputs mode when the
module returns.

### I2C pair and holes on J3

`robotics_i2c_scan()` returns the 7-bit addresses found on the module's pair.
`robotics_i2c_lend(&scl_gpio, &sda_gpio)` makes the pair the app's for a bus
on `robotics_status_t.i2c_port` (booked controller); create the ESP-IDF bus
on that port, delete it before `robotics_i2c_return()`. The module's free
holes are `ROBOTICS_BSP_POSITION_J403_2` and `J404_2..5`; on kode-sdk
v0.1.6 `robotics_header_position(position)` returns the printed IO number
for `kode_pin_*`/`kode_sys_exp_*`.

### AO layer: Robotics without blocking

Use `robotics_sys.h` after `kode_init()`. In the AO initial transition call
`robotics_sys_begin()` (owner starts, supply asked on) and
`robotics_sys_subscribe(&me->super)` to receive the `ROBOTICS_*_SIG` news;
queue `KQP_AO_QUEUE_LEN` (16) is enough for the commands plus a request in
flight, a timer and news. Commands (`robotics_sys_motor_drive`, `_brake`,
`_coast`, `_motor_tone`, `_servo_angle`, `_servo_pulse`, `_servo_release`,
`_output_set`, `_stepper_run/move/move_to/stop/halt/release`,
`_watchdog_set`, `_stop`, `_fault_clear`) return `KODE_OK` when posted;
`KODE_DENIED` means bad argument, no module, wrong bridge, fault, or begin
not run. Requests need an answer:

| Request (`me` first) | Answer signal | Answer type / fields |
|---|---|---|
| `robotics_sys_stepper_begin(me, &cfg or NULL)` | `ROBOTICS_STEPPER_BEGIN_RSP_SIG` | `robotics_sys_answer_t { rc, why }` |
| `robotics_sys_stepper_end(me)` | `ROBOTICS_STEPPER_END_RSP_SIG` | `robotics_sys_answer_t` |
| `robotics_sys_stepper_reset_position(me)` | `ROBOTICS_STEPPER_RESET_POSITION_RSP_SIG` | `robotics_sys_answer_t` |
| `robotics_sys_outputs_begin(me)` / `_outputs_end(me)` | `ROBOTICS_OUTPUTS_BEGIN_RSP_SIG` / `_END_RSP_SIG` | `robotics_sys_answer_t` |
| `robotics_sys_i2c_lend(me)` | `ROBOTICS_I2C_LEND_RSP_SIG` | `robotics_sys_lend_answer_t { rc, why, scl_gpio, sda_gpio }` |
| `robotics_sys_i2c_scan(me)` | `ROBOTICS_I2C_SCAN_RSP_SIG` | `robotics_sys_scan_answer_t { rc, why, count, found[4] }`; helpers `robotics_sys_scan_has/list` |
| `robotics_sys_i2c_return(me)` | `ROBOTICS_I2C_RETURN_RSP_SIG` | `robotics_sys_answer_t` |

Immediates: `robotics_sys_is_present()`, `_status_read(&st)`,
`_stepper_get_position(&pos)`, `_header_position(pos)`, `_why_text(why)`,
`_subscribe(me)` / `_unsubscribe(me)`. News signals:
`ROBOTICS_MODULE_FOUND_SIG`, `_MODULE_LOST_SIG`, `_WRONG_MODULE_SIG`,
`_SETTING_LOST_SIG`, `_SETTING_RESTORED_SIG`, `_FAULT_TRIPPED_SIG`,
`_STEPPER_DONE_SIG`, `_WATCHDOG_EXPIRED_SIG` (`robotics_sys_news_t`).
Answers use `robotics_sys_why_text(a->why)`.

```c
case ROBOTICS_MODULE_FOUND_SIG:
    (void)robotics_sys_watchdog_set(5000U);   /* command */
    /* A user press may now drive; still nothing moves on its own. */
    break;

case ROBOTICS_STEPPER_BEGIN_RSP_SIG: {
    robotics_sys_answer_t const *a = Q_EVT_CAST(robotics_sys_answer_t);
    if (KODE_OK == a->rc)
    {
        (void)robotics_sys_stepper_move(400, 1000U);
    }
    else
    {
        KLOG_W(TAG, "stepper: %s", robotics_sys_why_text(a->why));
    }
    break;
}
case ROBOTICS_STEPPER_DONE_SIG:
    /* move finished; read robotics_sys_stepper_get_position(&pos) */
    break;
```

In an AO the stepper move ends with `ROBOTICS_STEPPER_DONE_SIG` instead of
`robotics_stepper_wait()`; servo/output/motor moves are commands whose
progress is read by `robotics_sys_status_read()`; the watchdog must be fed
with a periodic command/timer (`robotics_sys_watchdog_set()`), and
`robotics_sys_watchdog_set()` does not run in the background. `robotics_sys_stop()`
is available as a command for the app's stop button.

Robotics validation note for v0.1.1: the SDK builds for ESP32-P4 and passes
host tests, but **has not been run on a module yet**. First test with nothing
attached that can be damaged, especially the stepper, the four outputs and
the fault latch.

## F\*CK — C5 Wi-Fi/BLE, nRF 2.4 GHz, CC1101 sub-GHz, GNSS

Add `CONFIG_KODEOS_RADIO=y` and `CONFIG_UART_ISR_IN_IRAM=y`. The module
carries four radios with different jobs: **ESP32-C5** (Wi-Fi 2.4/5 GHz, BLE
and the GNSS relay), **nRF54L15** (2.4 GHz spectrum/sniff/ping/echo),
**CC1101** (sub-GHz 300–348, 387–464, 779–928 MHz) and the GNSS receiver.
`fck_begin()` takes J3 and asks its supply on; `fck_firmware(chip, &fw)` tells
what each chip runs (`fck.h` typed calls require a compatible firmware; check
`fw.compatible`, or use `fck_command()` for the firmware's own lines).
Nothing transmits unless asked. **The SDK does not enforce country limits**:
you choose frequencies, power and air time within local law. For sub-GHz
transmits, use an antenna or 50 Ω load on the right connector and only a
remote you own; rolling codes (KeeLoq, Somfy) are read-only and refused for
transmission. GNSS running takes the module's I2C bus out of reach after
about 0.42 s, so reset/power of the nRF and sub-GHz calls on 315/868/915 MHz
that need that bus fail until `fck_gnss_end()`; Wi-Fi/BLE scans still run and
the GNSS relay continues between their lines.

### Task layer: passive Wi-Fi channel survey and BLE scan

```c
#include "kode.h"
#include "fck.h"

KODE_APP_MANIFEST("F*CK survey", "tools");

static fck_wifi_channel_t s_channels[FCK_WIFI_CHANNEL_2G_MAX];
static fck_ble_device_t   s_devices[FCK_BLE_DEVICE_MAX];

void app_main(void)
{
    kode_init();
    if (!fck_begin())
    {
        kode_print("fck start: %s", fck_error());
        return;
    }
    while (!fck_wait_present(5000U))
    {
        kode_print("no F*CK on J3 yet: %s", fck_error());
    }

    size_t n = 0U;
    if (fck_wifi_channels(FCK_BAND_2G, 200U, s_channels,
                          sizeof(s_channels) / sizeof(s_channels[0]), &n))
    {
        for (size_t i = 0U; i < n; ++i)
        {
            /* counts only; avoid logging names/addresses of others */
            kode_print("ch %u: %lu frames", (unsigned)s_channels[i].channel,
                       (unsigned long)s_channels[i].frames);
        }
    }

    size_t devices = 0U;
    if (fck_ble_scan(5U, s_devices,
                     sizeof(s_devices) / sizeof(s_devices[0]), &devices))
    {
        kode_print("BLE advertisers: %u", (unsigned)devices);
    }

    (void)fck_end();
    kode_exit();
}
```

`fck_wifi_channels()` and `fck_ble_scan()` only listen (`fck_wifi_scan()`
actively sends probe requests and is a separate call: do not use it when the
app should not transmit). Both scans run one after another: the C5 has one
radio. `fck_wifi_scan(band, out, cap, &n)` returns strongest networks
(≤`FCK_WIFI_NETWORK_MAX` 64) and handles `FCK_BAND_2G`, `FCK_BAND_5G`,
`FCK_BAND_ALL`; `fck_wifi_channels()` needs `cap` at least the band's channel
count (`FCK_WIFI_CHANNEL_2G_MAX` = 13, `_5G_MAX` = 25 or `_MAX` = 38) and
`dwell_ms` 20–5000. `fck_ble_scan()` blocks 1–60 s (the first scan has ~2 s
extra to start the C5 BLE stack) and is passive (no scan requests, so names
carried only in scan responses are missing). Use the pure helpers
`fck_ble_manufacturer_data()`, `fck_ble_service_data()`,
`fck_ble_services()` and `fck_ble_appearance()` to decode advertisement
fields without radio access. Large result arrays belong in static/PSRAM, not
on a task stack. `fck_cancel()` ends any long scan/wait/send; `fck_end()`
puts the module down.

### Task layer: nRF 2.4 GHz spectrum and sniffer

```c
static int8_t s_levels[84];                     /* 2400..2483 MHz, 1 MHz steps */
static fck_radio_frame_t s_frames[16];

size_t levels = 0U;
if (fck_radio_spectrum(2400U, 2483U, 200U, 4U,
                       s_levels, sizeof(s_levels) / sizeof(s_levels[0]), &levels))
{
    /* s_levels[i] is the level at 2400 + i MHz;
       FCK_RADIO_QUIET_DBM when nothing was heard. */
}

size_t frames = 0U;
fck_radio_sniff_statistics_t stats;
if (fck_radio_sniff(2440U, 2000U, -90, s_frames,
                    sizeof(s_frames) / sizeof(s_frames[0]), &frames, &stats))
{
    kode_print("nRF 2.4 GHz: %u distinct frames, %lu heard",
               (unsigned)frames, (unsigned long)stats.heard);
}
```

`fck_radio_spectrum(first_mhz, last_mhz, dwell_us, sweeps, dbm, cap, &n)`
listens from 2400 to 2500 MHz (range limits enforced), with 1–1000 sweeps;
`sweeps` and `dwell_us` are passed to the firmware, so copy values from a
working example or the header. `fck_radio_sniff(mhz, ms, rssi_min, out, cap,
&n, &stats)` listens 100–600000 ms, keeps up to `FCK_RADIO_FRAMES_MAX` (48)
distinct frames of ≤40 bytes; `fck_radio_sniff_tune(&cfg)` changes its
reading mode. Both only receive. The nRF also has `fck_radio_ping()` and
`fck_radio_echo_start()/stop()` for two F*CK boards; they **transmit** (up to
8 dBm, 2400–2500 MHz), so call them only on an explicit request.

### Task layer: GNSS

```c
if (fck_gnss_begin())
{
    fck_gnss_fix_t fix;
    if (fck_gnss_read(&fix, 2000U) && fix.valid)
    {
        /* fix.lat, fix.lon (degrees, N/E positive), fix.alt_m,
           fix.sats, fix.hdop, fix.age_ms, UTC fields. */
    }
    (void)fck_gnss_end();       /* receiver in reset, relay off */
}
```

`fck_gnss_read(&fix, 0)` returns the latest fix immediately if one has
arrived (unless receiver off); a nonzero `ms` waits for a newer fix up to
that long. Always check `fix.valid` and `fix.age_ms` (the receiver sends one
fix per second; with no sky view it may report `valid=false`). Keep position
out of logs unless the user asked. `fck_gnss_end()` restores the nRF expander
and sub-GHz antenna legs. `fck_gnss_begin()` is safe to call again; it does
nothing if already running.

### Task layer: CC1101 sub-GHz listen, capture and decode

```c
int16_t dbm = 0;
if (fck_subghz_level(433920000U, FCK_SUBGHZ_NARROW, &dbm))
{
    kode_print("433.92 MHz: %d dBm", (int)dbm);
}

fck_subghz_hit_t hit = {0};
if (fck_subghz_find(3000U, &hit) && hit.found)
{
    static int32_t runs[512];
    size_t nruns = 0U;
    if (fck_subghz_capture(hit.hz, 2000U, runs,
                           sizeof(runs) / sizeof(runs[0]), &nruns))
    {
        static fck_subghz_code_t codes[4];
        size_t ncodes = 0U;
        if (fck_subghz_decode(runs, nruns, codes, 4U, &ncodes) && ncodes > 0U)
        {
            kode_print("remote: protocol %d, %u bits, key 0x%lX",
                       (int)codes[0].proto, (unsigned)codes[0].bits,
                       (unsigned long)codes[0].key);
        }
        /* Rolling codes: fck_subghz_decode_rolling(runs, nruns, ...) reads
           KeeLoq/Somfy, never sends them. */
    }
}
```

`fck_subghz_spectrum(first_hz, step_hz, count, bw, dbm, cap, &n)` surveys a
band; `fck_subghz_find(ms, &hit)` listens up to 60 s over the 38 remote
frequencies (the user must hold the remote pressed while it listens);
`fck_subghz_capture(hz, ms, &runs, cap, &n)` records one press (up to 4097
runs); `fck_subghz_decode()` reads fixed codes EV1527/PT2262/HT12E; rolling
codes use `fck_subghz_decode_rolling()`. Plain-C helpers
`fck_subghz_frequencies()`, `fck_subghz_protocol_info()` and
`fck_subghz_is_rolling()` touch no radio. `fck_subghz_encode()` produces
runs for a fixed code without transmitting. Background listening can be
started with `fck_subghz_listen_start(FCK_SUBGHZ_HOP or hz)`, read with
`fck_subghz_listen_read(after, ms, runs, cap, &n, &heard)`, and stopped with
`fck_subghz_listen_stop()`.

**Transmitting on sub-GHz** is a separate, explicit step: check
`fck_subghz_may_transmit(hz)`, refuse rolling captures (`fck_subghz_is_rolling`),
ensure antenna/load on J501, then call `fck_subghz_send_code(hz, &code,
frames)` for a decoded fixed code or `fck_subghz_send_raw(hz, runs, n,
repeats)` to clone a fixed capture (the SDK refuses rolling-shaped signals
and carrier >3 s; it does not enforce regional duty/air-time rules). For
custom packets, `fck_subghz_packet_receive(hz, &settings, ms, packets, cap,
&got)` and `fck_subghz_packet_send(hz, &settings, bytes, length, repeats)`
share one GFSK/2-FSK modem setting. Only do any of these after a user asks,
and honor local law.

### AO layer: F*CK without blocking

Use `fck_sys.h`. In the AO initial transition subscribe then begin (or begin
then subscribe), and queue 16 slots is enough for a request plus news; a
survey needs `fck_sys.h`'s entry margin (`FCK_SYS_ENTRY_MARGIN` = 3 slots) in
addition. Requests answer with `fck_sys_answer_t { rc, why, count, value,
flags }` on the matching `FCK_*_RSP_SIG`; check `flags &
FCK_SYS_ANSWER_TRUNCATED` for a command reply cut by the lent buffer. All
request buffers marked `out` are **LENT** in the AO struct until the answer;
the `count` says how many items/bytes were written. Entry events:
`FCK_WIFI_SCAN_ENTRY_SIG` (`fck_sys_wifi_entry_t { index, network }`) and
`FCK_BLE_SCAN_ENTRY_SIG` (`fck_sys_ble_entry_t { index, device }`), posted
before the scan's final answer. Copy a device if you need it after that
handler returns.

| Kind | Calls |
|---|---|
| Requests | `fck_sys_wifi_scan(me, band)`, `fck_sys_wifi_channels(me, band, dwell_ms, out, cap)`, `fck_sys_ble_scan(me, seconds)`, `fck_sys_gnss_begin/end(me)`, `fck_sys_radio_spectrum(me, first, last, dwell, sweeps, dbm, cap)`, `_radio_sniff(me, mhz, ms, rssi_min, frames, cap, stats)`, `_radio_ping(me, count, mhz, gap_ms, dbm, stats)`, `_radio_echo_start(me, mhz, dbm)`, `_radio_echo_stop(me, stats)`, `_subghz_level(me, hz, bw, &dbm)`, `_subghz_spectrum(...)`, `_subghz_find(me, ms, &hit)`, `_subghz_capture(me, hz, ms, runs, cap)`, `_subghz_packet_receive(me, hz, &settings, ms, packets, cap)`, and transmitting `_subghz_send_raw`, `_subghz_send_code`, `_subghz_packet_send` (explicit user action only). Chip/firmware requests: `fck_sys_power(me, chip, on)` (`FCK_POWER_RSP_SIG`), `_reset(me, chip)` (`FCK_RESET_RSP_SIG`), `_firmware(me, chip, &fw)` (`FCK_FIRMWARE_RSP_SIG`), `_flash(me, chip, img, n, &rep)` (`FCK_FLASH_RSP_SIG`), `_rescue_probe(me, chip, &out)` (`FCK_RESCUE_PROBE_RSP_SIG`), `_command(me, chip, line, verb, ms, reply, reply_cap)` (`FCK_COMMAND_RSP_SIG`). All answer with `fck_sys_answer_t`; every `_RSP_SIG` is in `fck_sys.h`. |
| Start/end and commands | `fck_sys_begin()` (immediate), `_end()`, `_cancel()`, `_subghz_listen_start(hz)`, `_subghz_listen_stop()`, `_radio_sniff_tune(&cfg)` (all commands). |
| Immediates | `fck_sys_is_present()`, `_status_read(&st)`, `_gnss_read(&fix)` (latest fix, no wait), `_subghz_listen_read(after, runs, cap, &n, &heard)`, `_subghz_listen_hz()`, `_subghz_frequencies()`, `_subghz_may_transmit(hz)`, `_subghz_is_rolling(runs,n)`, `_subghz_air_time_left`, `_subghz_protocol_info`, `_subscribe(me)` / `_unsubscribe(me)`, `fck_why_text(why)`, plus the pure BLE decode helpers. |

News signals: `FCK_MODULE_FOUND_SIG`, `_MODULE_LOST_SIG`, `_WRONG_MODULE_SIG`,
`_SETTING_LOST_SIG`, `_SETTING_RESTORED_SIG`, `_PACKET_RECEIVED_SIG`,
`_SEND_CANCELLED_SIG` (`fck_sys_news_t { value }`). `fck_sys_wifi_scan` is
the Wi-Fi scan request that transmits probe requests; `fck_sys_wifi_channels`
listens only. `fck_sys_ble_scan` is passive; it posts entries and then the
final answer.

```c
/* Inside the AO's initial transition (after kode_init()): */
(void)fck_sys_subscribe(&me->super);
(void)fck_sys_begin();

/* On FCK_MODULE_FOUND_SIG: start a passive 2.4 GHz channel survey. */
(void)fck_sys_wifi_channels(&me->super, FCK_BAND_2G, 200U,
                            me->channels, Q_DIM(me->channels));

/* On FCK_WIFI_CHANNELS_RSP_SIG: parse fck_sys_answer_t { rc, why, count }.
   The SCAN door is free again before this answer, so start the BLE scan here. */
fck_sys_answer_t const *a = Q_EVT_CAST(fck_sys_answer_t);
if (KODE_OK == a->rc)
{
    KLOG_I(TAG, "channels written: %lu", (unsigned long)a->count);
    (void)fck_sys_ble_scan(&me->super, 5U);
}

/* On FCK_BLE_SCAN_ENTRY_SIG: read fck_sys_ble_entry_t { index, device };
   entries are valid only during this handler. On FCK_BLE_SCAN_RSP_SIG the
   answer's count is devices found and value is entries lost. */
```

The same request/answer pattern applies to all F*CK requests; keep each
lent buffer in the AO struct, not on the state handler's stack. For a passive
sub-GHz background listener use the commands `fck_sys_subghz_listen_start()`
and `fck_sys_subghz_listen_stop()`; check `fck_sys_gnss_read(&fix)` in a
periodic timer after `fck_sys_gnss_begin(me)` was accepted. `fck_sys_cancel()`
cuts a send/listen/scan request; a cut send also posts
`FCK_SEND_CANCELLED_SIG`.

F\*CK caveats: typed calls depend on the module's shipped firmware being
compatible (`fck_firmware()` / `fck_status()`); use `fck_command()` only as
the documented escape hatch for that firmware's own words. The module is
recognised upright. The release notes for v0.2.3 fix each band going through
the leg the schematic labels; still check antennas and local radio rules
before any transmit.

# Troubleshooting

Source: gotchas sections of [build setup](https://docs.kode.diy/build/setup), [device/*](official.md),
[sdk/*](official.md), [internals/apps-and-examples](https://docs.kode.diy/internals/apps-and-examples).

Work from the first error, not the last. The log's first lines — the four-line
boot banner — say which image booted, the SDK version and why it reset.

## Exact strings

Search the log or `kode_error()` for these.

| String | Means | First move |
|---|---|---|
| `undefined reference to '…'` | a component is not linked | add it to `idf_component.yml` + `REQUIRES`, or enable its Kconfig |
| `The SDK could not be fetched` | GitHub or the version tag failed | check the first error; use a published tag |
| `this firmware has no…` | a feature is off in this build | enable its `CONFIG_KODEOS_*` / `CONFIG_KODE_*`, delete `sdkconfig`, rebuild |
| `radio is busy` | the C5 is scanning/joining/installing | wait a few seconds, retry |
| `audio is busy: the microphone is open` | a mic reader or recording holds the codec | close it, or stop playback/recording |
| `audio is busy` | playback/recording in the background | stop it first |
| `pin N is lent to …` | a module or bus holds the pin | end the bus / release the module |
| `pin N is listened to` | a `pin_<n>_changed` listener owns it | remove the listener or use another pin |
| `the folder above does not exist` | a write does not create folders | `kode_file_create_folder()` |
| `the volume is not there or the call failed` | card missing/unmounted | insert a FAT32 card before opening the app |
| `no NFC tag` / `no tag in the window` | nothing on the antenna | hold it near the top edge |
| `this card's data cannot be read (Mifare Classic)` | only the UID is readable | use an NTAG Type 2 / Type 4 |
| `the C5 would not switch J3's supply` | link/rail failure | check `KODEOS_RADIO`, retry |
| `J3's supply did not switch within 300 s` | the C5 was busy | wait; a Wi-Fi sweep can take ~90 s |
| `not_built` | the Kconfig option is absent | enable it, delete `sdkconfig`, rebuild |
| `the rest did not end: <part>: out of events` | an owner's queue was full | retry after `kode_rest_end()` |
| `setting '<key>' could not be kept: … full` | the 16 KiB apps' NVS share is full | delete keys or store less |
| `the renderer did not stop drawing` | `kscreen_park()` was not answered | route `DISPLAY_PARK_SIG` to `kscreen_park()` |
| `watch: <ao> step <ms> ms` | an AO step ran long | move the wait to a worker |
| `assert failed: xQueueGenericSend` | a post before `kode_init()`/queue exists | call `kode_init()` first; start AOs after |
| `critical battery: notice up` | the cell is critical | plug the cable |

## Build

| Symptom | Cause | Fix |
|---|---|---|
| `Cannot find source file` naming `main/app_ao.c` | file deleted, still listed | leave only `"app_main.c"` in `SRCS` |
| `undefined reference to 'kode_screen_new'` | `kode_screen` missing | add `kodediy/kode_screen` in `main/idf_component.yml` and `kode_screen` in `REQUIRES` |
| `undefined reference to 'kode_nfc_read_id'` | NFC off | add `CONFIG_KODEOS_NFC=y`, delete `sdkconfig`, rebuild |
| `undefined reference to 'kode_jpeg_encode'` | JPEG codec off | add `CONFIG_KODE_JPEG=y`, delete `sdkconfig`, rebuild |
| `undefined reference to 'kui_kody_create'` | Lottie not built | add `CONFIG_LV_USE_THORVG=y`, `CONFIG_LV_USE_THORVG_INTERNAL=y`, `CONFIG_LV_USE_LOTTIE=y` |
| `#error "kscreen's frame object is written against LVGL 9.6..."` | another LVGL version | use the LVGL that `kodediy/kscreen` pins; do not add your own LVGL |
| `The SDK could not be fetched` | GitHub unreachable, or bad `version:` tag | check the first error above; use a published tag; retry network |
| `does not support target "esp32"` | VS Code never set the target | **ESP-IDF: Set Espressif Device Target** → `esp32p4` |
| `command not found: idf.py` | shell not activated | `. ~/.espressif/tools/activate_idf_v6.1.1.sh` |
| Changed `sdkconfig.defaults`, nothing changed | cached `sdkconfig` wins | delete `sdkconfig`, rebuild |
| Build fails inside `managed_components/` after a pin change | cached deps | delete `sdkconfig` **and** `dependencies.lock` |
| New Kconfig option seems ignored | CMake did not reconfigure | `idf.py reconfigure`, then `grep CONFIG_X sdkconfig` |
| Problems tab shows `stdbool.h not found` / `NULL undeclared`, build passes | editor analyzer | ignore |
| App hangs at boot with no message | flash/PSRAM fact copied into `sdkconfig.defaults` | remove it; board facts come from kbsp |
| `CMake Error` during the first fetch, then build continues | the bootstrap configures twice | leave it alone |

## Flash and boot

| Symptom | Cause | Fix |
|---|---|---|
| No serial port appears | charge-only cable | use a data USB-C cable |
| `could not open port` | another `idf.py monitor` holds it | close the other monitor |
| Flash seems stuck | do **not** erase-flash | unplug/replug, relist ports; port name may change |
| App restarts on Back | cable-flashed apps boot themselves | Back + D-pad left, 2 s, release |
| KodeOS/apps gone from screen | project was not from Kode's template and overwrote KodeOS | reinstall KodeOS (erases device) |
| KodeOS boot loops after app | something posted to an AO before `kode_init()` returned | call `kode_init()` first |
| App not in Apps list / loose row at root | no manifest, or category typo | declare `KODE_APP_MANIFEST` once; use a valid category |
| `assert failed: xQueueGenericSend` | post before queue exists | `kode_init()` first; start AOs after it |
| App runs old SDK after an SDK change | app is a whole firmware | rebuild and reinstall the app |

## Display

| Symptom | Cause | Fix |
|---|---|---|
| Black screen | nothing drawn; brightness 0; panel not powered | call `kode_screen_new()` + draw, or set brightness; keep TCA6408A P7 alone |
| No touches | app neither draws nor sets brightness | draw once at start; the panel stays off otherwise |
| First touch missing | touch controller starts on first `kode_touch_read()` | poll in a loop |
| Flicker | whole canvas cleared then redrawn every frame | draw over; clear only changed regions |
| Text invisible | wrong `kui` face (digits-only) | use Outfit faces for words |
| Screen frozen after a frame | AO state handled the tick without `kscreen_tick()` | call it, or `Q_SUPER()` to the state that does |
| Sheared/striped screen | `lv_display_set_rotation()` used | use `kscreen_set_rotation()` |
| Widgets don't appear after a present | LVGL not showing while present holds the glass | `kscreen_present_end()` first |
| Content hidden in corners | R114 cover glass | use `kui_glass_inset()` / keep rows y 53–448 |
| Red `kode.screen` line about 29/48 px faces | known SDK notice | ignore |

## Active Objects

| Symptom | Cause | Fix |
|---|---|---|
| AO stops answering | a blocking `kode_*` call in a handler | move to worker or use `kode_sys_*` |
| Board resets, assert names a queue | queue too short for a burst | raise `KQP_AO_QUEUE_LEN` or subscribe less |
| `watch: <ao> step <ms> ms` | handler ran >1 s | cut the work into steps; move waits to a worker |
| Crash in a worker job | job touched flash/NVS with a PSRAM stack | remove `kode_setting_*`, `kode_sys_nvs_get()`, flash calls |
| Old job result applied | done events out of order | compare `seq` |
| Job reads garbage | argument was a stack local | keep it in the AO struct/static until done |
| Two owners at boot | an AO claimed an SDK device | ask the owner; claim only J3 resources |
| Crash starting a second renderer | `KODE_PRIO_USER_GUI` taken | one kscreen per image |
| Assert says "AO" instead of a name | no `TASK_NAME_ATTR` | set it before `QACTIVE_START` |

## Calls refused

| Symptom | Cause | Fix |
|---|---|---|
| `this firmware has no…` | feature not built | enable its Kconfig line, delete `sdkconfig`, rebuild |
| `radio is busy` on scan | C5 doing a scan/join/install/rest | wait a few seconds, retry |
| `audio is busy` | speaker playing or recording running | stop background playback/recording first |
| `pin N is lent to …` | module or bus holds the pin | end the bus/release; one user per pin |
| `pin 1` … `pin 14` refused or drives nothing | v0.1.6 takes **IO8–IO21**, not 1–14 | use the IO number printed on the case (v0.1.5 and the docs use 1–14) |
| `KODE_EXISTS` on the first J3 call | header already claimed this boot | don't retry; restart the app |
| `J3's supply cannot be switched` | firmware has no radio | `CONFIG_KODEOS_RADIO=y` |
| `3v3` call slow/timeout | C5 scanning Wi-Fi / joining saved networks | wait; up to 300 s in the worst case |
| `the folder above does not exist` | write does not create folders | `kode_file_create_folder()` first |
| a whole-file write refuses the path | v0.1.6 write path ≤86 chars (87 with NUL) | shorten it or use a read/append path (≤90) |
| `sd/` write fails right after radio change | card unmounted briefly | retry |
| `the battery gauge does not answer` | running without a battery | gauge needs the cell; voltage still reads |
| `the volume not there` | card missing/exFAT | FAT32 card, inserted before the app opens |
| `NFC no tag` repeatedly | tag in the middle of the back | move it to the top edge over the coil |
| `NFC` fails while emulating | one reader only | `kode_nfc_emulate_stop()` first |
| NFC text/write refused as too long | v0.1.6 allows 255 B, v0.1.5 only 95 B | check the SDK tag and `KODE_NFC_TAG_DATA_MAX` |
| `kode_nfc_read` fails on Mifare Classic | data not readable | only the UID is available |
| IR fails "no infrared" | radio off | `CONFIG_KODEOS_RADIO=y` |
| IR receives its own frame | echo window | wait 120 ms; use another remote to test |
| `invalid argument` after a big request | limit exceeded | check the constant in `kode.h` |

## Power, sound, LED

| Symptom | Cause | Fix |
|---|---|---|
| No sound, calls return true | amp comes on ~1.5 s after start with radio off | wait before the first sound |
| Tone pitch differs | `kode_audio_tone()` snaps to 8 bins | synthesize samples for exact pitch |
| WAV refused | not 48 kHz/16-bit/mono | convert it |
| Mic first reading high | codec pop on start | ignore the first window |
| LED dim in daylight | 5 mA/channel default | `kode_led_set_max_current(24)` in v0.1.6, or gamma-correct |
| mic read returns `KODE_NO_RESOURCES` | the reader fell 5 s behind | read more often; `KODE_SYS_AUDIO_MIC_FRAMES` |
| LED pulses orange by itself | KodeOS is installing an app | wait |
| `power_off` does nothing | USB plugged, or `CONFIG_KODE_LOWPOWER` off | unplug; enable option |
| Charge current resets | not stored | set on each boot |
| 5 V J3 refuses | USB present or cell <3.6 V | unplug USB / charge |
| Board off with battery below ~3.3 V | protection cut-off | plug USB-C to charge |

## Gate checklist before shipping

1. Builds clean, no warnings introduced.
2. Runs from a cold boot, and after every reset.
3. Back + Left returns to KodeOS; Back hold does too.
4. Touch targets respond only to taps; corners clear.
5. Radio/peripheral config matches features actually used.
6. Works with no SD card / no Wi-Fi / no module, or says why.
7. `ram_budget.txt` updated; `check_ram.sh` passes.
8. Screenshots are 410 × 502; icon is square and opaque.
9. README and `store.md` describe what it really does.
10. No secrets, no `erase-flash`, no direct flash writes.

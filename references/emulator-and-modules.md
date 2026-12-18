# Emulator and module SDKs

Source: <https://github.com/kodediy/kode-emu>, the module SDK repositories, and
<https://github.com/kodediy/kode-apps/blob/develop/RULES.md>. Reviewed
2026-12-17.

## kode-emu — run the Dot without the board

[kode-emu](https://github.com/kodediy/kode-emu) boots the real firmware
(kodeOS or any kode-sdk app) in Espressif's ESP32-P4 emulator and opens the Dot
in a window. **A binary built for the board runs unchanged**; there is one
build.

- [v0.5.0](https://github.com/kodediy/kode-emu/releases/tag/v0.5.0)
  (2026-12-16) uses esp-emu 1.6.0. Running a project boots the official
  KodeOS release and installs the app. A reset returns to the launcher.
  The emulator accepts J3 IO names and supports changing virtual parts and
  microSD while running. See the [versioned guide](https://github.com/kodediy/kode-emu/blob/v0.5.0/docs/GUIDE.md).
- Install ESP-IDF v6.1 in `~/.espressif` and stable Rust. First launch installs
  esp-emu and builds `kode_slave_c5`. Chrome or Edge provides a dedicated
  window. The default browser works as a fallback. Linux also needs `mtools`.
- Developed for **macOS on Apple silicon**. This skill was also exercised
  on Linux x86_64 with kode-emu v0.5.0, esp-emu 1.6.0 and KodeOS v0.1.6.
  Build P4 apps with ESP-IDF 6.1.1. The separate kode_slave_c5 v0.1.4
  build used ESP-IDF 6.1 because 6.1.1 changed the Key Manager API.
  Run reviews sequentially on small machines. App startup has a separate
  60 s deadline even if the scenario allows more time.
- Needs no Kode Dot, no USB cable, no account.

Commands:

```bash
kode-emu run <project>                  # build, boot, open the window
kode-emu run --no-open <project>        # no window; serves the page
kode-emu install <project>              # build and install into a running kodeOS
kode-emu build <project>                # build only; prints out/<app>.bin
kode-emu review <app>.bin --kodeos <KodeOS> --out review/
kode-emu run --sdk <kode-sdk> <example> # an SDK example against a local SDK
```

`kode-emu review` is the headless path for CI: it boots kodeOS from a fresh
flash, installs the app, runs a JSON scenario (buttons, taps, console lines,
screenshots), checks that kodeOS returns and that no crash/forbidden log line
appeared, and writes `verdict.json` + PNGs. Exit 0 covers the configured checks only.
Use [the functional checks](../ci/README.md) to assess the app itself.

### Reproducing a C5 handoff failure

With the versions above, KodeOS joined the virtual network and parked the
C5. After switching firmware, both BLE Scan and IR Send could fail with
`Failed to get ESP_Hosted slave transport up` and `no CP_INIT from the C5`.
Check the log **between the app boot and the next reset**. The pre-install
`BLE up` belongs to KodeOS. A longer wait after tapping Scan did not repair
the link. The root cause and behavior on hardware remain unconfirmed.

For comparison only, make a standalone image in the built app directory
and launch it with the same C5 firmware. These offsets are for the v0.1.6
P4 template. Use the resulting image only with the emulator.

```bash
python -m esptool --chip esp32p4 merge-bin -o standalone.bin \
  0x2000 build/bootloader/bootloader.bin \
  0x8000 build/partition_table/partition-table.bin 0x20000 build/app_ble.bin
kode-emu run --firmware standalone.bin --elf build/app_ble.elf --no-internet
```

Tap Scan twice. A completed scan reports `kdrv.ble scan: N device(s)`.
Zero devices confirms completion only. Test discovery with a known advertiser.
Direct boot bypasses installation and the return to KodeOS. Keep the SDK
radio settings unchanged while comparing both paths.


What it models (v0.5.0): P4 + 32 MB flash/PSRAM, screen 410×502, touch, six
buttons, LED, haptics, charger/gauge, speaker + mic, IMU/magnetometer, microSD,
Wi-Fi (`kode-emu` open network), BLE (virtual phone), NFC Type 2 (read only), 125 kHz RFID,
IR, USB-OTG, and some J3 virtual parts. The 32 kHz crystal
and light sleep are not modeled. Verify timing and sensor accuracy on hardware.

Use it when:

- There is no board on the desk, or the board is on another machine.
- You iterate on UI/touch without flashing every time.
- You want a repeatable review of a `.bin` before publishing.

Do not use it as the only validation. Final checks need a real Dot: radio
timing, power, audio, NFC antenna placement, J3 modules, and the feel of the
screen.

## Module SDKs

The modules plug into J3 and have their own SDKs. Each sits **next to**
kode-sdk: an app pins `kodediy/kode` once, plus one module component. The
module SDKs reviewed here work with kode **v0.1.6** (the app's pin, not the
module's).

| Module | Repository | Components | Latest tag | State |
|---|---|---|---|---|
| Camera | `kodediy/kode-camera-sdk` | `camera`, `camera_sys` | **v0.1.2** | lends J3 by IO on kode v0.1.6; some examples/video/audio offset not yet run on a module |
| Mesh | `kodediy/kode-mesh-sdk` | `mesh`, `mesh_sys` | **v0.1.1** | lends J3 by IO on kode v0.1.6; listen ends with its packet; RX + GNSS run, **TX not yet** |
| Robotics | `kodediy/kode-robotics-sdk` | `robotics`, `robotics_sys` | **v0.1.1** | lends J3 by IO on kode v0.1.6; builds and host-tests; **not run on a module yet** |
| F\*CK | `kodediy/kode-fck-sdk` | `fck`, `fck_sys` | **v0.2.3** | v0.2.3 sends each band through the leg the schematic labels; also J3-by-IO under kode v0.1.6 |
| Maker | — | — | — | no SDK: it is the J3 GPIOs, use `kode_pin_*` with IO8–IO21 (v0.1.6) |

The two components per module are the same split as kode-sdk:

- `camera.h` / `mesh.h` / `robotics.h` / `fck.h`: **blocking** calls for
  `app_main()` and tasks.
- `camera_sys.h` / ...: **non-blocking** commands and requests for an app's own
  Active Object.
- The module belongs to one SDK Active Object (e.g. `AO_Camera`). Never touch
  its chips or pins directly.

### Dependency snippet

```yaml
# main/idf_component.yml
dependencies:
  kodediy/kode:
    git: https://github.com/kodediy/kode-sdk.git
    path: components/kode
    version: v0.1.6
  kodediy/camera:                    # or camera_sys for the AO layer
    git: https://github.com/kodediy/kode-camera-sdk.git
    path: components/camera
    version: v0.1.2
```

```cmake
# main/CMakeLists.txt
idf_component_register(SRCS "app_main.c" INCLUDE_DIRS "."
                       REQUIRES kode camera)
```

Module apps need `CONFIG_KODEOS_RADIO=y` (the C5 switches J3's supply and the
SD card), plus the module's own Kconfig lines from its README. Copy a complete
template from `assets/app_camera/`, `assets/app_mesh/`, `assets/app_robotics/`
or `assets/app_fck/`, or copy `CMakeLists.txt` and `sdkconfig.defaults` from
the module SDK's example.

### Minimal shape

These snippets only show the common start/end shape. Full task-layer and AO
recipes are in `references/module-recipes.md`; complete templates are
`assets/app_camera/`, `assets/app_mesh/`, `assets/app_robotics/` and
`assets/app_fck/`.

```c
#include "kode.h"
#include "camera.h"          /* or mesh.h, robotics.h, fck.h */

KODE_APP_MANIFEST("My module app", "tools");

void app_main(void)
{
    kode_init();
    camera_begin();                       /* takes J3, looks for the module */
    if (camera_wait_present(3000)) {
        camera_photo_save("/sdcard/photo.jpg", 90);
    } else {
        kode_print("no camera: %s", camera_error());
    }
    camera_end();
    kode_exit();
}
```

Naming per module: `mesh_begin/wait_present/status/error`,
`robotics_begin/wait_present/motor_drive/stepper_move/servo_angle`,
`fck_begin/wait_present/firmware/wifi_scan/subghz_spectrum/gnss_read`.

## Catalog treatment

Catalog rule **B1** allows a module SDK as the one exception to the
`kode-sdk`-only rule: its dependencies come from its own repository, with the
same `path` form, no `override_path`, all at one published tag. The list is
`tools/module_sdks.txt` in `kode-apps`.

## Practical advice

1. Build the app first with `kode-emu` if you have a Mac; use the real board
   for the final pass.
2. Pin module SDKs exactly; do not mix a module's develop branch with a
   released kode-sdk.
3. Robotics is the least validated (not run on hardware yet): test with nothing
   attached that could be damaged, especially the stepper, the four outputs and
   the fault latch.
4. Mesh transmits only when the app asks, and 868 MHz is a European band:
   check local rules before transmitting.
5. Camera module apps need the OV5640 Kconfig lines and the radio on.

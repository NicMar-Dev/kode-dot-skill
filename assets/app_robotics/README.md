# app_robotics

A complete, buildable Kode Dot app for the **Robotics module** (AT8833 dual
H-bridge, servo connector and switched outputs) on J3, using the task layer
`robotics.h` from kode-robotics-sdk v0.1.1.

- safe motor demo: only **MOTOR A** is used, and nothing moves at start-up;
- boots with `robotics_begin()`, sets a 5 s watchdog and waits for the module;
- press **top** to drive motor A at 50 % for 2 s; the watchdog is fed every
  200 ms during the drive, and the motor coasts at the end;
- pressing **top** again during the drive stops early; pressing it afterward
  runs the demo again;
- no stepper, servo or switched-output calls are made;
- failures are logged with `robotics_error()`;
- **bottom (Back)** calls `robotics_stop()` and `robotics_end()` and returns
  to kodeOS; holding **bottom** goes home through kodeOS.

## Wiring and safety

- Plug the Robotics module into J3 with the Dot switched off; it works either
  way up.
- Connect one small DC motor to **MOTOR A**. Leave MOTOR B, J402 (servo) and
  the four outputs disconnected for this demo.
- Run the Dot from a USB-C charger (5 V, 3 A) when a motor is attached: the
  SDK never enables the battery's 5 V boost (0.5 A), and the bridge limits
  each channel to about 400 mA.
- Keep the motor off the table or hold the load down: a stalled 100 % motor
  can move itself.
- **Faults latch.** If nFAULT trips (over-current or over-temperature),
  motion calls fail until `robotics_fault_clear()`; this demo leaves the
  fault latched and logs the error.
- J3's 3.3 V supply is switched by the Dot's C5 over the radio link, so
  `CONFIG_KODEOS_RADIO=y` is set. Wi-Fi/net/channel are off, and
  `CONFIG_KODEOS_SCREENSHOT=n` skips the headless panel's shadow copy.

## Build and flash

Requires ESP-IDF 6.1 and internet access on the first build to fetch kode-sdk,
the Robotics SDK and kbsp's board settings (the first configure fetches them
and configures twice).

```bash
idf.py build
# image: build/app_robotics.bin
idf.py -p /dev/cu.usbmodem* flash monitor
```

## Buttons

| Button | Action |
|---|---|
| top | Drive motor A at 50 % for 2 s, then coast; press again to stop early |
| bottom (short) | `robotics_stop()`, `robotics_end()` then `kode_exit()` |
| bottom (hold) | kodeOS returns home |

## Files

| File | What it does |
|---|---|
| `main/app_main.c` | manifest, watchdog, button loop, safe motor A drive, clean end |
| `main/idf_component.yml` | pins `kodediy/kode` v0.1.6 and `kodediy/robotics` v0.1.1 |
| `main/CMakeLists.txt` | `REQUIRES kode robotics` |
| `sdkconfig.defaults` | app role, console, radio on, Wi-Fi/net off, screenshot off |
| `appdata/app.json` | catalog colour and description |

## Validation caveat

Robotics SDK v0.1.1 builds for ESP32-P4 and passes its host tests, but it
**has not been run on a module yet**. First test with nothing attached that
could be damaged, especially the stepper, the four outputs and the fault
latch. This template was checked against the v0.1.1 headers and built for ESP32-P4
with ESP-IDF 6.1.1 in CI. Hardware testing remains pending.

## References

- `references/module-recipes.md` — Robotics task-layer calls, wiring and safety notes
- `references/project-setup.md` — ESP-IDF setup, build and flash
- `references/versions.md` — module SDK tags and kode-sdk v0.1.6
- `references/emulator-and-modules.md` — emulator and catalog module rules
- `references/publishing.md` — adding icon, screenshots and catalog metadata

# app_imu

A complete, buildable Kode Dot app that reads the QMI8658A twice a second and
shows it with the simple screen:

- acceleration on X, Y and Z in g;
- rotation on X, Y and Z in degrees per second;
- the chip temperature;
- a status line, green LED while the reads work, red when one fails.

It tests `isnan()` because a failed `kode_imu_read()` returns `NAN`, not zero.

## Build

```bash
idf.py build
# image: build/app_imu.bin
```

Flash with the Kode Dot on a data USB-C cable:

```bash
idf.py -p /dev/cu.usbmodem* flash monitor
```

Or run it in the emulator:

```bash
kode-emu run .
```

## Files

| File | What it does |
|---|---|
| `main/app_main.c` | the screen, the sample loop and the NAN check |
| `main/idf_component.yml` | `kodediy/kode` + `kodediy/kode_screen` at v0.1.6 |
| `main/CMakeLists.txt` | `REQUIRES kode kode_screen` |
| `sdkconfig.defaults` | app role, console, radio off |
| `appdata/app.json` | catalog colour and description |

## Notes

- The axes are the chip's: screen facing you, x left, y down, z out.
- The IMU sleeps after 2 s without a read; waking takes about 200 ms.
- A failed read does not stop the app; it keeps the last good values and says
  why in the status line.
- For a heading, calibrate the compass with `kode_mag_calibrate()` first
  (60 s in v0.1.6), then call `kode_mag_heading()`.

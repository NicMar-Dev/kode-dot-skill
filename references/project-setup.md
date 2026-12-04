# Project setup, build and flash

Source: <https://docs.kode.diy/build/setup>, `/build/first-build`, `/build/flash`,
`/internals/apps-and-examples`.

## Requirements

- macOS, Linux or Windows, with internet access for the first build.
- **ESP-IDF v6.1** or a later 6.1 release (v6.1.1 seen in the docs).
- Git. The SDK and template are public on GitHub: no account, no key.
- Python 3.10–3.14 on macOS/Linux (the installer provides what it needs on Windows).

## Install ESP-IDF

**With VS Code** (simplest, and it can build/flash later):

1. Install VS Code and Espressif's **ESP-IDF** extension.
2. Command palette (`Ctrl/Cmd+Shift+P`) → **ESP-IDF: Open ESP-IDF Installation Manager**.
3. **Start Installation** → **Start Easy Installation** → confirm → wait.
   If asked **Keep the downloaded package?**, **Delete** is fine (>2 GB).

If the installer stops at **Python Not Configured**, install Python 3.14 from
python.org and press **Try Again**.

**Without VS Code**, follow Espressif's ESP-IDF v6.1 guide for the platform;
it leads to the same installer.

### macOS (Apple Silicon) — exact dependency list

Espressif's v6.1 macOS prerequisites, before EIM:

```bash
xcode-select --install          # if the Command Line Tools are missing
brew install libgcrypt glib pixman sdl2 libslirp dfu-util cmake python
brew tap espressif/eim
brew install --cask eim-gui     # or: brew install eim
```

Then install ESP-IDF **6.1.x** with EIM (GUI **Easy Installation**, or
`eim install`). Verify with `idf.py --version`.

For `kode-emu` (running apps without the board) also install:

```bash
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh
source "$HOME/.cargo/env"
# Chrome or Microsoft Edge must be installed for the window
git clone https://github.com/kodediy/kode-emu.git
cd kode-emu && cargo build --release
ln -sf "$PWD/target/release/kode-emu" ~/.local/bin/kode-emu
```

`kode-emu` looks for ESP-IDF in `~/.espressif`; activate the version first if
needed. It is made for Apple Silicon; on Intel it may not work.

### Activate the toolchain

macOS/Linux:

```bash
. ~/.espressif/tools/activate_idf_v6.1.1.sh
```

The file name carries the installed version; list alternatives with
`ls ~/.espressif/tools`. The command affects only that terminal.

Windows: open the `IDF_v6.1.1_Powershell` shortcut the installer leaves on the
desktop.

Check:

```bash
idf.py --version
# ESP-IDF v6.1.1
```

An older 6.0 answer means the wrong version is active; install 6.1 and reopen.

## Create the project

```bash
cd ~/Desktop                     # or wherever
git clone https://github.com/kodediy/kode-app-template my_app
cd my_app
```

Open the folder in VS Code. If prompted, **Yes, I trust the authors**;
`compile_commands.json is missing` is normal before the first configure.

To keep it in your own GitHub repo, use the template's **Use this template**
button and clone your copy instead.

### File map

| File | Role |
|---|---|
| `CMakeLists.txt` | Project name, target, board settings bootstrap, `PROJECT_VER` |
| `main/app_main.c` | Entry point; manifest; `kode_init()`, start the AO |
| `main/app_ao.c/.h` | Template Active Object with a worker (delete for a plain app) |
| `main/CMakeLists.txt` | `SRCS`, `REQUIRES` |
| `main/idf_component.yml` | SDK pin (and optional `kode_screen` / `kscreen`) |
| `sdkconfig.defaults` | The app's own settings only |
| `appdata/app.json` | Catalog colour, description, icon |
| `appdata/icon.png` | Catalog icon, square, 512–4096 px |
| `appdata/screenshots/` | 1–4 PNGs, exactly 410 × 502 |
| `ram_budget.txt` | Internal-RAM budget used by `tools/check_ram.sh` |
| `README.app.md` | Catalog README template |
| `build/<name>.bin` | Built image (after build) |

### Name the project

In the **root** `CMakeLists.txt`, the last line:

```cmake
project(my_app)     →     project(my_app_name)
```

Rules: 1–31 characters from `a-z`, `0-9`, `_`; unique per board; never
`kodeos` or `c5_slave`. It is the launcher's internal identity and the image
name. The user-visible name comes from `KODE_APP_MANIFEST` (≤31 chars, spaces
allowed) and does not need to match.

The template also sets `PROJECT_VER "00.00.01"`; raise it for every published
version.

## Dependencies

One pin brings the whole SDK: `kode_sys`, `kaos`, `kqp`, `khal`, `kdrv`,
`klog`, `kbsp` and vendored QP/C arrive at the same tag through each
component's manifest.

```yaml
# main/idf_component.yml
dependencies:
  kodediy/kode:
    git: https://github.com/kodediy/kode-sdk.git
    path: components/kode
    version: v0.1.6
```

Add only what the app uses, at the **same** tag:

```yaml
  kodediy/kode_screen:        # simple screen/canvas/widget calls
    git: https://github.com/kodediy/kode-sdk.git
    path: components/kode_screen
    version: v0.1.6
  kodediy/kscreen:            # LVGL + kui from an AO
    git: https://github.com/kodediy/kode-sdk.git
    path: components/kscreen
    version: v0.1.6
```

Check the latest release before pinning:
`https://api.github.com/repos/kodediy/kode-sdk/releases/latest`.
At the time of this skill, the newest release is **v0.1.6** (3 Dec 2026) and
the catalog's B1 accepts the newest release **or the one before it**. The
upstream `kode-app-template` still pins v0.1.5; change that line to v0.1.6 if
you want the newest, or keep v0.1.5 (both pass B1). The `docs.kode.diy` pages
also still show v0.1.5 in their snippets; the repository is ahead of them.

### Transitive dependency graph (v0.1.6)

`kodediy/kode` does **not** bring the screen stack. The manifests resolve:

```text
kodediy/kode 0.1.6
├── kode_sys 0.1.6 → kdefs, kaos, kqp, klog, khal, kdrv, kbsp
├── kdrv 0.1.6
│   ├── esp_lcd_co5300 2.2.0
│   ├── esp_hosted 2.12.9
│   ├── esp_wifi_remote 1.6.5
│   ├── esp_codec_dev 1.5.10
│   └── mqtt 1.1.0
└── khal 0.1.6
    └── esp_tinyusb 2.2.0   (only with CONFIG_KHAL_CONSOLE_DOCK)

kodediy/kode_screen 0.1.6
├── kode 0.1.6
├── kscreen 0.1.6 → kode_sys, kui, kdrv, khal, kbsp
└── kui 0.1.6
    ├── lvgl/lvgl 9.6.0~1
    └── espressif/cjson ^1.7.19
```

Consequences:

- `kode_screen` **does** compile LVGL and kui into the image, even though the
  app only calls `kode_*`. Use it for simple UIs, not for headless apps.
- `kdrv` pins the radio and audio components unconditionally, so a radio-off
  app still downloads them. They are not linked when their config is off, but
  the download and disk cost remains.
- v0.1.6 carries **kode_c5 v0.1.4** and works with 0.1.4 or later. `esp_hosted`
  2.12.9 must match the C5 firmware already flashed at the factory; do not bump
  it independently.
- The SDK's `c5/` submodule (kode_slave_c5) is fetched by the component
  manager but is not compiled into the app; the C5 ships programmed.
- QP/C is vendored as `components/qpc`; there is no external QP download.

## Build

### VS Code

First time only:

1. **ESP-IDF: Select Current ESP-IDF Version** → the 6.1 install.
2. **ESP-IDF: Set Espressif Device Target** → `esp32p4` (in **Default
   Boards**, not the debugger entry) → possibly **ESP32-P4 chip (via builtin
   USB-JTAG)** → wait for `Target ESP32P4 Set Successfully.`

Then **ESP-IDF: Build Your Project**. Ends with:

```text
Project build complete. To flash, run:
...
```

### Terminal

```bash
cd ~/Desktop/my_app
idf.py build
```

The first build fetches the SDK into `managed_components/` and takes minutes.
A `CMake Error` partway through the first fetch is not a failure: the project
reconfigures itself. Success ends with `Project build complete`.

Output: `build/<name>.bin`.

## Flash

The board must be on a **USB-C cable that carries data**.

### VS Code

First time:

1. **ESP-IDF: Select Port to Use (COM, tty, usbserial)** — e.g.
   `/dev/cu.usbmodem1101`, `/dev/ttyACM0`, `COM5`.
2. **ESP-IDF: Select Flash Method** → `UART`.

Then **ESP-IDF: Build, Flash and Start a Monitor on Your Device**.

### Terminal

Find the port:

```bash
ls /dev/cu.usbmodem*     # macOS
ls /dev/ttyACM*          # Linux
# Windows: Device Manager → Ports (COM & LPT)
```

```bash
idf.py -p <port> flash monitor
```

Leave the monitor with `Ctrl+]` (or `Ctrl+T` then `X`).

### What the flash does

`idf.py flash` writes **only the mailbox**, starting at `0x1A00000` — not
KodeOS, apps, NVS or storage. On the next boot KodeOS adopts the image,
installs it into the apps region and starts it. Expected log:

```text
!N ... kode kodeos 0.1.6 (...), the OS, from ota_0
!W ... kaos.appmgr adopting the mailbox app; request ignored
rst:0xc (SW_CPU_RESET),boot:0x1f (SPI_FAST_FLASH_BOOT)
!N ... kode <name> 00.00.01 (...), an app
!N ... app hello from the Kode Dot
```

The mailbox holds just under 6 MB (`0x5FF000` bytes); `idf.py flash` refuses a
larger image. A build with the same `project()` name replaces the installed app.

### Returning to KodeOS

- **Back + D-pad left, held 2 s, then release.** This works even if the app
  has hung and is the only way out of a cable-flashed app.
- Holding Back alone restarts an app flashed by cable.
- Opening the serial port also resets the board; KodeOS then starts.
- `kode_exit()` is the polite in-app way home.

## Other install paths

| Path | Command | Notes |
|---|---|---|
| Console over cable | `python3 tools/kcli.py -p <port> --settle 5 install <app>.bin --dst app` | From a KodeOS checkout; `--no-run` installs only |
| Internal storage image | copy `.bin` into `storage_image/`, `idf.py -p <port> storage-flash` | Replaces the whole storage partition; app then installs from the launcher |
| Mailbox by hand | `python -m esptool --chip esp32p4 -p <port> write-flash 0x1A00000 <app>.bin` | KodeOS adopts at next boot |

`app_run name="<project>"` starts an installed app from the console.

## Boot banner

Four lines at the top of every log, at NOTICE under tag `kode`:

| Line | Content |
|---|---|
| 1 | `<project> <version> (<date> <time>, ESP-IDF <version>), <role>` — role is `the OS, from <partition>` or `an app` |
| 2 | `sdk <version>` |
| 3 | `hardware <product> <revision>, <chip> v<major>.<minor>, <n> MB flash, <n> MB PSRAM` |
| 4 | `reset <reason>` |

Reset reasons include `power-on or BOT+LEFT`, `software restart`, `panic`,
`task watchdog`, `deep-sleep wake`, `brownout`, `USB port opened`.

## Build failures and their causes

| Symptom | Cause / fix |
|---|---|
| `Cannot find source file ... main/app_ao.c` | Deleted the file but `main/CMakeLists.txt` still lists it; leave only `"app_main.c"` |
| `undefined reference to 'kode_screen_new'` | `kode_screen` missing from `main/idf_component.yml` and `REQUIRES` |
| `The SDK could not be fetched` | GitHub unreachable, or the `version:` tag does not exist; read the first error above it |
| `does not support target "esp32"` | VS Code never set `esp32p4` |
| `command not found: idf.py` | ESP-IDF not activated in that terminal |
| Changed `sdkconfig.defaults` but nothing changed | Delete `sdkconfig`; if the version changed, delete `dependencies.lock` too |
| Build fails inside `managed_components/` after a pin change | Delete `sdkconfig` **and** `dependencies.lock`, rebuild |
| App hangs at boot with no message | A flash/PSRAM setting was copied into `sdkconfig.defaults`; board facts belong to kbsp |
| VS Code Problems shows `stdbool.h not found` / `NULL undeclared` but build passes | Editor analyzer only; ignore |

## Gotchas

- **Data cable.** No port showing up is usually a charge-only cable.
- **Port busy.** Another `idf.py monitor` holds it; close it.
- **Never `erase-flash`.** Recovery of KodeOS erases the whole device.
- **Black screen after flash** means the image booted but drew nothing: check
  brightness, then whether `kode_screen_new()` was called.
- **KodeOS and apps gone from the screen** means the project did not start from
  Kode's template and overwrote KodeOS.
- **A red `kode.screen` line about faces not 29/48 px tall** is a known SDK
  notice; harmless.

# Versions and compatibility

Last verified: **2026-12-16**.

| Thing | Version |
|---|---|
| kode-sdk | **v0.1.6** (3 Dec 2026) |
| KodeOS | **v0.1.6** (3 Dec 2026) |
| kode-app-template | still pins **v0.1.5** |
| kode-emu | **v0.4.0** (main ahead: esp-emu 1.4.0, unreleased) |
| ESP-IDF | **v6.1.1** (v6.1 or later) |
| C5 firmware | **kode_c5 v0.1.4** (works with 0.1.4 or later) |
| Docs site | 2026-12-16 (full baseline: 176 sitemap URLs, 174 Markdown pages hashed in `scripts/docs-manifest.tsv`; 2 landing URLs have no `.md`), still shows **v0.1.5** |
| Catalog rules | `kode-apps/develop`, B1: newest release **or the one before** |

## Upstream `main` / `develop` ahead of the release

These are merged but **not in a release**; do not build an app on them unless
you are testing the unreleased SDK.

- **kode-sdk `develop` (15 Dec): app data folder.** A project's `data/` folder
  is packed into the `.kfw` package, installed under the app, and read as
  `data/<name>` by `kode_file_*`. kodeOS v0.1.6 refuses such a package
  (`why=corrupt`); wait for the next release.
- **kode-sdk `develop` (16 Dec): `kode_screen` changes.** PRs #396–#398 keep
  several screens and place their widgets, add switch, slider, progress bar,
  list and icon widgets, background pictures and `kode_screen_wait_frame()`,
  add a node stage (`kstage`) drawn by the P4's pixel accelerator, and draw
  widgets with that engine. Not in v0.1.6: the released `kode_screen` is the
  single-screen widget/canvas API documented in `standard-api.md`. Do not use
  the new calls with a v0.1.6 pin; wait for the next release.
- **kode-emu `main` (6 Dec):** esp-emu 1.4.0 and J3/microSD hot-plug; no
  release since v0.4.0.

## How to know which SDK a project uses

```bash
grep -n 'version:' main/idf_component.yml
```

The boot banner also prints `sdk <version>`. On the kodeOS console, `info`
shows `fw kodeos=… c5=…`.

## v0.1.5 vs v0.1.6 — the differences that break code

| Area | v0.1.5 | v0.1.6 |
|---|---|---|
| J3 pins | **1–14** in connector order | **IO8–IO21**, the number printed on the case |
| Pin events | `pin_1_changed` … `pin_14_changed` | `pin_8_changed` … `pin_21_changed` |
| `kode_sys_exp_*` | positions 1–14 | IO8–IO21 |
| HTTP GET | `kode_http_get(url)` | `kode_http_get(url, headers)` |
| HTTP POST | `kode_http_post(url, body)` | `kode_http_post(url, body, headers)` |
| HTTP range | `(..., total)` | `(..., total, headers)` |
| NFC text/link | 95 B write, 96 B emulation | **255 B** write, 256 B field |
| NFC message | not exposed | **491 B**, `kode_nfc_read_message/record/add_message_profile` |
| Audio recording | 30 s | **2 h** (`KODE_AUDIO_RECORD_MAX_MS`) |
| Microphone stream | none | `kode_audio_mic_open/read/close` |
| File listing name | 64 B | **96 B** + `name_cut` |
| Whole-file write path | 91 B | **87 B** (`KODE_FILE_WRITE_PATH_MAX`) |
| Compass calibration | 30 s | **60 s** |
| JPEG / `kode_draw_pixels` | none | `kode_jpeg_encode/decode` (`CONFIG_KODE_JPEG`), `kode_draw_pixels` |
| LED current | 5 mA fixed | `kode_led_set_max_current(1..24 mA)` |
| J3 5 V cut | no event | `pin_power_5v_cut` |
| Name constants | few | `KODE_BUTTON_*`, `KODE_EVENT_*`, `KODE_IMU_*`, `KODE_MAG_*`, `KODE_HAPTIC_*`, `KODE_IR_*`, `KODE_NFC_*` |

## If the project pins v0.1.5

- Keep the pins 1–14 in `kode_pin_*`, `kode_i2c/spi/uart_begin` and
  `kode_sys_exp_*`.
- Keep the old HTTP signatures (no headers).
- Use the 95 B NFC limit.
- Do not use the v0.1.6-only calls; they do not exist in v0.1.5.

If the project pins v0.1.6, use the right-hand column. Do not mix both in one
firmware.

## Component graph (v0.1.6)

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

`kode_screen` compiles LVGL and kui into the image even if the app only calls
`kode_*`. Use it for simple UIs; a headless app should pin only `kodediy/kode`.

## Module SDKs

| Module | Latest tag | Notes |
|---|---|---|
| Camera | **v0.1.2** | lends J3 by IO on kode v0.1.6; some examples/video not run on a module |
| Mesh | **v0.1.1** | lends J3 by IO on kode v0.1.6; RX + GNSS run; TX not yet |
| Robotics | **v0.1.1** | lends J3 by IO on kode v0.1.6; not run on a module yet |
| F\*CK | **v0.2.3** | sends each band through the leg the schematic labels; J3 by IO under kode v0.1.6 |

The module SDKs work with kode v0.1.6; the app pins kode itself.

## How to refresh this skill

1. `gh release list -R kodediy/kode-sdk --limit 5` and
   `git ls-remote --tags https://github.com/kodediy/kode-sdk.git`.
2. `git ls-remote --tags` for KodeOS, kode-emu and the module SDKs.
3. Check the template pin:
   `curl -s https://raw.githubusercontent.com/kodediy/kode-app-template/main/main/idf_component.yml`.
4. Check docs pages: `scripts/check-docs.sh` compares all 176 sitemap URLs
   against `scripts/docs-manifest.tsv` (about a minute because of the site's
   rate limit); fetch and review the changed `.md` pages, update the skill,
   then run `scripts/check-docs.sh --update`.
5. Diff the public headers between the old and new tags:
   `kode.h`, `kode_sys.h`, `kscreen.h`, `kui.h`, `kdefs.h`, `kapp_desc.h`.
6. Update `standard-api.md` (limits, signatures, new calls), `versions.md`,
   `CHANGELOG.md`, `LAST_VERIFIED`, and the template pins.
7. Re-run `scripts/validate.sh`, `scripts/package.sh` and
   `scripts/check-upstream.sh`.

`scripts/check-upstream.sh` automates steps 1–4 (including the full docs
check) and prints a checklist.

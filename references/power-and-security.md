# Power and security

Source: [device/power](https://docs.kode.diy/device/power), [device/expansion](https://docs.kode.diy/device/expansion), [sdk/design-rules](https://docs.kode.diy/sdk/design-rules),
[sdk/kode](https://docs.kode.diy/sdk/kode), `kode-apps/RULES.md`.

## Power budget

The cell is **1000 mAh**. These are the measured loads from the docs; they
compare parts, not total battery life.

| Load | Current |
|---|---|
| NFC field | ~109 mA |
| Display, white, full brightness | ~76 mA |
| Both P4 cores at 100 % | ~46 mA |
| RFID carrier | ~17 mA |
| Status LED, 3 × 5 mA | ~15 mA |
| IR averaged over a frame | ~12 mA |
| Display at 25 % | ~3 mA |
| Status LED, 3 × 24 mA (v0.1.6 max) | ~72 mA |

Rules of thumb:

- **Brightness is the cheapest saving**: 76 mA → 3 mA from full to 25 %.
- **NFC scanning is the most expensive**: stop `kode_nfc_scan_start()` as soon
  as the tag is read. The field draws while it is up.
- **The radio is bursty**: a Wi-Fi scan can hold the C5 ~40 s (up to 90 s), and
  BLE/IR share it. Do not scan in a tight loop.
- **The LED is an indicator**, not a lamp; 5 mA per channel is the default.
- **5 V on J3** comes from the cell only on request: `kode_pin_power_5v(true)`,
  up to 0.5 A, refused on USB or a low cell. The board can cut it and publish
  `pin_power_5v_cut`.
- **Rest** what the app does not use: `kode_rest(parts, wake)` /
  `kode_rest_end()` or `kode_sys_rest()`; the board stays AWAKE. `power_off()`
  is deep sleep; only BOT wakes it.
- **Sleep and off** need `CONFIG_KODE_LOWPOWER=y`; the stored `sleep_after` and
  `off_after` settings decide the idle path.

Measure on the board:

```text
bat_info
lowpower_info
lowpower_info last=on
test component=mem
```

`bat_info` gives `vbat_mv`, `vbus_mv`, current, SOC, charging and fault.
`lowpower_info last=on` gives the last rest's samples, one per minute.

## Charging

- `kode_power_set_charging(bool)` allows or forbids charging.
- `kode_power_set_charge_current(ma)`: 64–896 mA in 64 mA steps; not stored.
- The charger stops outside 10–45 °C.
- A cell below ~3.3 V is protected by switching the board off; plug USB-C to
  charge.
- `kode_battery_level()` is the last AO_Power reading (every 2 s); a call does
  not force a new measurement.

## HTTP and TLS

- `kode_http_get/post/get_range` use the P4's lwIP and mbedTLS.
- In v0.1.6 a server certificate that has expired is refused.
- Redirects are not followed; a 404 is a valid answer.
- The body is ≤64 KiB; a larger resource uses `kode_http_get_range()` or
  `kode_sys_http_get_file()`.
- Custom headers are a `NULL`-name-terminated `kode_http_header_t[]`, at most
  8, 4000 bytes together. They are for the app's own auth; the SDK does not
  store them.
- The POST body is `application/json` if it starts `{`/`[`, else `text/plain`;
  a `Content-Type` header of your own replaces the picked one.

## BLE security

- Bluetooth on/off is the **user's** setting; an app never switches it.
- The console service uses LE Secure Connections, bonded, with a passkey shown
  on the glass.
- An app's GATT service (`KODE_BLE_SERVICE`) uses the console's pairing. A new
  pairing in an app is refused; a phone bonded in kodeOS reconnects.
- Only a HID app can open pairing (`kode_ble_pair_open()`, 5 minutes) and show
  the `ble_pair_code` itself.
- The app's service needs `CONFIG_KODEOS_BLE_CONSOLE=y`.
- A value is ≤`CONFIG_KODE_BLE_APP_VALUE_MAX` (244 by default); a notification
  is ≤448 bytes.

## Secrets

The board has **no secure vault** for app secrets:

- `kode_setting_*` and `kode_sys_nvs_*` are plain flash, readable by anyone
  with the board and the console (`nvs_get`, `nvs_list`).
- The console is reachable over cable, Bluetooth and the Kode channel.
- Do not commit tokens, keys or Wi-Fi passwords. Do not put them in `appdata/`,
  the README or a default header.
- For a personal build, ask the user at runtime and keep the value only in
  RAM; for a published app, use a pairing flow or a server-side token, and say
  in the README that the board cannot keep it secret.
- Catalog C11 scans the whole git history for credentials; a rotated secret
  still fails unless the reviewer accepts a `.gitleaksignore` entry.

## What an app must not do

- No `esp_ota_*`, no direct flash write (`esp_partition_write`,
  `esp_flash_write`, `spi_flash_write`, …). The app region is kodeOS's.
- No `idf.py erase-flash`; recovery erases the whole board.
- Do not drive a device an SDK Active Object owns; ask its owner.
- Do not set `CONFIG_KODEOS_HOME_HOLD=n`; BOT hold must always return home.
- Do not store secrets in NVS or logs.

## Checklist

1. Brightness low when the screen is idle.
2. NFC field off when not reading.
3. Radio scans not in a tight loop; stop BLE/IR when done.
4. LED off or dim when idle.
5. `kode_rest()` for unused parts; `power_off()` only on request.
6. No secret in the repo, `appdata/`, NVS or a log.
7. TLS endpoints have a valid certificate; no `-k` equivalent.
8. BLE service behind the console's pairing.

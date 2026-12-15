# kode_sys — complete request, command and answer map

Source: `components/kode_sys/include/kode_sys.h` at **kode-sdk v0.1.6** and
`components/kqp/include/kqp_signals.h` for answer payloads. Reviewed
2026-12-15. This covers every public `kode_sys_*` call: 47 requests, 43
commands and 48 immediate calls.

For the AO model, priorities, workers and queue rules in prose, read
`references/active-objects.md`. For the equivalent blocking task calls, read
`references/standard-api.md`. Include `kode_sys.h` in an AO file, never
`kode.h`.

## Three kinds of call

| Kind | Shape | What the return means |
|---|---|---|
| **Command** | no caller, no answer | `KODE_OK` = owner's queue accepted it, not that the work finished. Outcome appears in a log line, status read or published event. |
| **Request** | takes `QActive *me` | `KODE_OK` = posted; exactly one answer event is later **posted** to `me` on the named signal. Refusals by the owner arrive in the answer's `rc`. |
| **Immediate** | reads a copy/flag/pin, or subscribes/acts on a driver | Returns the result at once; posts nothing and does not wait, except `kode_sys_nvs_get()` may wait on the store lock. |

A request event has no timeout field on the AO side: once accepted, the owner
answers it. The `ms` argument in some calls (NFC, IR capture, scan, etc.) is
the device window inside the request.

## Rules that decide whether the code works

- **Doors.** One request of each kind per AO at a time. A second before the
  answer returns `KODE_DENIED`. The door opens just before the answer is
  posted, so asking the next request from the answer's handler is valid.
- **Answers are posted, never published.** Do not subscribe to an answer
  signal: the console and kodeOS screens also use them and you would receive
  somebody else's answer.
- **Lent buffers.** Anything marked LENT must stay valid and untouched from
  the call until the answer arrives. The owner may write it in place just
  before posting.
- **Queue depth.** The queue must hold one slot per open door, own events and
  subscribed events, plus listing space. A listing leaves
  `KODE_SYS_LIST_FREE_SLOTS` (8) slots free, so an AO below `AO_Storage`
  that lists needs at least `KODE_SYS_FILE_LIST_MAX` (24) + 8 = 32 slots for
  the listing alone, plus all its other pending events. `KQP_AO_QUEUE_LEN`
  (16) is enough for a simple AO above `AO_Storage`, or one that does not
  list while busy.
- **Paths.** Extended-layer paths are absolute virtual paths:
  `"/sdcard/..."` and `"/storage/..."` (`"/sdcard"`/`"/storage"` for a volume
  root). `kode.h` names the same media `"sd/..."` and `"flash/..."`. v0.1.6
  has no `data/`; that is only unreleased upstream `develop`.
- **Build switches.** Without `CONFIG_KODEOS_WIFI`, `_BLE`, `_NET` or
  `_RADIO`, the owner refuses the related calls (`KODE_DENIED`); IR can
  answer `KODE_IO_ERROR` with no IR block.
- **Answers and the standard layer.** Most answer types alias a
  `kode_sys_*_answer_t`; the actual C struct is from `kqp_signals.h` (named in
  the third column below).

## Requests (47)

### AO_Ir — infrared (3)

| Call | Answer signal | Answer type and fields |
|---|---|---|
| `kode_sys_ir_send_raw(me, sym, n, carrier_hz)` | `IR_SEND_RAW_RSP_SIG` | `kode_sys_ir_send_answer_t` = `StatusRspEvt { rc }`. LENT `sym`; 1–256 symbols, 20 kHz–2 MHz, mark/space ≤32767 µs, frame ≤1500 ms. |
| `kode_sys_ir_capture(me, out, cap, ms)` | `IR_CAPTURE_RSP_SIG` | `kode_sys_ir_capture_answer_t` = `IrCaptureRspEvt { rc, n }`. LENT `out`; up to 256 symbols written; `KODE_TIMEOUT` on silence. |
| `kode_sys_ir_last(me)` | `IR_LAST_RSP_SIG` | `kode_sys_ir_last_answer_t` = `IrLastRspEvt { rc, have, frame }`; `frame` is `IrFrame { addr, cmd, symbols, nec }`, zero unless `have`. |

### AO_Audio — audio (8)

All audio is 48 kHz, 16-bit mono (`KODE_SYS_AUDIO_RATE_HZ`). The extended
whole-buffer recorder and file recorder are capped at
`KODE_SYS_AUDIO_BUF_SECONDS` (30 s), unlike task-layer recording (up to 2 h).

| Call | Answer signal | Answer type and fields |
|---|---|---|
| `kode_sys_audio_info_read(me)` | `AUDIO_INFO_RSP_SIG` | `kode_sys_audio_info_answer_t` = `AudioInfoRspEvt { rc, info }`; `AudioInfo { rate, present, open, busy, bits, volume, mic_db, mute }`. |
| `kode_sys_audio_play(me, frames, n)` | `AUDIO_DONE_SIG` | `kode_sys_audio_answer_t` = `AudioDoneEvt { rc, frames }`. LENT `frames`; 1–`KODE_SYS_AUDIO_MAX_FRAMES` (30 s). |
| `kode_sys_audio_record(me, buf, cap, ms)` | `AUDIO_REC_RSP_SIG` | `kode_sys_audio_answer_t` = `AudioDoneEvt { rc, frames }`; `frames` = frames written. LENT `buf`; `ms` capped by `cap` and 30 s. |
| `kode_sys_audio_record_file(me, path, ms)` | `AUDIO_FILE_RSP_SIG` | `kode_sys_audio_file_answer_t` = `AudioFileRspEvt { rc, path, bytes, ms }`; path <96 bytes incl. NUL; `ms` capped at 30 s. |
| `kode_sys_audio_stream_open(me)` | `AUDIO_STREAM_OPEN_RSP_SIG` | `AudioDoneEvt { rc, frames }`. Opens the speaker stream; only `me` writes and closes it. AO_Audio closes it after 10 s without a write that put frames in (counted from open if none yet); `frames` unused. |
| `kode_sys_audio_stream_close(me)` | `AUDIO_STREAM_CLOSE_RSP_SIG` | `AudioDoneEvt { rc, frames }`; answered once the ring drains (or refused if another AO owns it). |
| `kode_sys_audio_mic_open(me)` | `AUDIO_MIC_OPEN_RSP_SIG` | `AudioDoneEvt { rc, frames }`. Opens the microphone reader; only `me` reads and closes it. |
| `kode_sys_audio_mic_close(me)` | `AUDIO_MIC_CLOSE_RSP_SIG` | `AudioDoneEvt { rc, frames }`; unread frames are lost. |

Use the immediate `kode_sys_audio_stream_write()` and
`kode_sys_audio_mic_read()` below while open. A microphone reader that falls
`KODE_SYS_AUDIO_MIC_FRAMES` (240000 frames, 5 s) behind ends, and the next
read returns `KODE_NO_RESOURCES`.

### AO_Imu — motion (5)

| Call | Answer signal | Answer type and fields |
|---|---|---|
| `kode_sys_imu_read(me)` | `IMU_SAMPLE_RSP_SIG` | `kode_sys_imu_answer_t` = `ImuSampleRspEvt { rc, sample }`; `sample` is `ImuSample { a_mg[3] (mg), w_mdps[3], temp_dc (tenths °C) }`. |
| `kode_sys_mag_read(me)` | `MAG_SAMPLE_RSP_SIG` | `kode_sys_mag_answer_t` = `MagSampleRspEvt { rc, mg[3] }`; raw milligauss on chip axes. `KODE_ERROR` = no conversion ready, ask again. |
| `kode_sys_mag_cal_get(me)` | `MAG_CAL_RSP_SIG` | `kode_sys_mag_cal_answer_t` = `MagCalRspEvt { rc, op, present, corr }`; `op = KODE_SYS_MAG_CAL_GET`. |
| `kode_sys_mag_cal_set(me, corr)` | `MAG_CAL_RSP_SIG` | `MagCalRspEvt`; `op = KODE_SYS_MAG_CAL_SET`, `corr` copied. `corr` is `MagCorr { offset_mg[3], scale_milli[3] }`; out-of-limits set answers `KODE_DENIED`. |
| `kode_sys_mag_cal_clear(me)` | `MAG_CAL_RSP_SIG` | `MagCalRspEvt`; `op = KODE_SYS_MAG_CAL_CLEAR`. |

### AO_Nfc — NFC (7)

Text and single-record NDEF capacity is 255 characters (256 with NUL);
whole-message capacity is 491 bytes. A request holds the reader/field only
for its window.

| Call | Answer signal | Answer type and fields |
|---|---|---|
| `kode_sys_nfc_read_tag(me, ms)` | `NFC_READ_RSP_SIG` | `kode_sys_nfc_read_answer_t` = `NfcReadRspEvt { rc, tag }`; `tag` is `NfcTag { uid[10], uid_len, atqa, sak, type }`. |
| `kode_sys_nfc_ndef_read(me, ms)` | `NFC_NDEF_RSP_SIG` | `kode_sys_nfc_ndef_answer_t` = `NfcNdefRspEvt { rc, have_tag, uid, uid_len, atqa, sak, type, uri, len, text[256] }`; one URI or Text record as text. |
| `kode_sys_nfc_ndef_read_message(me, buf, cap, ms)` | `NFC_NDEF_RSP_SIG` | `NfcNdefRspEvt`; LENT `buf` receives the raw message, `len` gives its bytes; `KODE_SYS_NFC_NDEF_TOO_LONG` if it does not fit. |
| `kode_sys_nfc_ndef_write_uri(me, uri, ms)` | `NFC_NDEF_RSP_SIG` | `NfcNdefRspEvt`; tag identity and `rc`; text empty on a write. `uri` copied, <256 bytes. |
| `kode_sys_nfc_ndef_write_text(me, text, ms)` | `NFC_NDEF_RSP_SIG` | `NfcNdefRspEvt`; tag identity and `rc`; text empty on a write. `text` copied, <256 bytes. |
| `kode_sys_nfc_emulate_start(me, card)` | `NFC_EMU_RSP_SIG` | `kode_sys_nfc_emu_answer_t` = `NfcEmuRspEvt { rc, reads }`; `card` copied (`kode_sys_nfc_card_t` = `uid`, `uid_len` 0/4/7, `atqa`, `sak`, `uri`, `ndef`, `raw_len`, `raw`). |
| `kode_sys_nfc_emulate_stop(me)` | `NFC_EMU_RSP_SIG` | `NfcEmuRspEvt { rc, reads }`; only the AO that started it may stop it; `reads` is total READs served. |

NDEF read failures with `have_tag` true: `KODE_SYS_NFC_NDEF_NO_MESSAGE`
(`KODE_ERROR`), `_LOCKED` (`KODE_DENIED`), `_TOO_LONG`
(`KODE_NO_RESOURCES`), `_LOST` (`KODE_TIMEOUT`). With `have_tag` false,
`KODE_TIMEOUT` means no tag in the window, `KODE_DENIED` reader busy,
`KODE_IO_ERROR` no reader fitted. Parse a raw message with the immediate
`kode_sys_nfc_record()` below.

### AO_Rfid — 125 kHz RFID (4)

IDs are 5 bytes (`KODE_SYS_RFID_ID_BYTES`), most-significant nibble first.

| Call | Answer signal | Answer type and fields |
|---|---|---|
| `kode_sys_rfid_read(me, ms)` | `RFID_OP_RSP_SIG` | `kode_sys_rfid_answer_t` = `RfidOpRspEvt { write=false, rc, id[5], rf_div }`. |
| `kode_sys_rfid_write(me, id, ms)` | `RFID_OP_RSP_SIG` | `RfidOpRspEvt { write=true, rc, id[5], rf_div }`; clones to T5577 and reads back; boosts VO4 during write. |
| `kode_sys_rfid_emulate_start(me, id)` | `RFID_EMU_RSP_SIG` | `kode_sys_rfid_emu_answer_t` = `RfidEmuRspEvt { rc, stop=false }`; `id` copied. |
| `kode_sys_rfid_emulate_stop(me)` | `RFID_EMU_RSP_SIG` | `RfidEmuRspEvt { rc, stop=true }`; only the AO that started it may stop it. |

A missing LF front end cannot be sensed; a read simply times out.

### AO_Storage — files (8)

Path limit is `< KODE_SYS_FILE_PATH_MAX` (96 bytes incl. NUL). One call moves
at most `KODE_SYS_FILE_READ_MAX` (32768) bytes.

| Call | Answer signal | Answer type and fields |
|---|---|---|
| `kode_sys_file_status(me, path)` | `FILE_STATUS_RSP_SIG` | `kode_sys_file_answer_t` = `FileRspEvt { rc, more, count, got, stat or space }`; `stat` is `FileStat { exists, is_dir, size }`. Missing path is `KODE_OK` with `exists=false`. |
| `kode_sys_file_space(me, volume)` | `FILE_SPACE_RSP_SIG` | `FileRspEvt`; `space` is `FileSpace { total_kb, free_kb }`; `volume` must be `"/sdcard"` or `"/storage"`. |
| `kode_sys_file_list(me, path, skip)` | `STORAGE_ENTRY_SIG` (0–24 entries), then `FILE_LIST_END_SIG` | Each entry is `kode_sys_file_entry_t` = `StorageEntryEvt { name[96], size, from_sd, is_dir, pos, name_cut }`. End is `FileRspEvt { rc, count, more }`; page from `skip + count`. |
| `kode_sys_file_create_folder(me, path)` | `FILE_FOLDER_RSP_SIG` | `FileRspEvt`; parent must exist; `rc` only. |
| `kode_sys_file_delete(me, path)` | `FILE_DELETE_RSP_SIG` | `FileRspEvt`; file or empty directory; `rc` only. |
| `kode_sys_file_rename(me, from, to)` | `FILE_RENAME_RSP_SIG` | `FileRspEvt`; same volume only; `rc` only. |
| `kode_sys_file_read(me, path, offset, buf, cap)` | `FILE_READ_RSP_SIG` | `FileRspEvt`; LENT `buf`, `got` bytes written; `got < cap` = EOF. |
| `kode_sys_file_write(me, path, data, len, append)` | `FILE_WRITE_RSP_SIG` | `FileRspEvt`; LENT `data`; `append=true` keeps existing bytes, `false` truncates. `rc` only. |

`FileRspEvt` contains a union (`stat` or `space`), not both; `more`, `count`
and `got` only apply to the listed calls. `rc` is `KODE_DENIED` for a bad
path or a transfer in flight, `KODE_ERROR` for an unmounted volume or failed
call.

### AO_Net — network (8)

Requires Wi-Fi joined and `CONFIG_KODEOS_NET`. Extended-layer limits differ
from `kode.h`: host <64, URL <80, Content-Type <48 bytes incl. NUL; ping
count 1–10. Names and URLs are copied, never cut.

| Call | Answer signal | Answer type and fields |
|---|---|---|
| `kode_sys_net_lookup(me, host)` | `NET_LOOKUP_RSP_SIG` | `kode_sys_net_answer_t` = `NetHostRspEvt { rc, stats }`; `stats.ip4` holds the address, network byte order. `NetPingStats` also has `tx, rx, min_ms, avg_ms, max_ms`. |
| `kode_sys_net_ping(me, host, count)` | `NET_PING_RSP_SIG` | `NetHostRspEvt { rc, stats }`; one echo per second; `rc=KODE_OK` even when `rx=0`. |
| `kode_sys_http_get(me, url, buf, cap, headers)` | `NET_HTTP_RSP_SIG` | `kode_sys_http_answer_t` = `NetHttpRspEvt { rc, post=false, result }`; `NetHttpResult { status, content_length, body_len, kept, truncated, range_total }`. LENT `headers` and `buf`. |
| `kode_sys_http_get_range(me, url, offset, buf, cap, headers)` | `NET_HTTP_RSP_SIG` | `NetHttpRspEvt`; status `206` = bytes from `offset`; `200` = server ignored range (only kept when `offset=0`); `416` = offset past end. LENT `headers`/`buf`. |
| `kode_sys_http_post(me, url, body, len, ctype, buf, cap, headers)` | `NET_HTTP_RSP_SIG` | `NetHttpRspEvt { rc, post=true, result }`; LENT `body`, `headers`, `buf`; `ctype` <48 bytes. |
| `kode_sys_http_get_file(me, url, path)` | `HTTP_FILE_PROGRESS_SIG` per chunk, then `HTTP_FILE_RSP_SIG` | `kode_sys_http_file_answer_t` = `HttpFileEvt { rc, stopped, status, written, size, total }`; URL <256; resumable from existing file length; one download board-wide; no rest while it runs. |
| `kode_sys_http_file_stop(me)` | `HTTP_FILE_RSP_SIG` | Same `HttpFileEvt`, with `stopped=true` and bytes kept; only the AO that started the download. |
| `kode_sys_udp_send(me, host, port, data, len)` | `NET_UDP_RSP_SIG` | `kode_sys_udp_answer_t` = `NetUdpDoneEvt { rc, sent }`; LENT `data`. |

`headers` is a NULL-name-terminated `kode_http_header_t` array, written as
given. Header refusal is immediate `KODE_DENIED`. `rc` meanings: `KODE_IO_ERROR`
no network, `KODE_DENIED` AO_Net worker busy, `KODE_ERROR` lookup/refusal,
`KODE_TIMEOUT` guard expired.

### AO_Radio — radio listings and streams (4)

| Call | Answer signal | Answer type and fields |
|---|---|---|
| `kode_sys_wifi_scan(me)` | `WIFI_SCAN_ENTRY_SIG` per network (≤24), then `WIFI_SCAN_RSP_SIG` | Entry `kode_sys_wifi_scan_entry_t` = `WifiScanEntryEvt { ssid[33], rssi, channel, authmode, bssid[6], gen }`. Answer `kode_sys_wifi_scan_answer_t` = `ScanRspEvt { rc, seen, more, rest }`. |
| `kode_sys_wifi_frames(me, on, channel)` | `WIFI_FRAMES_STATE_SIG`; while on also `WIFI_FRAMES_TICK_SIG` and `WIFI_FRAME_SIG` | State `WifiFramesStateEvt { on, channel, joined, why }`; tick `WifiFramesTickEvt { channel, joined, rssi_max, heard, mgmt, data, dropped }`; frame `WifiFrameEvt { channel, rssi, fc, addr1, addr2, addr3, len, head_len, head }`. Receive-only. |
| `kode_sys_ble_scan(me, ms)` | `BLE_SCAN_ENTRY_SIG` per device (≤24), then `BLE_SCAN_RSP_SIG` | Entry `BleScanEvt { addr[6], rssi, name, addr_type, mfg_len, mfg, svc_n, svc16, gen }`. Answer `kode_sys_ble_scan_answer_t` = `ScanRspEvt { rc, seen, more, rest }`; `ms` 500–30000. |
| `kode_sys_ble_heard(me, on)` | `BLE_HEARD_STATE_SIG`; while on also `BLE_HEARD_SIG` | State `BleHeardStateEvt { on, why, heard, dropped }`; record `BleHeardEvt { addr, addr_type, rssi, pdu, len, data, dropped }`. Passive continuous advertisements; one AO at a time. |

Both scans share one radio slot; a newer Wi-Fi/Bluetooth request cancels an
older one with `KODE_CANCELLED`. Do not immediately retry after cancellation.
`WIFI_SCAN_*` uses `KODE_SYS_LIST_FREE_SLOTS` margin in the asker's queue,
just like file listings. `wifi_frames` and `ble_heard` also need queue room
for posted ticks/frames/records; size queues from the header's margin notes.

## Commands (43)

Commands post and return; `KODE_OK` does not mean done. `KODE_NO_RESOURCES`
means the queue margin was full or the event pool dry: try later. A command
with a void return (`audio_record_stop`, `haptic_stop`) accepts at most one
pending stop; calling again adds nothing.

| Owner | Commands |
|---|---|
| `AO_LedMgr` | `kode_sys_led_set(on)`, `kode_sys_led_toggle()`, `kode_sys_led_set_rgb(r,g,b)`, `kode_sys_led_set_max_current(ma)` — 1–24 mA per colour at 255. |
| `AO_Display` | `kode_sys_screen_brightness(pct)` — 0 or 5–100, lasts for the app only; `kode_sys_screen_sleep(sleep)` — sleeps/wakes, publishes `DISPLAY_SLEEP_SIG`; `kode_sys_screen_parked(seq)` — answer `DISPLAY_PARK_SIG` from an app renderer (kscreen does it itself). |
| `AO_Ir` | `kode_sys_ir_send_nec(addr, cmd)` — NEC frame; raw send is a request. |
| `AO_Audio` | `kode_sys_audio_tone(hz 400–3400, ms, amp_pct 1–100)`, `kode_sys_audio_volume(pct 0–100)`, `kode_sys_audio_mic_gain(db 0–42, 6 dB steps)`, `kode_sys_audio_mute(on)`, `kode_sys_audio_record_stop()` — ends an in-memory/mic-reader recording; ignored for a file recording. |
| `AO_Haptic` | `kode_sys_haptic_play_buzz(ms 1–2000, gain 0–100)`, `kode_sys_haptic_play_pattern(seg_ms, n 1–16, gain)`, `kode_sys_haptic_hold(gain)`, `kode_sys_haptic_stop()`. |
| `AO_AppMgr` | `kode_sys_flash(src, dst, run)` — `src` `"fs:<file>"`, `"sd:<file>"`, bare name or http(s) URL ≤256; `dst` `"os"` or `"app"`; `run` ignored for `"os"`. |
| `AO_Net` | `kode_sys_mqtt_connect(uri, user, pass)`, `kode_sys_mqtt_disconnect()`, `kode_sys_mqtt_publish(topic, data, len)`, `kode_sys_mqtt_subscribe(topic)`, `kode_sys_mqtt_unsubscribe(topic)` — needs Wi-Fi and `CONFIG_KODEOS_NET`; `MQTT_MSG_SIG` carries inbound messages to subscribers. |
| `AO_Radio` | `kode_sys_wifi_connect(ssid, pass)` (`ssid=NULL` joins a remembered one; remembered after success), `kode_sys_wifi_disconnect()` (credentials kept); `kode_sys_ble_set_name(name)`, `kode_sys_ble_set_data(data, len)`, `kode_sys_ble_set_value(chr, data, len)`, `kode_sys_ble_notify(chr, data, len)`, `kode_sys_ble_queue_push(chr, data, len)`, `kode_sys_ble_queue_clear(chr)` — app GATT service values/notifications. |
| `AO_LowPower` | `kode_sys_power_sleep()` — ASLEEP, light sleep; `kode_sys_power_off()` — deep sleep, BOT wakes; `kode_sys_rest(parts, wake)` — named parts (`KODE_SYS_REST_*`) plus optional CPU wake sources (`kode_sys_rest_wake_t`); `kode_sys_rest_end()`. Requires `CONFIG_KODE_LOWPOWER`; outcome via `LOWPOWER_STATE_SIG`, `LOWPOWER_PART_SIG`, `LOWPOWER_REFUSED_SIG`. |
| `AO_Power` | `kode_sys_power_boost(on)` — 5 V on J3 from battery (0.5 A, refused on USB/low cell); `kode_sys_power_charge(on)`; `kode_sys_power_charge_limit(ma 64–896, 64 mA steps)`. Outcome in `POWER_CTRL_SIG` / `POWER_EVT_SIG`; boost cut in `POWER_BOOST_CUT_SIG`. |
| `AO_Radio` (J3 supply) | `kode_sys_exp_power(on)` — switches J3's +3.3 V rail through the C5; publishes `EXP_POWER_SIG` (`kode_sys_exp_power_done_t { on, rc }`). |
| `AO_Boot` | `kode_sys_exit_to_os()`, `kode_sys_home_defer()` (ask for grace after `HOME_SIG`), `kode_sys_home_now()` (reset now), `kode_sys_nvs_set(key, value)` — key ≤15 chars, value ≤191 chars; `kode_sys_nvs_get()` reads it. NVS is plain flash, not a vault. |

## Immediate calls (48)

Safe from an AO or task except where noted. They post nothing.

### Time, device, buttons

| Call | Returns / notes |
|---|---|
| `kode_sys_time_ms()` | Milliseconds since boot, wraps ~49 days. |
| `kode_sys_device_id()` | Board serial string (`"KODE78YR5EEV0XS"` style), safe in topic/filename/URL; `""` if unreadable. |
| `kode_sys_clock_read(&unix_s)` | `KODE_OK` with UTC Unix seconds; `KODE_ERROR` if clock unknown. |
| `kode_sys_clock_local(&time)` | `kode_sys_time_t { year, month, day, hour, minute, second, weekday }` in system zone. |
| `kode_sys_button_read_mask()` | Bitmask `1U << KODE_SYS_BUTTON_{UP,DOWN,LEFT,RIGHT,TOP,BOT}`; find edges by comparing polls. |
| `kode_sys_button_read_presses(id)` | Presses since boot for that button; misses no tap between polls. |

### Audio, NFC, RFID, screen state

| Call | Returns / notes |
|---|---|
| `kode_sys_audio_stream_write(me, frames, n, channels, &taken)` | Pushes into the stream `me` opened. `channels` `KODE_SYS_AUDIO_CHANNELS_MONO` or `_STEREO`. `KODE_OK` all fit, `KODE_TIMEOUT` partial (`taken`), `KODE_DENIED` wrong AO/bad arg. Only one writer thread at a time. |
| `kode_sys_audio_mic_read(me, frames, n, &got)` | Takes frames the reader `me` opened; never waits. `KODE_TIMEOUT` fewer so far; `KODE_NO_RESOURCES` 5 s behind; `KODE_IO_ERROR` codec failed; `KODE_DENIED` stopped/no reader. |
| `kode_sys_haptic_is_holding()` | Whether a hold is active, whoever started it. |
| `kode_sys_nfc_is_emulating()` | Whether NFC card emulation is active. |
| `kode_sys_rfid_is_emulating()` | Whether RFID tag emulation is active. |
| `kode_sys_screen_is_asleep()` | Whether display is asleep (requested or board rest). |
| `kode_sys_nfc_record(msg, len, &pos, &rec)` | Iterate raw NDEF records: `pos=0` first, then each `KODE_OK`; fills `kode_sys_nfc_record_t { tnf, kind, type, type_len, prefix, data, len }`. `KODE_ERROR` no more/bad record, `KODE_DENIED` NULL. |
| `kode_sys_console_congested()` | True while console output is backed up; pace producers. |

### Console, store, Wi-Fi/MQTT/BLE status and service

| Call | Returns / notes |
|---|---|
| `kode_sys_nvs_get(key, out, cap)` | Reads string stored by `kode_sys_nvs_set`; `KODE_DENIED` when absent/unusable; waits on store lock, so not from a `kode_worker` job. |
| `kode_sys_wifi_status(out)` | `kode_sys_wifi_status_t { state, ip4, ssid }`; states `KODE_SYS_WIFI_STATE_{IDLE,CONNECTING,GOT_IP,DISCONNECTED}`. |
| `kode_sys_wifi_left()` | True when leave is done and no network asked since. |
| `kode_sys_wifi_none_remembered()` | True once C5 reports no remembered network. |
| `kode_sys_mqtt_is_connected()` | Current MQTT connection state. |
| `kode_sys_mqtt_status(out)` | `kode_sys_mqtt_status_t { state, err, answers, uri, channel }`; states/errors in `KODE_SYS_MQTT_*`. |
| `kode_sys_ble_enabled()` | User's Bluetooth switch in Settings. |
| `kode_sys_ble_service_select(svc)` | Choose a named service (`KODE_SYS_BLE_SERVICE_NAMED`) or NULL; must run before Bluetooth registers GATT at first start in the boot. |
| `kode_sys_ble_service_fault(why, cap)` | True if declared app service was rejected; writes reason. |
| `kode_sys_ble_queue_room(chr, &room)` | Free slots in a `KODE_SYS_BLE_QUEUED` characteristic (0–8). |
| `kode_sys_ble_subscribe(me)` | Subscribe `me` to app GATT `BLE_APP_WRITE_SIG` (`kode_sys_ble_written_t`), `BLE_APP_LINK_SIG` (`kode_sys_ble_link_t`), `BLE_APP_TAKEN_SIG` (`kode_sys_ble_taken_t`) and link `AO_Radio`. |
| `kode_sys_ble_hid_select(kinds)` | Choose `KODE_SYS_BLE_HID_MOUSE`/`_KEYBOARD`/both/0 before GATT registration; needs console pairing config. |
| `kode_sys_ble_hid_ready()` | A host is subscribed to every served HID report kind. |
| `kode_sys_ble_hid_mouse(buttons, dx, dy, wheel)` | Queue one mouse report (`buttons` bit0 left, bit1 right, bit2 middle); `KODE_NO_RESOURCES` ring full (16 slots). |
| `kode_sys_ble_hid_click(buttons)` | Press+release mouse buttons; both queued or neither. |
| `kode_sys_ble_hid_keys(modifiers, keys)` | Keyboard report of currently held keys (≤6 usage IDs, `NULL` = none). |
| `kode_sys_ble_hid_tap(modifiers, key)` | Press+release one key; both queued or neither. |
| `kode_sys_ble_pair_open()` | Open 5-minute pairing window while HID served; code arrives on `BLE_PAIR_SIG`. |
| `kode_sys_ble_pair_subscribe(me)` | Subscribe to `BLE_PAIR_SIG` (`kode_sys_ble_pair_t { phase, passkey, outcome }`) and link `AO_Radio`. |
| `kode_sys_battery_read(out)` | `kode_sys_battery_t { vbat_mv, soc_pct, charging, vbus, gauge_ok }`; charging `KODE_SYS_CHARGE_*`. |
| `kode_sys_touch_subscribe(me)` | Subscribe to and link `TOUCH_EVT_SIG` (`TouchEvt { x, y, pressed, t_ms, stale, remote }`). A bare `QActive_subscribe` links nothing. |

### J3 expansion header (IO8–IO21)

| Call | Returns / notes |
|---|---|
| `kode_sys_exp_input(io, bias)` | Make input with `KODE_SYS_GPIO_PULL_{NONE,UP,DOWN}`; first call on J3 claims header. |
| `kode_sys_exp_output(io, level)` | Make output and drive level. |
| `kode_sys_exp_write(io, level)` | Drive an existing output. |
| `kode_sys_exp_level(io)` | Read level of input/output. |
| `kode_sys_exp_adc(io, &raw, &mv, &calibrated)` | 12-bit count and millivolts; pins with ADC only. |
| `kode_sys_exp_pwm(io, hz 1–40000, duty_x10 0–1000)` | Configure/retune PWM (duty in tenths of a percent). |
| `kode_sys_exp_irq(io, kind, cb, arg)` | Attach IRQ to an input: `KODE_SYS_GPIO_IRQ_{LOW_LEVEL,ANY_EDGE,HIGH_LEVEL}`; callback runs in ISR context, may only post a static event or give semaphore. |
| `kode_sys_exp_irq_enable(io)` | Re-enable pin IRQ after serving. |
| `kode_sys_exp_release(io)` | Return pin to free high-Z. |
| `kode_sys_exp_info(io, &info)` | `kode_sys_exp_info_t { gpio, adc, lp, mode, tag }`; `mode` `KODE_SYS_EXP_{FREE,IN,OUT,ADC,PWM,LENT}`. |
| `kode_sys_exp_lend(io, n, tag, gpio)` | Lend pins to an app-driven ESP-IDF peripheral; tag must outlive loan. |
| `kode_sys_exp_return(tag)` | Give back all pins/controllers under tag. |
| `kode_sys_exp_ctrl(bus, tag, &id)` | Book an I2C/SPI/UART controller (`KODE_SYS_EXP_{I2C,SPI,UART}`) under tag; install the IDF driver yourself from one task. |

## Published events worth subscribing to

Do not confuse these with answer signals (never subscribe to an answer).

| Signal | Event type / meaning |
|---|---|
| `BUTTON_EVT_SIG` | `ButtonEvt { id, pressed, t_ms, remote }` — edge events. |
| `TOUCH_EVT_SIG` | `TouchEvt` — requires `kode_sys_touch_subscribe(me)`. |
| `DISPLAY_STATE_SIG`, `DISPLAY_REPAINT_SIG`, `DISPLAY_PARK_SIG`, `DISPLAY_SLEEP_SIG` | Panel state, repaint request, park request (answer with `screen_parked`), sleep outcome. |
| `POWER_EVT_SIG`, `POWER_CTRL_SIG`, `POWER_BOOST_CUT_SIG`, `POWER_CRITICAL_SIG` | Battery/power state; critical is `POWER_CRITICAL_SIG` with `kode_sys_battery_critical_t { critical }`. |
| `HOME_SIG` | User held BOT for the home hold; save then `kode_sys_home_defer()`/`kode_sys_home_now()`. |
| `LOWPOWER_STATE_SIG`, `LOWPOWER_PART_SIG`, `LOWPOWER_REFUSED_SIG` | Board rest state and part outcomes. |
| `EXP_POWER_SIG` | `kode_sys_exp_power_done_t { on, rc }` — J3 supply switch done. |
| `MQTT_MSG_SIG`, `MQTT_STATE_SIG` | Inbound MQTT message / client state. |
| `BLE_APP_WRITE_SIG`, `BLE_APP_LINK_SIG`, `BLE_APP_TAKEN_SIG`, `BLE_PAIR_SIG` | App GATT writes/link/queue reads and pairing (needs the matching `kode_sys_ble_*subscribe`). |

## Minimal request shape inside an AO

```c
#include "kode_sys.h"

enum { REQUEST_DONE_SIG = MAX_SIG + 1 };   /* app's own range starts at MAX_SIG */

static QState App_running(AppAo * const me, QEvt const * const e)
{
    switch (e->sig) {
    case Q_ENTRY_SIG:
        (void)kode_sys_imu_read(&me->super);   /* answer: IMU_SAMPLE_RSP_SIG */
        return Q_HANDLED();
    case IMU_SAMPLE_RSP_SIG: {
        ImuSampleRspEvt const *a = Q_EVT_CAST(ImuSampleRspEvt);
        if (KODE_OK == (kode_status_t)a->rc) {
            /* use a->sample.a_mg / w_mdps / temp_dc */
        }
        return Q_HANDLED();
    }
    default:
        return Q_SUPER(&QHsm_top);
    }
}
```

First verify a received answer is for this AO's request: the door rule and
signal come only to `me` because `me` named itself in the request. Never
subscribe to `IMU_SAMPLE_RSP_SIG`; handle it in the AO's switch only after
requesting it.

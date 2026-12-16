# The kodeOS console and bench clients

Source: [internals/command-set](https://docs.kode.diy/internals/command-set), [internals/console-protocol](https://docs.kode.diy/internals/console-protocol),
[internals/variables-and-functions](https://docs.kode.diy/internals/variables-and-functions), [internals/bench-tools](https://docs.kode.diy/internals/bench-tools).

## The protocol in one screen

```text
kode> ping
>|pong
>ok

kode> config key="bright" value=50
>|config key="bright" value=50 stored=yes
>ok
```

- One command per line: `verb key=value key="text"`.
- A string is **always quoted**; a number, bool, enum or rgb is **bare**.
- Records start with `>|`; the last line is `>ok` or
  `>err code=N msg=word`.
- Log lines start with `!` and were not asked for.
- Longest line 239 bytes; at most 8 tokens; one command in flight; 5 s
  watchdog (some verbs have longer deadlines).
- Error codes: 1 unknown verb, 2 missing key, 3 bad value, 4 busy/not built,
  5 owner refused, 6 timeout.

## Verbs worth knowing

### System

| Verb | Use |
|---|---|
| `help` | every verb and its keys |
| `ping` | liveness |
| `info` | serial, MAC, slots, fw versions, coredump, NVS, C5 |
| `ps` | AOs, tasks, stacks, heap, dropped counters |
| `tasks` | live tasks and stack free |
| `restart` | warm reset into kodeOS (cable only) |
| `boot_info` | running slot, otadata, reset reason |
| `i2c_scan` | addresses 0x08–0x77 that answer |

### Light, display and input

```text
led_rgb rgb=0,0,200
led_blink period=500
led_off
config key="bright" value=50
tap x=205 y=250
touch x=205 y=250 state=down
btn id=top state=press
btn id=top state=release
screenshot dst=file name=shot.bmp
```

`screenshot dst=console` is refused over the channel; `dst=http` streams JPEG
with a token.

### Files

```text
ls path="/"
pwd
cd path="/sdcard"
stat path="log.txt"
cat path="log.txt" max=4096
mkdir path="notes"
rm path="notes/a.txt"
mv src="a.txt" dst="b.txt"
cp src="a.txt" dst="/storage/a.txt"
write path="notes/a.txt" text="hello\n"
```

The console has its own `/` with `sdcard` and `storage`; paths are not the
app's `sd/…` / `flash/…` form.

### Apps and install

```text
app_list
app_run name="my_app"
app_erase name="my_app"
install src="sd:my_app.bin" dst=app run=on
install src="pending" dst=app
install src="terminal" dst=os size=N crc32=C
install_info
```

`dst`: `os`, `app`, `c5`, `pending`. `run=on` only with `dst=app`.
`app_run`, `install dst=os` and `hcf` reset the board.

### Settings

```text
config
config key="log" value=w
config key="vol" value=70
config key="charge_ma" value=512
config key="wifi" value=on
```

Frequent keys: `bright`, `log` (`d/i/n/w/e/off`), `vol`, `mic_db`, `mute`,
`charge`, `charge_ma`, `wifi`, `ble`, `ble_hid`, `wifi_join`, `wifi_ps`,
`chan`, `sleep_after`, `off_after`, `zone`, `haptic`, `mag_cal`.
Strings are quoted; bools are `on`/`off`; enums are bare.

### Power and rest

```text
bat_info
sleep
power_off
ship_mode
boost state=on
rest parts=3 touch=on
rest_end
lowpower_info
```

`sleep`/`power_off` need `CONFIG_KODE_LOWPOWER`; `ship_mode` is the only door
to ship mode and is cable-only.

### Radio, NFC, RFID, IR

```text
radio_up
radio_info
wifi_scan
wifi_join ssid="MyWiFi" pass="secret"
ble_scan ms=5000
nfc_read ms=1500
nfc_write text="hello"
nfc_emulate uid="04:A2:3B:91" text="hello"
rfid_read ms=2000
rfid_write id="01:02:03:04:05"
ir_send proto=nec addr=0x1234 cmd=0x0001
ir_rx ms=5000
```

NFC/RFID/IR have their own refusals; `help` lists the keys.

### Expansion header

```text
exp
exp pos=1 mode=out level=1
exp pos=8 mode=adc
exp pos=5 mode=pwm hz=1000 duty=500
exp_power state=on
```

`exp` uses **positions 1–14** in the connector order, independent of the app's
`kode_pin_*` numbering. The first write claims J3 for the console for the boot.

### Cron

```text
cron
cron name="riego" when="0 7 * * *" cmd="ping"
cron name="riego" when=off
```

`when` is quoted unless it is the bare word `off`; the line must start with a
verb of the build and cannot be `cron`.

### NVS

```text
nvs_set key="greeting" value="hello"
nvs_get key="greeting"
nvs_del key="greeting"
nvs_list
```

Keys ≤15 bytes, values ≤191; the apps' share is 16 KiB; anyone with the board
can read it. Never store secrets.

## Variables and functions an app adds

Register `static const` tables after `kode_init()`:

```c
KODE_VARIABLES_ADD(vars);
KODE_FUNCTIONS_ADD(fns);
```

- Variables: read with `variable name="row"` or followed with `watch=ms`.
- Functions: run with `function name="row" arg=…`.
- Names `[a-z0-9_]`, 1–15 chars; callbacks run on AO_Console's task and must
  not block.
- Up to 32 variables, 64 functions and 32 settings.

## `kcli.py` and `kble.py`

```bash
python3 tools/kcli.py -p PORT ping
python3 tools/kcli.py -p PORT cmd "app_list"
python3 tools/kcli.py -p PORT --settle 5 install build/app.bin --dst app
python3 tools/kcli.py -p PORT --steal --settle 5 screenshot -o shot.png
python3 tools/kcli.py -p PORT appdata put <project> ./appdata
python3 tools/kble.py term
python3 tools/kble.py cmd "app_list"
python3 tools/kble.py install build/app.bin --dst app
```

- `kcli.py` uses the USB-C cable or the charging base; `kble.py` uses BLE.
- Opening the cable port **resets the board**; batch commands in one session.
- An app from the mailbox holds a sticky request; hold BOT + LEFT ~1 s to
  return to kodeOS first.
- `kmirror.py` shows the glass live in a browser tab.

## BLE console

The Bluetooth console serves the same verbs as the cable. Pairing uses LE
Secure Connections and a six-digit code on the glass. An app's BLE service
uses the same pairing; a new pairing is refused in an app unless it serves
HID and opens `kode_ble_pair_open()`.

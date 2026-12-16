# Hardware reference

Source: <https://docs.kode.diy/device/overview>, [device/*](official.md), [modules/overview](https://docs.kode.diy/modules/overview),
[hardware/overview](https://docs.kode.diy/hardware/overview).

## The board

| Part | Value |
|---|---|
| Main SoC | **ESP32-P4NRW32X**, 2× RISC-V @ 400 MHz, 32 MB PSRAM in package, 32 MB NOR flash |
| Radio | **ESP32-C5-MINI-1**: Wi-Fi 2.4/5 GHz + BLE (LE only), linked over SDIO |
| Display | 2.06" AMOLED **410 × 502**, CO5300, MIPI-DSI 360 Mbps, RGB565 |
| Touch | CST820 capacitive, one finger, I2C 0x15 |
| IMU | QMI8658A, I2C 0x6A, ±8 g, ±512 °/s, 896.8 Hz |
| Compass | QMC5883P, I2C 0x2C |
| Audio | ES8311 codec, I2C 0x18, I2S; mic ZTS6211E, speaker 8 Ω 1 W, amp NS4150B |
| Charger | BQ25896, I2C 0x6B, 1000 mAh cell |
| Gauge | CW2217, I2C 0x64 |
| LED | KTD2026, I2C 0x30, RGB |
| Haptic | AW86233, I2C 0x5A, 235 Hz LRA |
| Expander | TCA6408A, I2C 0x20: buttons, touch signal, panel power |
| NFC | ST25R3916B, SPI2, 13.56 MHz |
| RFID | 125 kHz EM4100 front end on four GPIO |
| IR | 2× SFH4045N emitters + TSOP75338 receiver, **driven by the C5** |
| Storage | microSD over SDIO, FAT32; 2 MB internal FAT |
| Expansion | J3: 14 GPIOs, 3.3 V, 5 V, I2C/SPI/UART, 20 contacts |

## Component documentation / Documentación por componente

| Componente | Dispositivo · ES | KAOS | Driver |
|---|---|---|
| Procesador | [soc](https://docs.kode.diy/es/device/soc) | — | [clocks](https://docs.kode.diy/sdk/kdrv/clocks) |
| Radio | [soc](https://docs.kode.diy/es/device/soc) | [radio](https://docs.kode.diy/sdk/kaos/radio) · [net](https://docs.kode.diy/sdk/kaos/net) | [c5](https://docs.kode.diy/sdk/kdrv/c5) · [radio](https://docs.kode.diy/sdk/kdrv/radio) |
| Pantalla | [display](https://docs.kode.diy/es/device/display) | [display](https://docs.kode.diy/sdk/kaos/display) | [co5300](https://docs.kode.diy/sdk/kdrv/co5300) |
| Táctil | [display](https://docs.kode.diy/es/device/display) | [touch](https://docs.kode.diy/sdk/kaos/touch) | [cst820](https://docs.kode.diy/sdk/kdrv/cst820) |
| Botones | [input](https://docs.kode.diy/es/device/input) | [buttons](https://docs.kode.diy/sdk/kaos/buttons) | [buttons](https://docs.kode.diy/sdk/kdrv/buttons) |
| Expansor | [input](https://docs.kode.diy/es/device/input) | [ioexp](https://docs.kode.diy/sdk/kaos/ioexp) | [tca6408a](https://docs.kode.diy/sdk/kdrv/tca6408a) |
| Movimiento | [imu](https://docs.kode.diy/es/device/imu) | [imu](https://docs.kode.diy/sdk/kaos/imu) | [qmi8658a](https://docs.kode.diy/sdk/kdrv/qmi8658a) |
| Brújula | [magnetometer](https://docs.kode.diy/es/device/magnetometer) | [imu](https://docs.kode.diy/sdk/kaos/imu) | [qmc5883p](https://docs.kode.diy/sdk/kdrv/qmc5883p) |
| Audio | [microphone](https://docs.kode.diy/es/device/microphone) · [speaker](https://docs.kode.diy/es/device/speaker) | [audio](https://docs.kode.diy/sdk/kaos/audio) | [es8311](https://docs.kode.diy/sdk/kdrv/es8311) |
| Batería | [power](https://docs.kode.diy/es/device/power) | [power](https://docs.kode.diy/sdk/kaos/power) · [lowpower](https://docs.kode.diy/sdk/kaos/lowpower) | [bq25896](https://docs.kode.diy/sdk/kdrv/bq25896) · [cw2217](https://docs.kode.diy/sdk/kdrv/cw2217) |
| LED | [led](https://docs.kode.diy/es/device/led) | [led](https://docs.kode.diy/sdk/kaos/led) | [ktd2026](https://docs.kode.diy/sdk/kdrv/ktd2026) |
| Vibración | [haptic](https://docs.kode.diy/es/device/haptic) | [haptic](https://docs.kode.diy/sdk/kaos/haptic) | [aw86233](https://docs.kode.diy/sdk/kdrv/aw86233) |
| NFC | [nfc](https://docs.kode.diy/es/device/nfc) | [nfc](https://docs.kode.diy/sdk/kaos/nfc) | [st25r3916](https://docs.kode.diy/sdk/kdrv/st25r3916) |
| RFID | [rfid](https://docs.kode.diy/es/device/rfid) | [rfid](https://docs.kode.diy/sdk/kaos/rfid) | [rfid](https://docs.kode.diy/sdk/kdrv/rfid) |
| Infrarrojos | [infrared](https://docs.kode.diy/es/device/infrared) | [ir](https://docs.kode.diy/sdk/kaos/ir) | [ir](https://docs.kode.diy/sdk/kdrv/ir) |
| Almacenamiento | [storage](https://docs.kode.diy/es/device/storage) | [storage](https://docs.kode.diy/sdk/kaos/storage) | [storage](https://docs.kode.diy/sdk/kdrv/storage) |
| J3 | [expansion](https://docs.kode.diy/es/device/expansion) | — | — |

## Modules / Módulos

| Módulo | Guía · ES | Esquema · ES | SDK |
|---|---|---|
| Camera | [Guía](https://docs.kode.diy/es/modules/camera) | [Esquema](https://docs.kode.diy/es/hardware/camera) | [kode-camera-sdk](https://github.com/kodediy/kode-camera-sdk) |
| Maker | [Guía](https://docs.kode.diy/es/modules/maker) | [Esquema](https://docs.kode.diy/es/hardware/maker) | [J3](https://docs.kode.diy/es/device/expansion) |
| Mesh | [Guía](https://docs.kode.diy/es/modules/mesh) | [Esquema](https://docs.kode.diy/es/hardware/mesh) | [kode-mesh-sdk](https://github.com/kodediy/kode-mesh-sdk) |
| Robotics | [Guía](https://docs.kode.diy/es/modules/robotics) | [Esquema](https://docs.kode.diy/es/hardware/robotics) | [kode-robotics-sdk](https://github.com/kodediy/kode-robotics-sdk) |
| Fck | [Guía](https://docs.kode.diy/es/modules/fck) | [Esquema](https://docs.kode.diy/es/hardware/fck) | [kode-fck-sdk](https://github.com/kodediy/kode-fck-sdk) |

## Shared I2C bus

Most chips sit on **GPIO4 (SDA) / GPIO5 (SCL)**. Their addresses:

| Address | Chip | Function |
|---|---|---|
| `0x6B` | BQ25896 | charger |
| `0x64` | CW2217 | battery gauge |
| `0x30` | KTD2026 | RGB LED |
| `0x20` | TCA6408A | IO expander |
| `0x15` | CST820 | touch |
| `0x18` | ES8311 | audio codec |
| `0x6A` | QMI8658A | IMU |
| `0x2C` | QMC5883P | magnetometer |
| `0x5A` | AW86233 | haptic |

The SDK owns all of these. An app asks through `kode.h`; it must not open the
bus and drive them itself. J3 is different: it is the app's.

## Display and buttons wiring

- MIPI-DSI on the P4's DSI pins; `GPIO7` low resets panel + touch.
- TCA6408A pin **P7** powers the panel (3.3 V); pin **P6** takes the touch
  signal.
- Buttons through TCA6408A: **P0** Back (`bottom`), **P1** Up, **P2** Left,
  **P3** Down, **P4** Right. Action (`top`) goes directly to **GPIO35**.
- Pressing pulls the line to 0 V. KodeOS debounces at 30 ms.
- Back also goes to the charger, which is how it powers the board on.

## J3 expansion header

20 contacts, two rows of 10, 2.54 mm. Front row odd contacts, back row even.
With the screen facing you, contact 1 is the leftmost in the front row.

**v0.1.6 uses the IO number printed on the case** (`IO8` … `IO21`), which is the
P4 GPIO behind the pin. **v0.1.5 and the current docs use 1–14 in connector
order.** The table gives both.

| Contact | IO / GPIO | v0.1.5 `kode_pin_*` | Notes |
|---|---|---|---|
| 3 | IO8 | 1 | digital |
| 4 | IO9 | 2 | digital |
| 5 | IO10 | 3 | digital |
| 6 | IO11 | 4 | digital |
| 7 | IO12 | 5 | digital |
| 8 | IO13 | 6 | digital |
| 9 | IO14 | 7 | digital |
| 12 | IO21 | 8 | **analog** |
| 13 | IO19 | 9 | **analog** |
| 14 | IO20 | 10 | **analog** |
| 15 | IO17 | 11 | **analog** |
| 16 | IO18 | 12 | **analog** |
| 17 | IO15 | 13 | digital |
| 18 | IO16 | 14 | **analog** |

Other contacts: 1 = 5 V, 2 = 3.3 V, 19 = 3.3 V, 20 = 5 V, 10 = GND, 11 = GND.
Always look at the silkscreen; the GPIO order jumps after contact 12.

Electrical:

- 68 Ω series + ESD clamp on each GPIO (ESD only, not current limiting).
- 3.3 V rail: TPS62824, up to 1 A, switched by the **C5's GPIO5**. State at app
  start is unknown; call `kode_pin_power_3v3(true)` and wait.
- 5 V: USB-C, dock, or cell through `kode_pin_power_5v(true)`; 2 A resettable
  fuse (~1.5 A at 60 °C). The board can cut it and publish `pin_power_5v_cut`.
- One I2C (10–400 kHz), one SPI (0.1–10 MHz, ≤64 B/transfer), one UART
  (1200–921600 baud) on any pins.
- PWM 1 Hz–40 kHz, up to 8 outputs / 4 frequencies.
- Analog input in millivolts on **IO16–IO21**.
- `pin_<n>_changed` reports edges that settle for ≥30 ms; **n is 8–21** in
  v0.1.6 (1–14 in v0.1.5).
- `kode_sys_exp_*` takes **IO8–IO21** in v0.1.6 (positions 1–14 in v0.1.5).
- A pin lent to a module/bus or listened to refuses other uses until released.
- The **first J3 call claims the header for the whole boot**.

Undriven facts: 3.3 V and 5 V are not promised at app start. Modules may already
hold pins.

## microSD

- SDIO on **GPIO39–GPIO44** (D0, D1, D2, D3, CLK, CMD), 40 MHz, 4-bit.
- Card power switch on **GPIO22** (low = 3.3 V).
- Card detect goes to the **C5 GPIO6**.
- FAT32 only. A >32 GB card comes as exFAT and will not mount. Max file 4 GiB.
- KodeOS mounts the card at boot and when returning to the apps list, not while
  an app is open. Insert before opening the app.
- `sd/` = card, `flash/` = 2 MB internal FAT.
- The card is briefly unavailable when Wi-Fi/BT switches.

## NFC

- ST25R3916B on **SPI2**: GPIO28 (SCK), GPIO30 (MOSI), GPIO31 (MISO),
  GPIO32 (CS); alert on **GPIO29**.
- 13.56 MHz, NFC-A; UID + model, NTAG Type 2 / Type 4 data. **v0.1.6**: text or
  link up to 255 B, a whole NDEF message up to 491 B; emulate a Type 2 tag with
  a 4- or 7-byte UID. v0.1.5's write limit was 95 B.
- Field draws ~109 mA; stop scanning when done.
- Antenna is a 3-turn loop in the top half of the back; tags read best near the
  top edge, not the centre.
- With `CONFIG_KODEOS_NFC=n`, the chip and SPI2 are free for the app.

## RFID (125 kHz)

- EM4100 reader/writer, four GPIO driven by the P4.
- IDs are 5 hex bytes. T5577 tags can be written/cloned; the carrier draws
  ~17 mA.
- Cannot read while emulating, and vice versa.

## Infrared

- Emitters on the C5's **GPIO24** through a MOSFET; receiver on **GPIO23**.
- 950 nm, 38 kHz carrier, NEC encode/decode; raw timings for everything else.
- Peak 147 mA per pulse, ~12 mA averaged over a frame.
- Wired to the C5: `CONFIG_KODEOS_RADIO=y` is required, or `kode_ir_*` fails
  "this firmware has no infrared".
- The receiver ignores its own echo for 120 ms after a send.

## Audio

- ES8311 at I2C `0x18`; I2S on **GPIO33/34/36/37/38**.
- 48 kHz, 16-bit, mono, no resampler.
- Speaker amp NS4150B is switched by the **C5's GPIO4**; it needs the radio
  built/running. With `CONFIG_KODEOS_RADIO=n` the C5 is reset at boot and left
  running for the amp, but the first sound waits ~1.5 s.
- Speaker 8 Ω, 1 W, resonant ~1.3 kHz, little output below 400 Hz.
- Mic always powered; gain 0–42 dB in 6 dB steps.
- Speaker and mic share the codec: never at once.
- Volume 0–100, mute 0/1, not stored.

## Power

- 1000 mAh LiPo, USB-C input (~0.6 A limit), BQ25896 charger.
- Fast charge default 512 mA (0.5 C); settable 64–896 mA in 64 mA steps.
  Charging stops outside 10–45 °C.
- Fuel gauge percentage is estimated from voltage, moves ≤2 points per reading.
- `battery_low` event below 15 %, re-arms 5 points higher.
- Cut-off around 3.3 V on battery; then plug USB-C to charge.
- BOT powers on; a fully drained board also starts when USB-C is plugged.
- `kode_power_off()` = deep sleep; only BOT held ~1 s wakes. Refused while USB
  is in. Needs `CONFIG_KODE_LOWPOWER=y`.
- 5 V boost on J3: up to 0.5 A, refused on USB or cell below 3.6 V, stops if the
  cell falls below 3.3 V **only while awake**.

Measured currents (no C5 unless noted):

| Load | Current |
|---|---|
| NFC field | ~109 mA |
| Display white, full brightness | ~76 mA |
| Both cores at 100 % | ~46 mA |
| RFID carrier | ~17 mA |
| Status LED, all channels 5 mA | ~15 mA |
| Status LED, all channels 24 mA (v0.1.6 max) | ~72 mA |
| IR averaged over a frame | ~12 mA |
| Display at 25 % | ~3 mA |

Brightness is the cheapest saving: 76 mA → 3 mA.

## Modules (J3)

Five boards plug into J3 one at a time: **Maker** (breadboard with the 14
GPIOs), **Robotics** (2 DC motors, servo, I2C, sensor pins), **Camera** (5 MP
OV5640), **Mesh** (LoRa + GNSS) and **F\*CK** (four radios up to Wi-Fi 6).

Their SDKs, versions and maturity are in `emulator-and-modules.md`; the
electrical details are in [the official module directory](official.md). A module's firmware takes the
J3 pins with `kode_sys_exp_lend()` and every other call on them is refused.

## Things that bite

1. **Board facts are not app facts.** Flash, PSRAM, cache and SDIO wiring live
   in `kbsp/sdkconfig.board`; copying them into `sdkconfig.defaults` can hang
   the boot with no message.
2. **The radio is off by default in the template.** Wi-Fi, BLE, IR, the speaker
   amp and J3's 3.3 V all need `CONFIG_KODEOS_RADIO=y`; and Kconfig cannot
   deselect `ESP_HOSTED_ENABLED`, so a no-radio app must say `n` explicitly.
3. **One owner per chip.** Do not include ESP-IDF drivers for owned devices.
4. **XTAL-clocked LEDC faults** on this P4 revision with ESP-IDF 6.1. Use the
   PLL clock for timers (`LEDC_USE_PLL_DIV_CLK`); `kode_pin_write_pwm()` already
   does.
5. **USB-C and the magnetic dock at once**: the cable feeds the dock. Use one.
6. **The 3.3 V rail may take a long time** if the C5 is scanning Wi-Fi (~40–90 s,
   plus saved-network joins). `kode_pin_power_3v3()` waits up to 300 s.

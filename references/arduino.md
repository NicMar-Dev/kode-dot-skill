# Arduino sketches

Source: [internals/arduino](https://docs.kode.diy/internals/arduino), `kode-sdk/examples/arduino_hello`,
`kode-emu` and the `arduino-esp32` fork.

## What it is

A sketch built for the Kode Dot is a complete ESP-IDF image, the same kind of
image as any app; kodeOS needs no special code for it. The **Kode Dot** board
entry makes the IDE build for the ESP32-P4 and upload to the mailbox.

The entry is **not in Boards Manager**. Clone `arduino-esp32` into the
sketchbook:

```bash
mkdir -p ~/Documents/Arduino/hardware/espressif
cd ~/Documents/Arduino/hardware/espressif
git clone https://github.com/espressif/arduino-esp32.git esp32
cd esp32/tools && python3 get.py     # about 9 GB of tools
```

Restart the IDE, choose **Tools → Board → ESP32 Arduino (in sketchbook) →
Kode Dot**. The FQBN is `espressif:esp32:kodedot`.

## Upload and return

- Upload writes only the mailbox at `0x1A00000`; it cannot touch kodeOS.
- kodeOS adopts the sketch at the next boot and runs it.
- The sketch survives the Serial Monitor, a software restart, a panic and a
  deep-sleep wake (a sticky boot request).
- **Return to kodeOS**: hold BOT + LEFT together for about 1 s.
- A second Upload while a sketch runs works without buttons.

## What a sketch has

| Thing | State |
|---|---|
| `Serial` | USB-Serial/JTAG, same port as the console |
| `Wire`, `SDA`, `SCL` | the internal I2C bus (GPIO4/5, 400 kHz) |
| `BUTTON_TOP` | GPIO35; the other five buttons are behind the I2C expander |
| `A0`–`A5` | GPIO16–GPIO21, ADC |
| `EXP1`–`EXP14` | J3 positions in connector order: 8,9,10,11,12,13,14,21,19,20,17,18,15,16 |
| `SD_MMC` | the microSD slot; `SD_MMC.begin()` powers the card |
| `Preferences`, `EEPROM`, `FFat`, `LittleFS` | work through the flash guard; name the partition for FFat/LittleFS |
| Wi-Fi / BLE | **not available** with the core's prebuilt libraries (they expect an ESP32-C6 slave; the Dot has a C5) |
| `LED_BUILTIN` | not defined; the RGB LED is a KTD2026 on `Wire` at `0x30` |
| `IR_TX` / `IR_RX` | not defined; the IR lines are on the C5 |

## Minimal sketch

```cpp
#include <Wire.h>

void setup()
{
  Serial.begin(115200);
  Wire.begin(SDA, SCL, 400000);
  pinMode(BUTTON_TOP, INPUT_PULLUP);
}

void loop()
{
  Serial.printf("uptime=%lu top=%d\n",
                (unsigned long)millis(), digitalRead(BUTTON_TOP));
  delay(500);
}
```

## Gotchas

- **Tools → Burn Bootloader wipes the board**: kodeOS, apps, settings and
  storage. A sketch never needs it.
- A core older than the 6 MB mailbox writes at `0x1C00000` and never runs; use
  a core whose `boards.txt` says `kodedot.build.flash_offset=0x1A00000`.
- A sketch shares the `nvs` partition with kodeOS; `initArduino()` can erase an
  NVS it finds full or of an unknown version. kodeOS then starts with defaults.
- A crashing sketch restarts until Upload or BOT + LEFT.
- Do not flash the board with OpenOCD; the stub addresses 24 bits and lands
  16 MB lower.
- For an app with the real SDK, use C, not Arduino.

## When to choose it

Use Arduino for a quick sketch, a library that only exists for Arduino, or a
classroom demo. For a published app, use the C SDK: the catalog expects the
`KODE_APP_MANIFEST` and the SDK structure, and an Arduino sketch cannot declare
it.

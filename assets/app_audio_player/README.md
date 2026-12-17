# WAV player

Play and stop WAV files from the microSD root. Reproduce archivos WAV de la raíz de la microSD.

ESP-IDF 6.1.1 · kode-sdk v0.1.6 · ESP32-P4

```bash
idf.py set-target esp32p4
idf.py build
```

Copy 48 kHz, 16-bit mono PCM WAV files to the card root. Next selects
the next WAV and stops playback. At the end, tap Next again to rescan.
Play / Stop toggles playback. Wait for the amplifier on startup. Check
an empty card, an unsupported WAV, a second directory page and playback
of a clip from the recorder. A playback failure after startup is logged.

Usa WAV PCM mono de 16 bits a 48 kHz en la raíz de la tarjeta. Next cambia
de pista y detiene el audio. Al final vuelve a pulsar para empezar de nuevo.
Prueba Play / Stop con una grabación propia y con un formato incompatible.

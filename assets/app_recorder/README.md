# Voice recorder

Record up to ten seconds and save a new WAV file. Graba hasta diez segundos y guarda un WAV nuevo.

ESP-IDF 6.1.1 · kode-sdk v0.1.6 · ESP32-P4

```bash
idf.py set-target esp32p4
idf.py build
```

Record starts the microphone only on request. Stop ends the clip early.
At ten seconds or on stop, the app saves captured frames to the first
free sd/clip000.wav through sd/clip999.wav. Leave at least 1 MiB free.
If saving fails, the clip stays in volatile memory. Restore space or
insert a writable card and tap Retry before exiting. Reset loses unsaved
audio. Check early stop, automatic stop and playback on the WAV player.

Record activa el micrófono. Stop termina antes de diez segundos. Se guarda
un archivo WAV numerado sin reutilizar nombres ocupados. Deja 1 MiB libre.
Si falla el guardado, pulsa Retry con una tarjeta disponible antes de salir.
Al reiniciar se pierde el audio pendiente. Prueba ambos modos de parada.

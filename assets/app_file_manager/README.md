# SD browser

Browse microSD folders and inspect file sizes. Explora carpetas de la microSD y consulta tamaños.

ESP-IDF 6.1.1 · kode-sdk v0.1.6 · ESP32-P4

```bash
idf.py set-target esp32p4
idf.py build
```

Next advances through the current directory and restarts after the end.
Open enters the selected folder. Up goes to the parent or refreshes the
root. Files show sizes in bytes. Long or truncated paths cannot be opened.
Check an empty folder, a directory with more than 24 entries and no card.
This browser has no write, delete or format operation.

Next avanza y vuelve al inicio tras la última entrada. Open entra en la
carpeta y Up regresa al nivel anterior. Los archivos muestran su tamaño en
bytes. Prueba una carpeta vacía y otra con más de 24 entradas. Solo lectura.

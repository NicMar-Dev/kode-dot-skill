# Motion logger

Log three acceleration axes to a new CSV file. Registra los tres ejes de aceleración en un CSV nuevo.

ESP-IDF 6.1.1 · kode-sdk v0.1.6 · ESP32-P4

```bash
idf.py set-target esp32p4
idf.py build
```

Start creates a new sd/log000.csv through sd/log999.csv. Stop ends the
session. Each append finishes before the next sample. The target interval
is one second. Columns contain elapsed milliseconds and XYZ acceleration
in milligravity units. Empty axes indicate a failed reading. A missing file,
size change or write failure stops logging. Do not edit or remove the card
while logging. Check the header, row count and a second session.

Start crea un CSV numerado y Stop finaliza la sesión. Cada fila contiene
milisegundos desde el inicio y aceleración XYZ en milésimas de g. Las
lecturas fallidas dejan los ejes vacíos. No retires la tarjeta durante la
escritura. Comprueba que una segunda sesión conserva el primer archivo.

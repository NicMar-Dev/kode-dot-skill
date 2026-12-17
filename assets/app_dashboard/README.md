# Sensor dashboard / Panel de sensores

Run `idf.py set-target esp32p4` then `idf.py build` with ESP-IDF 6.1.1.
The main task samples the battery, heading and acceleration every 500 ms
plus read time. A one-element queue feeds the LVGL task without blocking.
Bars saturate at ±2000 mg. Check the numbers while tilting the device.
A missing reading shows “unavailable”. Calibrate the compass in advance
and hold the device still. No stored calibration is changed.

Inclina la placa y comprueba los tres ejes. Las barras se limitan a ±2 g.
Si falta el rumbo, revisa la calibración y mantén la placa quieta. Comprueba
la batería con el indicador de KodeOS. La prueba física sigue pendiente.

# BLE scanner / Explorador BLE

Tap Scan to listen for three seconds. Next cycles through up to eight
devices in signal order. Unnamed devices show their address. Results stay
in RAM. This app does not pair, connect or upload results. Test with your
own beacon on and off and confirm that a second scan replaces the first.

Pulsa Scan para buscar durante tres segundos y Next para recorrer los
resultados por intensidad de señal. Sin nombre se muestra la dirección.
No hay emparejamiento ni almacenamiento persistente. Comprueba el caso sin
dispositivos y repite la búsqueda con una baliza propia.
Compila con ESP-IDF 6.1.1 mediante `idf.py set-target esp32p4` e `idf.py build`.

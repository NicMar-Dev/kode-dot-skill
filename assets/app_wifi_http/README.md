# HTTPS reader / Cliente HTTPS

Enable Wi-Fi and save a network in KodeOS Settings. Wait for clock sync.
Tap Fetch to send one HTTPS GET to JSONPlaceholder, a third-party demo.
Set URL in main/app_main.c to your own endpoint returning a JSON object
with a string field named title. Do not put credentials in the URL or source.
Check a successful response, an offline attempt, non-2xx and malformed JSON.
The SDK limits request time. Tap again to retry after an error.

Activa Wi-Fi en KodeOS y espera la sincronización del reloj. Fetch consulta
JSONPlaceholder. Cambia URL para usar tu servicio HTTPS con el campo title.
No guardes claves en el código. Prueba también sin red y con JSON incorrecto.
Compila con ESP-IDF 6.1.1 mediante `idf.py set-target esp32p4` e `idf.py build`.

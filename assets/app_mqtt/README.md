# MQTT telemetry / Telemetría MQTT

Set BROKER in main/app_main.c to an authorized mqtts:// host with a trusted
certificate. The placeholder intentionally makes no connection. Use a broker
that allows this client without embedded credentials. Choose unique INBOX and
OUTBOX topics on your own test network. Keep the system channel disabled.
Enable a remembered Wi-Fi network in KodeOS and wait for clock sync.
Connect subscribes to kode/demo/in. The listener displays the latest message (up to 120 bytes). Send battery queues a JSON percentage on
kode/demo/battery. Publish a short test message to the inbox from a second
client. Verify receipt, Stop and manual reconnection after Wi-Fi loss.
Connection and disconnect calls can each wait up to 20 seconds.

Configura BROKER y temas propios sin credenciales en el código. Conecta
la red en KodeOS. Pulsa Connect y envía un mensaje desde otro cliente.
Send battery publica la carga. Si se corta la red, vuelve a conectar.
Compila con ESP-IDF 6.1.1 mediante `idf.py set-target esp32p4` e `idf.py build`.

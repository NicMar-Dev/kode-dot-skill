# IR learning
 
ESP-IDF 6.1.1, kode-sdk v0.1.6, ESP32-P4. Build with
`idf.py set-target esp32p4` and `idf.py build`.

Read captures one decoded NEC signal and saves a numbered microSD text file. Other protocols are reported as unsupported. Use ir_remote with the learned address and command. Test absent card and timeout.
Captura una señal NEC y la guarda en la microSD con nombre numerado. Prueba sin tarjeta y sin señal.

Hardware verification pending / Verificación física pendiente.

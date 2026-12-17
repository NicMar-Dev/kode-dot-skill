# kode-dot — skill para Codex

[Guías locales](references/index.md) · [Componentes y controladores](references/hardware.md) · [Directorio oficial](references/official.md) · [Mantenimiento](references/maintenance.md) · [Compatibilidad](references/versions.md)

Skill para crear apps en la **Kode Dot**, la consola portátil ESP32-P4 que
ejecuta **KodeOS**. Cubre C con el SDK de Kode, la pantalla simple
(`kode_screen`), LVGL 9.6 con `kscreen`/`kui`, sensores, audio, NFC/RFID/IR,
Wi-Fi/BLE/HTTP/MQTT, la cabecera J3, los módulos Camera, Mesh, Robotics y
F\*CK, packs de animación Kody/Lottie, pruebas y publicación.

[Read in English](README.md)

> **Creada con IA.** Esta skill fue montada y revisada por un agente de IA
> (OpenCode, DeepSeek V4.1 Flash) a partir de la documentación y los
> repositorios oficiales de Kode. **No es un producto oficial de Kode.**
> Verifica un pin, un límite o una llamada contra el tag del SDK antes de
> confiar en ella. Ver [NOTICE.md](NOTICE.md).

**Última verificación: 2026-12-17 · kode-sdk v0.1.6 · KodeOS v0.1.6.**

## Instalar en Codex

Elige una ubicación. Para usar la skill en todos tus proyectos, ejecuta

```bash
git clone https://github.com/NicMar-Dev/kode-dot-skill.git ~/.agents/skills/kode-dot
```

Desde la raíz de un proyecto, puedes limitar la instalación a ese proyecto.

```bash
git clone https://github.com/NicMar-Dev/kode-dot-skill.git .agents/skills/kode-dot
```

Abre el proyecto en Codex. Si la skill no aparece al escribir `$`, reinicia
Codex. Prueba con este mensaje en un directorio donde no exista `contador`.

> $kode-dot Crea una app llamada contador con minimal_c. Cuenta las pulsaciones del botón y muestra el total. Compila si está disponible ESP-IDF. No flashees.

[Guía de Codex](references/codex.md) · [Configuración de la skill](agents/openai.yaml)

## Crear un proyecto desde la raíz de la skill con Python 3.8+

```bash
python3 scripts/new-app.py --help
python3 scripts/new-app.py ../contador --title "Contador" --description "Cuenta pulsaciones."
```

## Contenido

| Ruta | Qué es |
|---|---|
| `SKILL.md` | el router: placa, formas de app, inicio rápido, reglas duras, tabla de tareas |
| `references/` | Referencias (API, C, UI, AO, `kode_sys`, packs Kody/Lottie, hardware, pruebas, consola, recetas de módulos, publicación, versiones…) |
| `assets/` | veinte proyectos ESP-IDF con audio, almacenamiento, sensores, redes y módulos |
| `scripts/` | setup/preflight de macOS, comprobación de upstream y docs, build CI, empaquetado |
| `ci/` | Compilación, auditoría semanal y publicación con GitHub Actions |
| `VERSION`, `CHANGELOG.md`, `LAST_VERIFIED` | versión y fecha |

### Plantillas

| Carpeta | Qué muestra |
|---|---|
| `assets/app_minimal_c/` | C sin AO: valor, botón, LED, pantalla simple |
| `assets/app_canvas/` | pelota en el canvas completo, repintado parcial |
| `assets/app_lvgl_ui/` | `kscreen` + LVGL + `kui`: pills, nivel, sheet |
| `assets/app_imu/` | lectura del IMU con comprobación de `NAN` |
| `assets/app_dashboard/` | Panel LVGL con batería, rumbo y aceleración |
| `assets/app_wifi_http/` | Consulta HTTPS y lectura de JSON |
| `assets/app_mqtt/` | Telemetría MQTT con envío y recepción |
| `assets/app_ble/` | Explorador Bluetooth LE con señal RSSI |
| `assets/app_audio_player/` | Reproduce archivos WAV de la raíz de la microSD. |
| `assets/app_recorder/` | Graba hasta diez segundos y guarda un WAV nuevo. |
| `assets/app_file_manager/` | Explora carpetas de la microSD y consulta tamaños. |
| `assets/app_data_logger/` | Registra los tres ejes de aceleración en un CSV nuevo. |
| `assets/app_nfc_reader/` | NFC reader |
| `assets/app_nfc_writer/` | NFC writer |
| `assets/app_ir_remote/` | IR remote |
| `assets/app_ir_learning/` | IR learning |
| `assets/app_camera/` | Camera OV5640: botón superior guarda un JPEG en `/sdcard/photo.jpg` |
| `assets/app_mesh/` | Mesh: LoRa 868 MHz SF9 solo recepción, estadísticas de paquetes |
| `assets/app_robotics/` | Robotics: motor A al 50 % durante 2 s con watchdog |
| `assets/app_fck/` | F\*CK: encuesta pasiva de canales Wi-Fi y BLE, sin transmitir |

Cada una es un proyecto ESP-IDF con `CMakeLists.txt`, `sdkconfig.defaults`,
`main/` y `appdata/`. Cópiala, cambia `project(...)` y
`KODE_APP_MANIFEST(...)`, y ejecuta `idf.py build`. Las cuatro plantillas de
módulo añaden un componente de capa de tarea en su tag publicado y necesitan
`CONFIG_KODEOS_RADIO=y` (Mesh y F\*CK también
`CONFIG_UART_ISR_IN_IRAM=y`); ver `assets/README.md` y el README de cada
plantilla para cableado y seguridad.

## Nota de versión

La skill apunta a **kode-sdk v0.1.6**. La web de docs y la plantilla oficial
todavía muestran o fijan **v0.1.5** en algunos sitios. La regla B1 del catálogo
acepta la última release o la anterior, así que ambas pasan. Los cambios que
rompen código —pines J3 `1–14` vs `IO8–IO21`, firmas HTTP, límites NFC y audio—
están en [`references/versions.md`](references/versions.md).

## Diagnóstico y vista previa

Desde la raíz de la skill con Python 3.8+ y PyYAML. Sustituye la ruta por la de tu app.

```bash
python3 scripts/doctor.py --json
python3 scripts/new-app.py --list
python3 scripts/new-app.py ../demo --template imu --dry-run
python3 scripts/inspect-app.py ../contador --json
python3 scripts/audit.py --offline --json
```

Omite `--offline` para consultar las fuentes oficiales. [Ejemplos y códigos de salida](references/codex.md).

## Validar

```bash
bash scripts/validate.sh                # metadatos, enlaces, JSON/YAML, scripts
bash scripts/check-upstream.sh          # releases, pin de plantilla, módulos, docs
bash scripts/check-docs.sh              # URLs de docs contra scripts/docs-manifest.tsv
bash scripts/ci-build.sh                # build real con ESP-IDF 6.1.1 de cada assets/app_*
bash scripts/package.sh                 # ZIP + tar.gz + Markdown único
```

Las cuatro plantillas base se comprobaron con
`gcc -fsyntax-only -Wall -Wextra -Werror` contra los headers reales de v0.1.6 y
LVGL 9.6. Las cuatro de módulos se comprobaron contra los headers publicados de
kode-sdk v0.1.6 y de los SDK de módulo (Camera v0.1.2, Mesh v0.1.1, Robotics
v0.1.1, F\*CK v0.2.3). GitHub Actions compiló las doce plantillas de v1.8.1 para ESP32-P4
con ESP-IDF 6.1.1. Para compilar las veinte plantillas usa `scripts/ci-build.sh`.
[Pruebas y publicación](ci/README.md) con GitHub Actions.
`scripts/check-docs.sh --update` refresca la base de las URLs de docs.

## Licencia

GPL-3.0-or-later. Las plantillas llevan el mismo SPDX que la plantilla oficial
de Kode. Kode, Kode Dot, kodeOS y Kody son marcas de Kode; ver
[NOTICE.md](NOTICE.md).

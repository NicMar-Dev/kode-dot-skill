# kode-dot — skill para agentes

Skill para crear apps en la **Kode Dot**, la consola portátil ESP32-P4 que
ejecuta **KodeOS**. Cubre C con el SDK de Kode, la pantalla simple
(`kode_screen`), LVGL 9.6 con `kscreen`/`kui`, sensores, audio, NFC/RFID/IR,
Wi-Fi/BLE/HTTP/MQTT, la cabecera J3, pruebas y publicación.

[Read in English](README.md)

> **Creada con IA.** Esta skill fue montada y revisada por un agente de IA
> (OpenCode, DeepSeek V4.1 Flash) a partir de la documentación y los
> repositorios oficiales de Kode. **No es un producto oficial de Kode.**
> Verifica un pin, un límite o una llamada contra el tag del SDK antes de
> confiar en ella. Ver [NOTICE.md](NOTICE.md).

**Última verificación: 2026-12-15 · kode-sdk v0.1.6 · KodeOS v0.1.6.**

## Instalar

Copia la raíz del repositorio en la carpeta de skills de tu agente.

| Agente / ámbito | Destino |
|---|---|
| OpenCode, global | `~/.config/opencode/skills/kode-dot/` |
| OpenCode, por proyecto | `<proyecto>/.opencode/skills/kode-dot/` |
| Agentes con `~/.agents` | `~/.agents/skills/kode-dot/` |
| Claude Code | `~/.claude/skills/kode-dot/` |

```bash
git clone https://github.com/NicMar-Dev/kode-dot-skill.git \
  ~/.config/opencode/skills/kode-dot
```

Recarga las skills. Se activa con Kode Dot, KodeOS, kode-sdk, `kode_init`,
`kode_screen`, `kscreen`, `kui`, `KODE_APP_MANIFEST`, `docs.kode.diy` o una app
`.bin` de Kode.

## Contenido

| Ruta | Qué es |
|---|---|
| `SKILL.md` | el router: placa, formas de app, inicio rápido, reglas duras, tabla de tareas |
| `references/` | 19 referencias (API, C, UI, AO, `kode_sys`, hardware, pruebas, consola, recetas de módulos, publicación, versiones…) |
| `assets/` | cuatro proyectos ESP-IDF completos y compilables |
| `scripts/` | setup/preflight de macOS, comprobación de upstream, empaquetado |
| `VERSION`, `CHANGELOG.md`, `LAST_VERIFIED` | versión y fecha |

### Plantillas

| Carpeta | Qué muestra |
|---|---|
| `assets/app_minimal_c/` | C sin AO: valor, botón, LED, pantalla simple |
| `assets/app_canvas/` | pelota en el canvas completo, repintado parcial |
| `assets/app_lvgl_ui/` | `kscreen` + LVGL + `kui`: pills, nivel, sheet |
| `assets/app_imu/` | lectura del IMU con comprobación de `NAN` |

Cada una es un proyecto ESP-IDF con `CMakeLists.txt`, `sdkconfig.defaults`,
`main/` y `appdata/`. Cópiala, cambia `project(...)` y
`KODE_APP_MANIFEST(...)`, y ejecuta `idf.py build`.

## Nota de versión

La skill apunta a **kode-sdk v0.1.6**. La web de docs y la plantilla oficial
todavía muestran o fijan **v0.1.5** en algunos sitios. La regla B1 del catálogo
acepta la última release o la anterior, así que ambas pasan. Los cambios que
rompen código —pines J3 `1–14` vs `IO8–IO21`, firmas HTTP, límites NFC y audio—
están en [`references/versions.md`](references/versions.md).

## Validar

```bash
bash scripts/validate.sh                # metadatos, enlaces, JSON/YAML, scripts
bash scripts/check-upstream.sh          # últimas releases, pin de la plantilla, docs
bash scripts/package.sh                 # ZIP + tar.gz + Markdown único
```

Las cuatro plantillas se comprobaron con
`gcc -fsyntax-only -Wall -Wextra -Werror` contra los headers reales de v0.1.6 y
LVGL 9.6. Un `idf.py build` completo necesita ESP-IDF 6.1 y se hace en el Mac;
ver `references/project-setup.md`.

## Licencia

GPL-3.0-or-later. Las plantillas llevan el mismo SPDX que la plantilla oficial
de Kode. Kode, Kode Dot, kodeOS y Kody son marcas de Kode; ver
[NOTICE.md](NOTICE.md).

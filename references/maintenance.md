# Mantenimiento de la skill / Skill maintenance

[Índice local](index.md) · [Directorio oficial](official.md) · [Compatibilidad](versions.md) · [Historial](../CHANGELOG.md)

## Codex

[Uso y pruebas / Usage and tests](codex.md) · [Configuración / Configuration](../agents/openai.yaml)

Al cambiar la integración, comprueba la detección de `$kode-dot` desde una
copia extraída del ZIP y valida los dos README. Conserva `agents/openai.yaml`
en ambos archivos de distribución. El Markdown único sirve como consulta.

When updating Codex integration, test discovery of `$kode-dot` from an
extracted ZIP and check both READMEs. Include `agents/openai.yaml` in both
archives. The standalone Markdown is for reference.

## Qué actualizar

| Si cambia… | Revisa primero |
|---|---|
| Pantalla, sensores, alimentación o J3 | [Hardware](hardware.md), [API](standard-api.md), [pantalla](ui-and-display.md) y [recetas](recipes.md) |
| SDK, eventos o llamadas asíncronas | [Versiones](versions.md), [AO](active-objects.md), [kode_sys](kode-sys.md) y [C](c-for-kode.md) |
| Interfaz o animaciones | [LVGL](lvgl-cookbook.md) y [Kody](kody-and-assets.md) |
| Módulos externos | [Recetas de módulos](module-recipes.md), [SDK de módulos](emulator-and-modules.md) y [plantillas](../assets/README.md) |
| Entorno, consola o emulador | [Instalación](project-setup.md), [Arduino](arduino.md), [consola](console.md), [pruebas](testing-and-tools.md) y [diagnóstico](troubleshooting.md) |
| Catálogo o tratamiento de datos | [Publicación](publishing.md) y [seguridad](power-and-security.md) |

## 1. Comprobar sin modificar

Desde la raíz, ejecuta `bash scripts/check-upstream.sh`. El comando compara las versiones
publicadas y el pin de la plantilla con [LAST_VERIFIED](../LAST_VERIFIED). El comando incluye el
análisis del mapa web. Devuelve 0 si las comprobaciones pasan, 1 si hay
diferencias o fallos de páginas y 2 si no se completa una consulta de versiones
o una comprobación general. Revisa manualmente el texto de B1. Para revisar solo la documentación usa
`bash scripts/check-docs.sh`. Si una fuente aparece como “unavailable”, vuelve
a consultarla antes de marcarla como verificada. Un error 429 requiere esperar.

## 2. Revisar y regenerar

Busca el nombre de la página con `git grep -n 'device/display' -- references`.
Compara el contenido con la etiqueta del SDK que usa el proyecto. Corrige las
guías afectadas antes de aceptar cambios en el registro. Si desaparece una URL,
localiza su sustituta en el mapa y actualiza también los enlaces directos.

Solo cuando cambie la documentación oficial y hayas revisado las diferencias:

```bash
bash scripts/check-docs.sh --update
git diff -- scripts/docs-manifest.tsv
python3 scripts/docs-index.py
git diff -- references/official.md
```

El directorio se genera desde el registro. Los enlaces a repositorios y los
nombres de sección se mantienen en `scripts/docs-index.py`. Las traducciones
se emparejan por ruta. Si falta una página Markdown, comprueba la página HTML
antes de aceptar la pérdida de una huella. Revisa por separado los anclajes.

## 3. Validar y publicar

Actualiza [VERSION](../VERSION), [CHANGELOG](../CHANGELOG.md) y los datos
verificados. Para validar necesitas Python 3.8+, PyYAML y Bash.

```bash
bash scripts/validate.sh
bash scripts/package.sh
(cd dist && sha256sum -c SHA256SUMS)
python3 scripts/test-package.py
```

Si cambian plantillas o dependencias, ejecuta `bash scripts/ci-build.sh` con
ESP-IDF. El empaquetado reemplaza el directorio dist. Publica desde un commit
limpio con la etiqueta v seguida del contenido de VERSION. GitHub Actions
adjunta y verifica ZIP, tar.gz, Markdown y SHA256SUMS antes de publicar.
Consulta la [guía de CI](../ci/README.md) si queda un borrador. La prueba
local de paquetes requiere Codex CLI, Git, unzip, tar y diff.

## English quick reference

Run `bash scripts/check-upstream.sh` to compare releases and the template pin with
LAST_VERIFIED. Exit 1 flags drift or failed pages. Exit 2 flags incomplete
upstream checks. Review the printed B1 rule manually.
Review changed pages and update the linked guides before accepting a new
baseline. Run the commands in sections 2 and 3 in order. Skip section 2 when
the sitemap and hashes are unchanged. Keep release tags aligned with VERSION.

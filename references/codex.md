# Kode Dot en Codex / Kode Dot in Codex

[Español](../README.es.md) · [English](../README.md) · [Codex skills](https://developers.openai.com/codex/skills/)

## Español

1. Elige la instalación personal o por proyecto del [README](../README.es.md).
   En Codex Cloud, instala la skill en el entorno que ejecuta la tarea. Para
   compartirla mediante Git, extrae la carpeta `kode-dot` del ZIP o tar.gz en
   `.agents/skills/` del proyecto y añade sus archivos al repositorio.
   Un clon anidado conserva su propio historial y Git no incluye automáticamente su contenido.
2. Comprueba que `kode-dot/SKILL.md` cuelga directamente del directorio de
   skills y que incluye las carpetas hermanas agents, assets, references y scripts.
   El Markdown único no contiene las plantillas. Abre Codex en el proyecto,
   escribe `$` y elige Kode Dot. Si no aparece, reinicia Codex y revisa que
   la skill esté habilitada y que no haya otra copia en un directorio superior.
3. Prueba sin modificar archivos con «$kode-dot ¿Qué versión del SDK usa mi app?
   Revisa main/idf_component.yml y explica cómo compilar». Codex también puede
   elegir la skill por la descripción de la tarea. Para crear una app basta
   Python 3.8+. Para compilar consulta la [guía de ESP-IDF](project-setup.md).
   La primera compilación descarga dependencias. Para probar en la placa
   necesitas acceso al dispositivo desde el entorno de ejecución.
4. Si mantienes esta skill, abre el repositorio fuente y pide a Codex que lea
   SKILL.md. Puedes probar tus cambios locales mediante el enlace simbólico
   de abajo. Usa una carpeta de proyecto distinta del repositorio fuente.

## English

1. Choose the personal or project installation in the [README](../README.md).
   In Codex Cloud, install the skill in the task environment. To share it
   through Git, extract the ZIP or tar.gz into the project's `.agents/skills/`
   and track the extracted kode-dot folder. A nested clone has its own Git
   history and the parent repository does not automatically track its contents.
2. Check for `kode-dot/SKILL.md` immediately under the skills directory with
   agents, assets, references and scripts alongside SKILL.md. The standalone
   Markdown lacks templates. Open Codex in the project, type `$` and select
   Kode Dot. If missing, restart Codex, check that the skill is enabled and
   look for duplicate installations in parent directories.
3. Try “$kode-dot Read main/idf_component.yml and explain which SDK this app
   uses and how to build it. Make no changes.” Codex can also select the skill
   from the task description. Generation requires Python 3.8+. Follow the
   [ESP-IDF guide](project-setup.md) for builds. The first build downloads
   dependencies. Hardware tests require device access from the running environment.
4. To maintain the skill, open the source repository and ask Codex to read
   SKILL.md. Test local edits with the symlink below from a separate project.

## Comandos / Commands

Actualizar un clon limpio desde la raíz del proyecto / Update a clean clone from the project root.
For a personal install use `~/.agents/skills/kode-dot` instead.
Para la instalación personal usa `~/.agents/skills/kode-dot`.

```bash
git -C .agents/skills/kode-dot pull --ff-only
```

Enlace opcional en Linux o macOS para un proyecto sin la skill instalada.
Optional Linux or macOS link for a project without the skill installed.
Replace the example path with the absolute checkout path / Sustituye la ruta por la ruta absoluta del clon.

```bash
mkdir -p .agents/skills
ln -s /path/to/kode-dot-skill .agents/skills/kode-dot
```

Prueba manual desde la raíz del proyecto con instalación local y destino nuevo.
Manual test from the project root with a project installation and a fresh destination.

```bash
SKILL_DIR="$PWD/.agents/skills/kode-dot"
python3 "$SKILL_DIR/scripts/new-app.py" contador --template minimal_c --title "Contador" --description "Cuenta pulsaciones."
```

El generador copia una plantilla. Pide a Codex que implemente el comportamiento y lo pruebe.
The generator copies a template. Ask Codex to implement and test the behavior.

## Otros agentes / Other agents

| Agent | Personal | Project |
|---|---|---|
| OpenCode | `~/.config/opencode/skills/kode-dot/` | `.opencode/skills/kode-dot/` |
| Claude Code | `~/.claude/skills/kode-dot/` | `.claude/skills/kode-dot/` |

## Diagnósticos / Diagnostics

| Command | Español | English |
|---|---|---|
| `doctor.py` | Comprueba la terminal activa y muestra herramientas ausentes. | Check the active shell for missing tools. |
| `inspect-app.py <ruta>` | Inspecciona CMake, destino y dependencias sin ejecutar la app. | Inspect CMake files, target and dependencies without running the app. |
| `audit.py` | Valida la skill y consulta versiones y documentación. | Validate the skill and check releases and documentation. |

Los tres aceptan `--json`. El código 0 indica éxito, 1 indica hallazgos y
2 indica una comprobación incompleta o argumentos incorrectos. Una versión
distinta puede seguir siendo compatible. La inspección requiere PyYAML.
La auditoría requiere Bash y permite `--offline` para omitir consultas externas.

All three accept `--json`. Exit 0 means success, 1 reports findings and 2
indicates an incomplete check or invalid arguments. A different version can
still be compatible. Inspection requires PyYAML. Auditing requires Bash and
accepts `--offline` to skip external checks.

> $kode-dot Previsualiza una app de movimiento llamada nivel con la plantilla imu. No escribas archivos.

> $kode-dot Diagnose the first build error in this app and preserve its SDK pin.

> $kode-dot Compara el SDK actual con v0.1.6 y explica qué cambios requiere la migración antes de editar.

> $kode-dot Add a reset button to this counter without changing its renderer.

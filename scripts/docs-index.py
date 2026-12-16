"""Generate the bilingual official directory from the reviewed sitemap baseline."""
import argparse
import re
from collections import defaultdict
from pathlib import Path
from urllib.parse import urlsplit

root = Path(__file__).resolve().parents[1]
refs = root / "references"
target = refs / "official.md"
base = "https://docs.kode.diy"
sections = {
    "": "Portal", "start": "Primeros pasos / Getting started",
    "build": "Compilar y cargar / Build and flash",
    "device": "Kode Dot · Componentes / Components",
    "modules": "Módulos / Modules", "hardware": "Esquemas / Schematics",
    "ecosystem": "Ecosistema / Ecosystem", "sdk": "SDK",
    "sdk/kaos": "KAOS · Servicios / Services", "sdk/kdrv": "KDRV · Drivers",
    "internals": "KodeOS", "internals/gui": "KodeOS · Interfaz / GUI",
}
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--check", action="store_true", help="Fail on stale output without writing")
args = parser.parse_args()
groups = defaultdict(lambda: defaultdict(dict))
allowed = set()
for line in (root / "scripts/docs-manifest.tsv").read_text().splitlines():
    if not line or line.startswith("#"):
        continue
    url, digest, size, source = line.split("\t")
    if not re.fullmatch(r"https://docs\.kode\.diy/[a-zA-Z0-9_/-]*", url) or url in allowed:
        parser.error(f"Invalid or duplicate URL: {url}")
    allowed.add(url)
    if source != "-":
        if not re.fullmatch("[0-9a-f]{64}", digest) or int(size) < 1:
            parser.error(f"Invalid hash or size: {url}")
        allowed.add(base + source)
    path = urlsplit(url).path.strip("/")
    lang = "ES" if path == "es" or path.startswith("es/") else "EN"
    if lang == "ES":
        path = path[2:].strip("/")
    group, _, page = path.rpartition("/")
    groups[group][page or "home"][lang] = url

lines = ["# Kode Dot · Documentación oficial / Official documentation", "",
         "Generado desde [el registro de páginas](../scripts/docs-manifest.tsv). "
         "Un guion indica que el mapa oficial no incluye esa traducción.", "",
         "Generated from the reviewed sitemap. A dash means no listed translation.", "",
         "[Guías locales / Local guides](index.md) · [Mantenimiento / Maintenance](maintenance.md)", "",
         "## Código fuente / Source code", ""]
for label, repos in [
    ("Plataforma / Platform", "KodeOS kode-sdk kode_slave_c5 arduino-esp32"),
    ("Aplicaciones / Apps", "kode-app-template kode-apps kode-emu"),
    ("SDK de módulos / Module SDKs", "kode-camera-sdk kode-mesh-sdk kode-robotics-sdk kode-fck-sdk"),
]:
    lines.append("- **" + label + "** · " + " · ".join(
        f"[{repo}](https://github.com/kodediy/{repo})" for repo in repos.split()))
for group in sorted(groups, key=lambda g: list(sections).index(g) if g in sections else len(sections)):
    lines.extend(["", "## " + sections.get(group, group), "",
                  "| Página / Page | ES | EN |", "|---|---|---|"])
    for page, urls in sorted(groups[group].items(), key=lambda row: (row[0] != "overview", row[0])):
        links = [f"[{lang}]({urls[lang]})" if lang in urls else "—" for lang in ("ES", "EN")]
        lines.append(f"| `{group + '/' if group else ''}{page}` | " + " | ".join(links) + " |")
content = "\n".join(lines) + "\n"
if args.check:
    if not target.exists() or target.read_text() != content:
        parser.error("Stale references/official.md. Run python3 scripts/docs-index.py")
    errors = []
    for path in [*root.glob("*.md"), *refs.glob("*.md"), *root.glob("assets/**/*.md"), *root.glob("ci/*.md")]:
        if path.name == "CHANGELOG.md":
            continue
        for url in re.findall(r'https://docs\.kode\.diy(?:/[\w./*-]*)?', path.read_text()):
            if (url.rstrip(".") if url != base else base + "/") not in allowed:
                errors.append(f"{path.name}: outside baseline: {url}")
    if errors:
        parser.error("\n".join(errors))
else:
    target.write_text(content, encoding="utf-8")
print(f"Official directory: {sum(len(v) for pages in groups.values() for v in pages.values())} URLs")

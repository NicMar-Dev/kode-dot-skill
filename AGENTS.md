# Working on kode-dot-skill in Codex

This checkout contains the skill source. Read [SKILL.md](SKILL.md) for Kode Dot
tasks. Resolve bundled files from this directory. Keep generated apps in a
separate workspace directory unless the task specifically changes a template.

For skill changes, keep the English and Spanish READMEs aligned. Preserve the
name `kode-dot` in the frontmatter and the invocation in `agents/openai.yaml`.
Follow [maintenance](references/maintenance.md) for SDK or documentation updates.
Run `bash scripts/validate.sh` with Python 3 and PyYAML. For distribution changes
run `bash scripts/package.sh` (replaces dist/) and verify the extracted archives.
For firmware changes build the affected template with ESP-IDF 6.1.1 using
`bash scripts/ci-build.sh <template>`. Report which checks actually ran.

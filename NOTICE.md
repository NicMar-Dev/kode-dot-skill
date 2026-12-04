# Notice and attribution

## AI-assisted

This repository was assembled and checked by an AI agent (OpenCode, model
DeepSeek V4.1 Flash) from public Kode sources. It is an independent,
community-style artifact, **not an official Kode product**, and it is not
endorsed by Kode unless Kode says so separately.

Treat every pin, address, limit and call as something to verify against the
SDK tag and the board. The AI can be wrong; the headers and `help` output are
the authority.

## Sources

- Documentation: <https://docs.kode.diy>, including `/agents.md`, `/build/*`,
  `/device/*`, `/sdk/*`, `/internals/*` and `/modules/*`.
- SDK: <https://github.com/kodediy/kode-sdk>, tag v0.1.6.
- Template: <https://github.com/kodediy/kode-app-template>.
- KodeOS: <https://github.com/kodediy/KodeOS>.
- Emulator: <https://github.com/kodediy/kode-emu>.
- Catalog rules: <https://github.com/kodediy/kode-apps/blob/develop/RULES.md>.

The text paraphrases and summarises those sources; it does not copy the
documentation wholesale.

## Trademarks

Kode, Kode Dot, kodeOS and Kody are trademarks of Kode. The names are used
here only to describe compatibility. No logo or brand asset is included.

## Licence

The skill text, scripts and templates are released under the GNU General
Public License, version 3 or later (`GPL-3.0-or-later`), the same licence as
Kode's SDK and app template. See [LICENSE](LICENSE).

The templates' C files carry the SPDX header:

```text
/* SPDX-License-Identifier: GPL-3.0-or-later */
```

The documentation this skill summarises remains the property of its authors
and is subject to its own terms.

## No warranty

The skill is provided as is, without warranty of any kind. Flashing firmware
can erase a board; follow the safety rules in `SKILL.md` and never use
`idf.py erase-flash` as a troubleshooting step.

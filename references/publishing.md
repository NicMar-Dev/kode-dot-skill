# Packaging and publishing

Source: <https://docs.kode.diy/ecosystem/marketplace>, [internals/apps-region](https://docs.kode.diy/internals/apps-region),
`https://github.com/kodediy/kode-apps/blob/main/RULES.md`,
`https://docs.kode.diy/agents.md`.

An app is published as a built `.bin` plus metadata. The catalog reviews and
runs it on a real Kode Dot before it appears on `apps.kode.diy`.

## What goes in the repository

```text
kode-app-<name>/
├── CMakeLists.txt              project(<name>), PROJECT_VER, target
├── sdkconfig.defaults          app's own config only
├── ram_budget.txt              internal-RAM budget
├── main/
│   ├── CMakeLists.txt
│   ├── idf_component.yml       SDK pin(s), all same tag
│   ├── app_main.c              KODE_APP_MANIFEST + kode_init()
│   └── app_ao.c/.h             optional
├── appdata/
│   ├── app.json                colour, description, icon path
│   ├── icon.png                square, opaque, 512–4096 px
│   ├── screenshots/1.png …     exactly 410 × 502, 1–4 files
│   └── store.md                marketplace page text
├── README.md
└── LICENSE                     GNU GPL v3, unchanged
```

## `appdata/app.json`

```json
{"kode": "1", "color": "#028AC2", "description": "An empty app to start from."}
```

- `kode` must be exactly `"1"`.
- Values are ASCII strings only.
- `color` is `#RRGGBB`.
- `description` ≤ **52 characters**; it is the line kodeOS shows under the
  icon.
- `icon` is optional and relative; by default the board uses `icon.png`,
  `icon.jpg` or `icon.k64`.
- The name, categories and version come from the manifest and the build, not
  from this file.
- The board stores metadata as `/storage/.kode/appsdata/<project>/` with
  `app.json` + `icon.k64` (128×128 RGB565 + alpha, or 64×64).

## Icon

- Square and **opaque** (no transparency), **512–4096 px** for the marketplace
  upload.
- The board converts it to 128×128 (or 64×64) `.k64`.
- An app without an icon shows a generic glyph; the catalog expects one.

## Screenshots

- **1–4 PNG files**, exactly **410 × 502**.
- Take them with `kcli.py screenshot` on a real board, or upload images.
- In `appdata/screenshots/`, named in display order.
- They are the app page's gallery and the README's row; the catalog rejects
  wrong dimensions.

## `appdata/store.md`

The marketplace page body, **200–2,000 characters**:

- What the app does, what it shows, how it is used, what it needs besides the
  Dot.
- Markdown subset only: `**bold**`, `*italic*`, `` `code` ``, lists.
- Headings, links, images and raw HTML are stripped/refused.

Branch note (Dec 2026): `RULES.md` on `main` requires `store.md` (A7); the
`develop` branch, which is the repository default, drops A7. Check the branch
the catalog is using. Shipping `store.md` is harmless and useful either way.

## README

Use `README.app.md` as the template, then `git mv -f README.app.md README.md`.
Order:

1. Title, one-sentence purpose, screenshots row.
2. **What you need** — Dot, module, SD card, Wi-Fi, second device.
3. **Using it** — install, first start, screens, buttons, how to go home.
4. **What it does** — one bullet per feature.
5. Optional **Not there yet**.
6. `---` then developer material: build, install, console verbs, tested, numbers.

## Versioning and licence

- `set(PROJECT_VER "MAJOR.MINOR.PATCH")` before `project()`, raised for every
  published version. To revert code, publish a higher version.
- `LICENSE` must be the full GNU GPL v3 text, unchanged.
- Every published SDK dependency must be a released tag from
  `https://github.com/kodediy/kode-sdk.git`, all at the same tag. Current
  `RULES.md` (B1) accepts the newest published release **or the one before
  it**; do not use an unreleased `develop` commit. A module SDK listed in
  `kode-apps/tools/module_sdks.txt` is the one exception: its own repository,
  one published tag.

## RAM budget

Keep `ram_budget.txt`; the catalog runs:

```bash
<kode-sdk>/tools/check_ram.sh build/<app>.elf ram_budget.txt
```

- `static_max` is the SDK's ceiling; an app never raises it.
- Every internal-RAM data symbol ≥2048 bytes needs a line with its source file
  and maximum.
- The app's own AO stack goes here (`s_stack app_ao.c 8192`).
- A worker stack is PSRAM and needs no line.
- After the heaviest path, `test component=mem` must pass (64 KB internal heap
  floor) on the board.

For a simple screen app that deleted `app_ao.c`, replace the template's
`s_stack` line with:

```text
lv_global lv_init.c 17408
```

An LVGL app that keeps its AO keeps `s_stack app_ao.c 8192` **and** adds
`lv_global lv_init.c 17408`.

## Catalog rules worth knowing before coding

**Identity**

- Repo `kodediy/kode-app-<name>`; `<name>` = `project()` = 1–31 chars
  `a-z0-9_`; never `kodeos` or `c5_slave`.
- `KODE_APP_MANIFEST` declared exactly once; display name ≤31 chars; 1–4
  categories from `ai, communication, games, media, tools, wireless`.
- `appdata/` only `app.json` + icon/screenshots/store.md as specified.

**Build**

- `set(IDF_TARGET esp32p4)` before `project()`.
- SDK from the pin in `idf_component.yml`, never a submodule/`EXTRA_COMPONENT_DIRS`.
- `CONFIG_PARTITION_TABLE_CUSTOM_FILENAME="managed_components/kodediy__kbsp/partitions.csv"`.
- `CONFIG_KODEOS_BOOT_ROLE_APP=y`.
- Settings only in `sdkconfig.defaults`; no board keys.
- Radio off requires `KODEOS_RADIO=n`, `ESP_HOSTED_ENABLED=n`, `BT_ENABLED=n`.
- An app calling `kode_mqtt_*` sets `CONFIG_KODEOS_CHANNEL=n`.
- `.bin` ≤8 MiB (catalog); the cable mailbox is ~6 MB.
- Building with the ESP-IDF version of the pinned SDK release.

**Runtime**

- Nothing posted before `kode_init()` returns.
- No blocking call in an AO; worker stack ≥8192 B; jobs never touch flash/NVS.
- Never drive an SDK-owned device; J3 is the app's.
- Subscribe first, then request state.
- App signals from `MAX_SIG`, posted not published.
- No `esp_ota_*`, no direct flash write.
- No secrets in NVS.
- `QACTIVE_START` after `QActive_setAttr(..., TASK_NAME_ATTR, ...)`.

**Interface**

- Build with kui components/styles/tokens.
- Nothing in the 114 px corners; rows within y 53–448, 18 px sides.
- Only a tap acts; >10 px travel is not a tap.
- Destructive actions ask then confirm; explain greyed-out states.
- BOT hold always returns to KodeOS.
- 1–4 screenshots at 410 × 502.

**Security**

- `gitleaks` over the whole history; no credentials, ever.

Run the catalog's own checks after building (from a `kode-apps` checkout):

```bash
python3 tools/check_app.py check \
  --app ../kode-app-<name> --catalog . --build ../kode-app-<name>/build \
  --sdk <kode-sdk checkout at your pin> --kappdata-dir <KodeOS>/tools \
  --releases releases.json --secrets-report gitleaks.json
```

## Upload and review flow

1. Sign in at <https://apps.kode.diy> and have the Kode Dot on your account.
2. **Add new app** → upload the `.bin`, name, version, description, category,
   square icon, up to five screenshots, "You will need" extras, optional GitHub
   repo.
3. **Save as draft** or **Submit for review**.
4. Draft states: *Only you* → *You and your friends* → *Submit for review*.
5. Review tries the app on a real Dot. Outcomes:
   - **Draft** — not sent.
   - **In review** — no edits; may withdraw.
   - **Changes requested** — note on the card; fix and resubmit.
   - **Published** — in the catalog.
   - **Published · update in review** — previous version stays live.
   - **Unpublished** — removed by Kode.
6. Any change to a published app (even text/icon) goes through review again.

## Installing for testers

- First install over USB-C (data cable) or Bluetooth from Chrome/Edge on
  `apps.kode.diy`.
- After adding the Dot to the account and Wi-Fi, installs can go over Wi-Fi.
- From a phone: **Kode DIY** (App Store) / **Kode** (Google Play), pair with the
  6-digit code.

## Recovering KodeOS

If a non-template project overwrote KodeOS, reinstall it from
[ecosystem/marketplace#recover-kodeos](https://docs.kode.diy/ecosystem/marketplace#recover-kodeos). **This erases the whole device** —
apps, settings and storage. Never use `idf.py erase-flash` as a shortcut.

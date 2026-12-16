# Testing, emulator and bench tools

Source: [internals/host-tests](https://docs.kode.diy/internals/host-tests), [internals/bench-tools](https://docs.kode.diy/internals/bench-tools), [internals/test-pipeline](https://docs.kode.diy/internals/test-pipeline),
`kode-emu/docs/GUIDE.md`, `kode-sdk/tools`.

## The fastest loop: `kode-emu`

```bash
kode-emu run .                       # build, boot, open the window
kode-emu run --no-open .             # no window; prints the page address
kode-emu build .                     # only build; prints out/<app>.bin
kode-emu install .                   # build + install into a running kodeOS
kode-emu review build/<app>.bin --kodeos <KodeOS> --out review/
```

- `run` builds a copy in its cache; your folder is not modified.
- The terminal is the Dot's console: type `help`.
- Wi-Fi is the open network `kode-emu`; behind it is the computer's connection.
- `run --exit-on-crash` exits non-zero if the firmware crashes.
- `kmirror.py -p PORT --open` shows a real board's glass live in a browser
  tab (click is a tap); `-p` or `--ble` picks the link.
- `review` is headless: fresh kodeOS, install, scenario, verdict.

### A review scenario

```json
{
  "timeout_s": 300,
  "settle_s": 5,
  "network": "none",
  "wifi": false,
  "sd": false,
  "home_reset": true,
  "forbid": ["E \\(\\d+\\) mytag"],
  "steps": [
    { "expect_console": "UI built", "timeout_s": 30 },
    { "button": "top", "hold_ms": 150 },
    { "tap": [205, 250] },
    { "wait": 2 },
    { "screenshot": "after_top" }
  ]
}
```

`review` writes `verdict.json`, `console.log`, `kodeos.png`, `app.png`,
`home.png` and the scenario screenshots. Exit code 0 = pass, 1 = a check
failed, 2 = it could not run.

## On the board: `test component=…`

The console's `test` verb walks the self-test table. `test component=mem`
checks the internal heap floor (64 KB, no refused allocation); run it after the
app's heaviest path. `test component=display` exercises the panel and ends with
`DISPLAY_REPAINT_SIG`. `test component=compose` checks the PPA paths.
`test component=all` is the E5 factory test and needs `KODE_TEST_DOT`.

## Host tests and static checks

From a kode-sdk checkout:

```bash
tools/host_tests.sh                 # 2,700+ Unity/CMock cases, Linux target
tools/host_tests.sh --sanitize      # ASan + UBSan
tools/check_layers.sh               # include rules
tools/check_misra.sh build/compile_commands.json <baseline> components
```

From an app build:

```bash
<kode-sdk>/tools/check_ram.sh build/<app>.elf ram_budget.txt
```

The catalog's `cstyle.py` fixes E6/E7:

```bash
python3 tools/cstyle.py blocks FILE
python3 tools/cstyle.py yoda FILE
python3 tools/cstyle.py lint FILE
```

## `kcli.py` (KodeOS repository, `tools/`)

```bash
python3 tools/kcli.py -p PORT ping
python3 tools/kcli.py -p PORT cmd "app_list"
python3 tools/kcli.py -p PORT --settle 5 install build/<app>.bin --dst app
python3 tools/kcli.py -p PORT --steal --settle 5 screenshot -o shot.png
python3 tools/kcli.py -p PORT file-get NAME -o FILE
python3 tools/kcli.py -p PORT file-put LOCAL REMOTE
python3 tools/kcli.py -p PORT appdata put <project> ./appdata
python3 tools/kcli.py -p PORT config
```

- Opening the cable port **resets the board**; a loop of separate calls tests
  a board that just rebooted. Put related commands in one `cmd` session.
- An app adopted from the mailbox holds a sticky request; opening the port
  keeps it. Hold BOT + LEFT ~1 s to return to kodeOS first.
- `screenshot` over the cable shows the freshly booted screen; `kble.py
  screenshot` does not reset (about 22 s), `kcli.py --steal --settle 5
  screenshot` is about 3 s.

## Logs and crashes

- `idf.py -p PORT monitor`; leave with `Ctrl+]`.
- `ps` shows tasks, priorities and stack high-water marks.
- A QP assert names the AO task if `TASK_NAME_ATTR` was set.
- `idf.py -p PORT coredump-info` reads the 128 KB dump at `0xC20000`; it needs
  the ELF of the image that crashed.
- Clear a dump with `esptool erase-region 0xC20000 0x20000`.

## Definition of done

1. `idf.py build` clean; `check_ram.sh` passes.
2. `kode-emu review` verdict `ok` (or a board run of every screen).
3. `test component=mem` after the heaviest path.
4. Back + Left returns to kodeOS; the app does not trap the user.
5. Screenshots are 410 x 502; icon is square and opaque.
6. No secrets in NVS, logs or the repository.

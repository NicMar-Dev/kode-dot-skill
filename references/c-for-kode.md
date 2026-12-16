# C for the kode SDK

Source: `kode.h` / `kode_sys.h` v0.1.6, [sdk/design-rules](https://docs.kode.diy/sdk/design-rules),
[internals/memory-budget](https://docs.kode.diy/internals/memory-budget), `kode-apps/RULES.md` (section E).

This is not a C course. It is the C dialect the Kode Dot expects, the traps
that cost time on this board, and the style the catalog checks.

## The style the catalog enforces

| Rule | What it means |
|---|---|
| E1 | Everything in English, ASCII only in sources and build files |
| E2 | Line 1: `/* SPDX-License-Identifier: GPL-3.0-or-later */`, then a `/** @file ... @brief ... */` block |
| E3 | Header guard `NAME_H_`, closed with `#endif /* NAME_H_ */`, and an `extern "C"` block |
| E4 | Sections separated by `/* ---- Calls ---- */` |
| E5 | Every function has `@brief`, `@param` per argument, `@return` if it returns |
| E6 | Brace on its own line; `} else` split; `( cond )` spacing; parentheses in compound conditions |
| E7 | Constant on the left: `NULL == p`, `0U < n` |
| E8 | No ternary operator; use `if` / `else` |
| E9 | Sized types (`uint8_t`, `uint16_t`, `uint32_t`, `size_t`), never plain `int`/`unsigned`/`long` except where an ESP-IDF API or `printf` needs one |
| E10 | No magic numbers: a named `#define` with a comment |
| E11 | `snake_case`; module prefix on public names; `_t` on types; file statics start with `s_`; `TAG` is `"module.sub"` |
| E12 | A `.c` includes its own header first, then `<std...>`, ESP-IDF, project |
| E13 | An ignored `kode_status_t` is cast to `(void)`; unchanging pointers are `const` |
| E14 | Comments say why, not history |
| E15 | Four spaces, no tabs |
| E16 | Markdown: one line per paragraph and bullet |

The catalog's `tools/cstyle.py` fixes E6 and E7:

```bash
python3 tools/cstyle.py blocks FILE
python3 tools/cstyle.py yoda FILE
python3 tools/cstyle.py lint FILE
```

## Types and arithmetic

- Use `uint8_t`, `uint16_t`, `uint32_t`, `int32_t`, `size_t`, `bool`, `float`.
  `int` only for `printf`/ESP-IDF boundaries, and cast explicitly.
- `kode_color_t` is `uint32_t` `0xRRGGBB`; `kode_rgb()` builds one.
- `kode_status_t` is the result of anything that can fail (see below).
- QP signals are `enum_t`; your own start at `MAX_SIG`.
- Compare constants on the left. No ternary. Parenthesise compound conditions.
- Avoid implicit narrowing: `(uint8_t)value`, `(int32_t)count`.
- `float` is fine on the P4, but do not put it in a tight per-pixel loop if an
  integer fixed-point version is easy.

## Memory: internal RAM is the scarce one

The P4 has **640 KB of internal RAM** and **32 MB of PSRAM**. Internal RAM is
for stacks, DMA buffers, the radio and the kernel; PSRAM is for pixels,
pictures, LVGL objects and large buffers.

| Thing | Where it lives | Rule |
|---|---|---|
| Task/AO stacks | Internal | keep them named and sized; `ram_budget.txt` |
| Worker stacks | PSRAM | a worker job must not touch flash/NVS |
| LVGL heap | PSRAM | `kui_mem.c` hooks; never fall back to internal |
| Framebuffers | PSRAM | ~402 KB each; partial buffers 41 KB |
| Big arrays | PSRAM | `khal_alloc_psram()`, not `static` |
| Small state | Internal | a few hundred bytes is fine |

- A data symbol ≥2048 bytes in internal RAM needs a line in `ram_budget.txt`.
- Prefer `static` state in the AO struct for small values; use PSRAM for
  buffers that grow.
- No VLAs and no large local arrays: the stack is 8 KB unless you raise it.
- Cache lines are 64 bytes; PPA output sizes must be multiples of 64.
- After the heaviest path, `test component=mem` must keep a 64 KB internal
  heap floor.

## Strings and buffers

- Use `snprintf()` and check the return value. A truncated path or label is a
  bug, not a detail.
- Limits are named: `KODE_WIDGET_TEXT_MAX` (128), `KODE_FILE_PATH_MAX` (91),
  `KODE_FILE_WRITE_PATH_MAX` (87), `KODE_PRINT_MAX` (200), `KODE_TAG_ID_MAX`
  (32), `KODE_NFC_TAG_DATA_MAX` (255 in v0.1.6).
- `kode_error()` returns a pointer valid until the task's next `kode.h` call.
  You may pass it directly as an argument: `kode_print("no file: %s",
  kode_error())` reads it before the call. Copy it into your own buffer if you
  need it after another `kode_*` call.
- Never `strcpy`, `strcat` or `sprintf` into a fixed buffer.
- A path has no leading `/`, no `.` or `..`, and uses `sd/` or `flash/`.

## Errors: four shapes

| Return | Meaning | Check with |
|---|---|---|
| `bool` | worked / did not | `if (!call)` + `kode_error()` |
| `kode_status_t` | nine-value result | `KODE_OK == rc` |
| `float` (IMU/mag) | `NAN` on failure | `isnan(value)` |
| pointer/struct | `NULL` or `ok == false` | null/`ok` check |

- `KODE_DENIED` is often "busy, bad argument or owner not built": wait and
  retry, do not treat it as fatal.
- `KODE_NO_RESOURCES` means the owner's queue or a pool is full.
- `KODE_TIMEOUT` means the far end did not answer; the operation may have
  happened.
- Cast an intentionally ignored result to `(void)`, e.g.
  `(void)kode_led_off();`.
- Log the reason on failure; a silent `false` is the most expensive bug.

## FreeRTOS and concurrency

- `kode.h` calls block; call them from `app_main()` or a task, never from an
  ISR or an AO.
- An AO never blocks; use `kode_sys_*` or a worker.
- A worker job has a PSRAM stack: **no flash, partition, NVS or
  `kode_sys_nvs_get()`**, and no `kode_setting_*`.
- ISR code posts a static event with `kqp_post_from_isr()` and returns.
- `volatile` is for variables an ISR writes; it is not a lock.
- Protect multi-word shared state with a queue or a critical section, not with
  hope.
- Priorities: app AO at `KODE_PRIO_USER_LOW` (1), renderer at
  `KODE_PRIO_USER_GUI` (3); never take an SDK owner's level.

## Logging and printing

```c
#define TAG "app.ao"

KLOG_D(TAG, "value %lu", (unsigned long)value); /* debug   */
KLOG_I(TAG, "up");                              /* info    */
KLOG_N(TAG, "ready");                           /* notice  */
KLOG_W(TAG, "busy");                            /* warning */
KLOG_E(TAG, "failed: %s", kode_error());        /* error   */
kode_print("user-visible line");                /* console, ≤199 bytes */
```

- `KLOG_*` is compiled by level; a shipped app can drop info with
  `CONFIG_KLOG_MAXIMUM_LEVEL_WARN=y`.
- `kode_print()` is the app's own line, shown whatever the log filter says
  (unless the log is off). It is not a debugger.
- Never log secrets; NVS is readable by anyone with the board.

## Build and optimization

- The template builds at ESP-IDF's default `-Og` (debuggable, slow).
- For compute-heavy frames add to `sdkconfig.defaults`:

```text
CONFIG_COMPILER_OPTIMIZATION_PERF=y
```

- A new Kconfig option is not picked up by `idf.py build`; run
  `idf.py reconfigure` and check `grep CONFIG_X sdkconfig`.
- After changing `sdkconfig.defaults` or a dependency pin, delete `sdkconfig`
  (and `dependencies.lock` for pins) and build again.
- Do not copy board facts (flash, PSRAM, cache) into `sdkconfig.defaults`.
- A UART on J3 loses bytes during flash writes unless
  `CONFIG_UART_ISR_IN_IRAM=y`.
- LEDC timers must be clocked from the PLL on this P4 revision:
  `.clk_cfg = LEDC_USE_PLL_DIV_CLK`.

## Debugging on the board

| Tool | Use |
|---|---|
| `idf.py -p <port> monitor` | the console; leave with `Ctrl+]` |
| `ps` | tasks, priorities, stack high-water marks |
| `watch` | the AO supervisor's slow-step warning |
| `test component=mem` | internal heap floor after the heaviest path |
| `screenshot` | a BMP of the glass, if `KODEOS_SCREENSHOT=y` |
| `kode-emu review` | headless boot + scenario + verdict, no board |
| backtrace | names the AO task if `TASK_NAME_ATTR` was set |

A crash that prints `assert failed: xQueueGenericSend` usually means something
posted to an AO before `kode_init()` returned, or an AO blocked and its queue
filled.

## C checklist before calling it done

1. `kode_init()` is the first call in `app_main()`.
2. No `kode.h` call in an AO or ISR.
3. Every buffer has a named maximum and a `snprintf`/bounds check.
4. Every failure is logged or deliberately `(void)`.
5. No plain `int` in a public type; no ternary; constants on the left.
6. No VLA, no 4 KB local array, no secret in NVS.
7. Worker jobs touch no flash/NVS.
8. `KLOG_*` with a `TAG`; no `printf`.
9. `sdkconfig.defaults` has only app settings.
10. `idf.py build` clean; `test component=mem` on the board.

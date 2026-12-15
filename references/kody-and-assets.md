# Kody, Lottie and Kody's pack

Source: <https://docs.kode.diy/sdk/kui>,
<https://docs.kode.diy/internals/gui/kody-pack>,
<https://docs.kode.diy/sdk/design-rules>,
<https://github.com/kodediy/kode-sdk/blob/v0.1.6/components/kui/kody/include/kui_kody.h>,
<https://github.com/kodediy/kode-sdk/blob/v0.1.6/components/kui/kody/include/kui_kody_anchor.h>,
<https://github.com/kodediy/kode-sdk/blob/v0.1.6/components/kui/kody/include/kui_kody_anims.h>,
<https://github.com/kodediy/kode-sdk/blob/v0.1.6/components/kui/pack/include/kui_pack.h>,
`components/kui/CMakeLists.txt`, `components/kui/tools/kodygen.py`,
`components/kui/kody/pack/kode.json` at **kode-sdk v0.1.6**; and
<https://github.com/kodediy/KodeOS/blob/v0.1.6/components/kgui/kgui_assets.c>,
`components/kgui/kgui_assets.h`, root `CMakeLists.txt`, `tools/kcli.py`,
`tools/kpayload.py` at **KodeOS v0.1.6**. Reviewed 2026-12-15.

For the rest of `kui` (components, styles, fonts, tokens, glass) and the LVGL
lifecycle, read `references/ui-and-display.md` and
`references/lvgl-cookbook.md`.

## What Kody is

**Kody** is the Kode Dot's character. Its animations are **Lottie** files drawn
by `lv_lottie` over **ThorVG** on LVGL's thread. `kui` provides:

- the player (`kui_kody.h`, `kui_kody.c`);
- anchor arithmetic (`kui_kody_anchor.h`);
- a generated built-in clock scene (`kui_kody_anims.h`);
- the pack reader and validator (`kui_pack.h`, `kui_pack.c`);
- the official pack (`kody/pack/kode.json` and 70 `.json.z` files).

`kui_pack` is a **C library**, not a CLI: it parses `kode.json`, enforces the
manifest and Lottie limits, and answers lookups. It does not read files, choose
a medium, inflate files or install anything. KodeOS's `components/kgui/kgui_assets.c`
does that orchestration; an app that wants its own animations uses the player
directly (or calls `kui_pack` itself).

## Kody player (`kui_kody.h`)

The player and its built-in scenes exist only when **all three** LVGL options
are on (see [Kconfig and CMake](#kconfig-and-cmake)). Without them
`kui_kody.c` compiles to nothing and a call fails at link time.

```c
typedef struct {
    const uint8_t *zlib;     /* zlib stream, or plain JSON when deflated=false */
    uint32_t       zlib_len; /* bytes in zlib */
    uint32_t       json_len; /* bytes the JSON has / inflates to */
    uint16_t       w, h;     /* canvas, px; must equal the player's */
    uint16_t       frames;   /* op - ip */
    uint8_t        fps;      /* design rate, normally 30; 1..60 for a pack */
    uint8_t        anchor;   /* frames between anchor poses; 0 = none */
    bool           deflated; /* true: zlib is a zlib stream; false: raw JSON */
} kui_kody_anim_t;
```

| Call | Semantics |
|---|---|
| `lv_obj_t *kui_kody_create(lv_obj_t *parent, uint16_t w, uint16_t h)` | Create a player for one canvas size, named `kody_#`, transparent and non-clickable/non-scrollable. No draw buffer is taken until the first play. Returns `NULL` when a size is 0 or state allocation fails. |
| `bool kui_kody_play(lv_obj_t *k, const kui_kody_anim_t *a, bool loop)` | Play from frame 0, dropping whatever played, queued or stopped. Inflates, parses and rasterises frame 0 before returning. A one-shot holds its last frame. `false` for a different canvas, allocation failure, bad data, or NULL; a failed start leaves the player empty. |
| `void kui_kody_then(lv_obj_t *k, const kui_kody_anim_t *next, bool loop)` | Queue `next` for the end of the current pass (a one-shot hands over instead of holding; a loop hands over at its last frame). With nothing playing or a one-shot holding, starts at once. A second call replaces the first. A pending reaction plays first. |
| `bool kui_kody_react(lv_obj_t *k, const kui_kody_anim_t *r)` | Play one reaction at the loop's next anchor, then resume the loop there. Needs a loop playing, one reaction at a time. On an anchor it starts at once; it also wakes a paused/frozen player. False for NULL, wrong canvas, no loop playing, a reaction already waiting/playing, or allocation/inflate failure. |
| `void kui_kody_freeze(lv_obj_t *k)` | Stop on the loop's next anchor; at once when on one or when the loop has no anchors. A waiting reaction plays first. |
| `void kui_kody_pause(lv_obj_t *k)` | Stop now, on the frame on the glass. Queue/reaction stay. |
| `void kui_kody_resume(lv_obj_t *k)` | Continue from where it stopped; lifts pause/freeze. A held one-shot stays held. |
| `void kui_kody_stop(lv_obj_t *k)` | Drop current, queued, waiting reaction and return loop, delete the internal Lottie child. The `kody_#` player and its draw buffer remain until the player object is deleted; play again with `kui_kody_play()`. After this the caller may free animation data. NULL is safe. |
| `bool kui_kody_is_still(lv_obj_t *k)` | True when frozen, paused, holding a one-shot end, or empty (nothing rasterises). A hidden/off-screen player is not still. |
| `bool kui_kody_is_reacting(lv_obj_t *k)` | True while a reaction waits for its anchor or plays. |
| `bool kui_kody_reaction_plays(lv_obj_t *k)` | True only once the reaction has begun to play (past its anchor wait). |
| `uint16_t kui_kody_next_anchor(uint16_t frame, uint16_t anchor, uint16_t frames)` | First anchor strictly after `frame`, wrapping to 0 past the last; with `anchor=0` returns `frames-1`; with `frames=0` returns 0. |
| `bool kui_kody_crossed(uint16_t prev, uint16_t now, uint16_t target, uint16_t frames)` | Whether a playhead step `prev -> now` passed or landed on `target`, wrapping across the end of the pass. |

Player rules that matter:

- A player accepts only animations with its own `w x h`; make one player per
  canvas size (scene `410 x 334`, empty `410 x 369`, cards `410 x 160`,
  loading `264 x 264`).
- Switches happen only on an anchor or the last frame of a pass. **Anchors**
  are frames with the same pose as frame 0, spaced every `anchor` frames; a
  reaction starts and ends on one.
- The first play, a hand-over, a reaction and a return to a loop inflate and
  parse in the LVGL thread's step (the first play also rasterises frame 0
  before returning). The JSON block is temporary; no inflated JSON stays in
  memory while the animation plays.
- Descriptors must stay valid until `kui_kody_stop()` (or the player is
  deleted); a descriptor points to its `zlib`/JSON bytes, and the player keeps
  pointers to descriptors it was given. KodeOS's `kgui_assets` keeps loaded file
  blocks in PSRAM and stops players before retiring a pack.
- A player that is hidden, off its screen or scrolled out of view stands on the
  last frame it drew and resumes when visible.
- A plain `.json` is passed with `deflated=false` and
  `zlib_len == json_len == byte count`. A `.json.z` is a zlib stream (RFC 1950,
  as Python `zlib.compress()` writes) passed with `deflated=true`,
  `zlib_len` = stored bytes, `json_len` = inflated bytes.

### Built-in animations

`kui_kody_anims.h` declares these descriptors (all `410 x 334`, 30 fps):

| Descriptor | Frames | Anchor | JSON inflated | Compiled in v0.1.6 `kui` `SRCS` |
|---|---:|---:|---:|---|
| `kody_reloj` | 540 | 45 | 30,623 B | yes |
| `kody_despierta_reloj` | 57 | none | 25,480 B | yes |
| `kody_reloj_te_mira` | 45 | none | 25,509 B | yes |
| `kody_reloj_mira_hora` | 45 | none | 25,069 B | no (generated and declared) |
| `kody_reloj_lee_aviso` | 90 | none | 29,007 B | no (generated and declared) |
| `kody_reloj_enchufado` | 90 | none | 29,318 B | no (generated and declared) |

The v0.1.6 `components/kui/CMakeLists.txt` adds only `kody_reloj.c`,
`kody_despierta_reloj.c` and `kody_reloj_te_mira.c` to `kody_srcs` when
`CONFIG_LV_USE_LOTTIE` is on (the fallback clock scene); the other three `.c`
files exist and are declared in the header, but referencing them without adding
their sources fails to link. The docs page describes six built-ins; the v0.1.6
checkout compiles three. The official pack is the normal source of scenes and
reactions.

### Minimal player example

Called from the LVGL thread (a `kscreen` owner or another LVGL owner after
`kscreen_open()` returned `KODE_OK`), with
`kodediy/kscreen` (which brings `kui` and LVGL) at v0.1.6:

```c
#include "kui.h"
#include "kui_kody.h"
#include "kui_kody_anims.h"

/* Build the fallback clock scene on a parent object. */
lv_obj_t *make_kody(lv_obj_t *parent)
{
    lv_obj_t *k = kui_kody_create(parent, 410U, 334U);
    if (NULL == k) {
        return NULL;
    }
    lv_obj_align(k, LV_ALIGN_BOTTOM_MID, 0, 0);

    if (!kui_kody_play(k, &kody_reloj, true)) {
        kui_kody_stop(k);
        return k;
    }
    /* Optional reaction; react() needs a loop already playing. */
    (void)kui_kody_react(k, &kody_reloj_te_mira);
    return k;
}
```

For a cold-start wake-up followed by the loop, replace the play line with
`kui_kody_play(k, &kody_despierta_reloj, false)` then
`kui_kody_then(k, &kody_reloj, true)`; wait until the loop is playing before
calling `kui_kody_react()`.

## Pack API (`kui_pack.h`)

`kui_pack.c` is the only file in the SDK that includes `cJSON.h`; it parses on
PSRAM (`khal_alloc_psram`) and checksums with `khal_crc32`. Parser arrays live
in PSRAM; free with `kui_pack_free()`.

### Constants and errors

| Constant | Value |
|---|---|
| `KUI_PACK_FORMAT` | `1` (the only manifest format accepted) |
| `KUI_PACK_MANIFEST_MAX` | 256 KiB |
| `KUI_PACK_FILE_MAX` | 64 KiB (one file as stored) |
| `KUI_PACK_JSON_MAX` | 96 KiB (one Lottie JSON inflated) |
| `KUI_PACK_MAX_DEPTH` | 32 JSON nesting levels |
| `KUI_PACK_MAX_PRECOMP` | 2 precomp levels |
| `KUI_PACK_NAME_MAX` / `KUI_PACK_FILE_NAME_MAX` / `KUI_PACK_TEXT_MAX` | 15 / 40 / 31 chars |
| `KUI_PACK_FRAMES_MAX` / `KUI_PACK_FPS_MAX` | 1800 / 60 |
| `KUI_PACK_SCENES_MAX` / `KUI_PACK_REACT_MAX` | 32 / 128 |
| `KUI_PACK_SHA256_LEN` / `KUI_PACK_ANCHOR_MAX` | 32 bytes / 255 |
| `KUI_PACK_NONE` | `0xFFFF` (no scene/file/role index) |
| `KUI_PACK_SCENE_W` x `KUI_PACK_SCENE_H` | 410 x 334 |
| `KUI_PACK_EMPTY_W` x `KUI_PACK_EMPTY_H` | 410 x 369 |
| `KUI_PACK_CARD_W` x `KUI_PACK_CARD_H` | 410 x 160 |
| `KUI_PACK_LOADING_SIDE` | 264 x 264 |
| `KUI_PACK_HOUR_LAST` / `KUI_PACK_HOUR_END` | 23 / 24 |
| `KUI_PACK_LOG_TEXT_MAX` | 40 characters of a manifest string quoted in a log line |

`kui_pack_err_t`: `KUI_PACK_OK`, `KUI_PACK_E_SIZE`, `_DEPTH`, `_JSON`, `_FORMAT`,
`_SCHEMA`, `_NAME`, `_FILE`, `_HASH`, `_CANVAS`, `_FRAMES`, `_FPS`, `_PRECOMP`,
`_MEMORY`. `kui_pack_err_word(e)` returns the word used in logs and console
records: `"ok"`, `"size"`, `"depth"`, `"json"`, `"format"`, `"schema"`, `"name"`,
`"file"`, `"hash"`, `"canvas"`, `"frames"`, `"fps"`, `"precomp"`, `"memory"`;
`"error"` for an unknown value.

### Calls

| Call | Semantics |
|---|---|
| `kui_pack_err_t kui_pack_parse(const char *text, size_t len, kui_pack_t *out)` | Parse and validate `kode.json`. Rejects empty/over-256 KiB with `size`; checks depth without recursion before cJSON; unknown keys are ignored and logged at debug; fills `out` (including `crc` CRC-32 of the manifest bytes) on success. On failure `out` owns no arrays and is safe to free. |
| `void kui_pack_free(kui_pack_t *p)` | Free arrays and zero `p`, restoring `role[] = KUI_PACK_NONE`. NULL-safe and idempotent. |
| `uint16_t kui_pack_scene_find(const kui_pack_t *p, const char *name)` | Scene index, or `KUI_PACK_NONE`. |
| `uint16_t kui_pack_file_find(const kui_pack_t *p, const char *name)` | File index, or `KUI_PACK_NONE`. |
| `uint16_t kui_pack_scene_for_hour(const kui_pack_t *p, int8_t hour)` | First `face.hours` window with `from <= hour < to`; otherwise `default_scene`. A negative hour (clock unknown) returns the default. |
| `bool kui_pack_hashed(const kui_pack_t *p)` | True only when the pack has files and **every** named file has a digest. This is the installer's precondition. |
| `void kui_pack_role_canvas(kui_pack_role_t role, uint16_t *w, uint16_t *h)` | Canvas for a role (`EMPTY` 410x369, `WRITING`/`GOODBYE`/`FAULT` 410x160, `LOADING` 264x264); 0, 0 for an out-of-range role. |
| `bool kui_pack_file_canvas(const kui_pack_t *p, uint16_t file, uint16_t *w, uint16_t *h, uint16_t *anchor)` | Canvas/anchor a file plays with (a loop uses the scene anchor; wake, reaction and role files use 0). False if the file serves two different canvases/anchors, is used by nothing, or the index is invalid. |
| `kui_pack_err_t kui_pack_check_anim(const char *json, size_t len, uint16_t w, uint16_t h, uint16_t anchor, kui_pack_anim_t *out)` | Check **plain** JSON against a role canvas/anchor in this order: `size` (empty or >96 KiB), `depth`, `json`, `canvas` (`w`/`h` must match exactly), `fps` (whole 1..60), `frames` (`op - ip` whole, 1..1800, divisible by non-zero `anchor`), `precomp` (chain >2 or cycle). It also requires `layers` to be an array. Fills `w`, `h`, `frames`, `fps`, `depth`, `precomp` as far as it got. A `.json.z` must be inflated by the caller first. |
| `uint16_t kui_pack_json_depth(const char *text, size_t len)` | Non-recursive bracket/brace depth outside strings; NULL is 0; does not validate JSON. |
| `bool kui_pack_file_name_ok(const char *name)` | True for 1..40 chars of `[A-Za-z0-9_.-]`, not starting with `.`, ending `.json` or `.json.z`; false for NULL. |

Important structs (`kui_pack.h`):

- `kui_pack_file_t { char name[41]; uint8_t sha256[32]; bool hashed; }`
- `kui_pack_scene_t { char name[16]; uint16_t wake, loop, anchor;
  uint16_t on_first[KUI_PACK_TRIGGER_COUNT]; uint16_t on_count[...]; }`
- `kui_pack_window_t { uint8_t from, to; uint16_t scene; }`
- `kui_pack_t { name[32], version[32], files*, n_files, scenes*, n_scenes,
  react*, n_react, windows*, n_windows, default_scene, role[5], crc }`
- `kui_pack_anim_t { uint16_t w, h, frames; uint8_t fps; uint16_t depth, precomp; }`

`kui_pack_role_t`: `KUI_PACK_ROLE_EMPTY=0`, `_WRITING`, `_GOODBYE`, `_LOADING`,
`_FAULT`, `_COUNT`. `kui_pack_trigger_t`: `KUI_PACK_TRIGGER_LOOK=0`, `_HOUR`,
`_NOTICE`, `_PLUG`, `_JOKE`, `_COUNT`. `kui_pack_src_t`: `KUI_PACK_SRC_BUILTIN=0`,
`_SD` (`/sdcard/kode/`), `_FS` (`/storage/kode/`) — source selection itself lives
in KodeOS's `kgui_assets.c`, not in `kui_pack`.

### Minimal pack example

```c
#include <string.h>
#include "kode.h"
#include "kui_pack.h"

static void inspect_manifest(const char *path) /* e.g. "sd/kode/kode.json" */
{
    const char *text = kode_file_read(path); /* copied by the parser below */
    if (NULL == text) {
        kode_print("read: %s", kode_error());
        return;
    }

    kui_pack_t pack;
    kui_pack_err_t err = kui_pack_parse(text, strlen(text), &pack);
    if (KUI_PACK_OK != err) {
        kode_print("manifest refused: %s", kui_pack_err_word(err));
        return;
    }

    uint16_t scene = kui_pack_scene_for_hour(&pack, -1); /* default when time unknown */
    uint16_t w = 0U;
    uint16_t h = 0U;
    kui_pack_role_canvas(KUI_PACK_ROLE_EMPTY, &w, &h);
    kode_print("pack %s %s: %u scenes, empty %ux%u, scene %s",
               pack.name, pack.version, (unsigned)pack.n_scenes,
               (unsigned)w, (unsigned)h, pack.scenes[scene].name);
    kui_pack_free(&pack);
}

static bool check_plain_lottie(const char *path) /* .json, not .json.z */
{
    uint32_t len = 0U;
    const uint8_t *json = kode_file_read_bytes(path, &len);
    if (NULL == json) {
        return false;
    }
    kui_pack_anim_t info;
    kui_pack_err_t err = kui_pack_check_anim((const char *)json, len,
                                              KUI_PACK_SCENE_W, KUI_PACK_SCENE_H,
                                              45U, &info);
    return KUI_PACK_OK == err;
}
```

For a `.json.z`, inflate it first with `khal_zlib_decompress()` into at most
`KUI_PACK_JSON_MAX` bytes and pass the plain JSON to `kui_pack_check_anim()`.
The `kui_kody_anim_t` descriptor can point directly at the zlib stream with
`deflated = true` and `json_len` set to the inflated size.

## Pack layout and `kode.json`

A pack is **one flat folder named `kode`** at a medium's root, with no
subfolders:

```text
/sdcard/kode/              (microSD; wins when mounted and valid)
/storage/kode/             (internal FAT; KodeOS ships the official pack here)
  kode.json
  <name>.json or <name>.json.z
  ...
```

KodeOS looks at `/sdcard/kode/kode.json` first, then `/storage/kode/kode.json`,
then falls back to the built-in `reloj` scene. It never mixes files from two
sources; a valid card pack hides the whole FAT pack. A bad manifest on the card
is logged and the FAT pack plays.

The official pack in `components/kui/kody/pack/` at v0.1.6 has 10 scenes
(`tren`, `parque`, `camping`, `azotea`, `madrugada`, `desayuno`, `taller`,
`lluvia`, `playa`, `reloj`), 70 `.json.z` files plus `kode.json` (71 files),
197,633 bytes of streams + 11,638 bytes manifest = 209,271 bytes. Its version is
`2026.11.26.1`; `face.default` is `tren`, no hour windows. The five roles are
`empty=duda`, `writing=portatil`, `goodbye=despide`, `loading=cargando`,
`fault=error_banda`. (The docs `sdk/kui` page says 69 `.json.z`; the v0.1.6 tree
and `sha256` map have 70.)

### Manifest schema

| Top-level key | Required | Meaning |
|---|---|---|
| `format` | yes | Number `1`; anything else is `format` (missing too). |
| `name`, `version` | no | Strings ≤31 chars, shown by `assets_info`; empty if absent. |
| `canvas` | no | `{"w":410,"h":334}` for scenes. If present, any other size refuses the whole pack (`canvas`) before reading a file. |
| `scenes` | yes | Array of 1..32 scene objects. |
| `face` | no | `{"default":"<scene>","hours":[{"from":0..23,"to":1..24,"scene":"<scene>"}]}`. Windows must have `from < to` (no midnight wrap; use `"to":24`). First matching window wins. Unknown scene in `default` falls back to scene 0; unknown scene in a window drops that window (both with warnings). |
| `empty`, `writing`, `goodbye`, `loading`, `fault` | no | One filename per role. |
| `sha256` | no | Object mapping filename to 64 **lower-case** hex digits. Reading a pack ignores missing digests; installing to the FAT requires every file to have one (`kui_pack_hashed()`). |

Each scene object:

| Scene key | Required | Meaning |
|---|---|---|
| `name` | yes | 1..15 chars of `a-z`, `0-9`, `_`; unique. |
| `wake` | yes | Filename played once when Kody wakes (its last frame is the loop's frame 0). |
| `loop` | yes | Filename repeated while awake. |
| `anchor` | no | 0..255 frames between anchors; 0/absent = none. A scene with no anchors has no reactions even if `on` lists files. |
| `on` | no | Object mapping trigger names to arrays of filenames. Triggers: `look`, `hour`, `notice`, `plug`, `joke`. Max 128 reactions across all scenes. With several files KodeOS picks one at random. |

Unknown keys, roles and triggers are ignored and logged at debug level, so a
newer pack still reads on v0.1.6. One file may serve two places only if both use
the same canvas and anchor (`kui_pack_file_canvas()` enforces it).

### Role canvases

| Role | Canvas | Where KodeOS plays it |
|---|---|---|
| `wake`, `loop`, `on.*` | 410 x 334 | Face (the lock screen scene) |
| `empty` | 410 x 369 | Empty launcher |
| `writing` | 410 x 160 | Format role; no v0.1.6 screen plays it |
| `goodbye` | 410 x 160 | Format role; no v0.1.6 screen plays it |
| `loading` | 264 x 264 | Loading screen |
| `fault` | 410 x 160 | Fault notice band (drawn at 13/10 scale) |

Leaving out a role changes the screen rather than refusing the pack: no `empty`
means the QR alone, no `loading` means the line alone, no `fault` means a red X
instead of Kody. `writing` and `goodbye` are named in the manifest format but
are not loaded by v0.1.6 `kgui_assets`.

### Limits and Lottie checks

| What | Limit |
|---|---|
| `kode.json` | ≤256 KiB (`KUI_PACK_MANIFEST_MAX`) |
| One file as stored | ≤64 KiB (`KUI_PACK_FILE_MAX`) |
| One Lottie's inflated JSON | ≤96 KiB (`KUI_PACK_JSON_MAX`) |
| JSON nesting | ≤32 (`KUI_PACK_MAX_DEPTH`) |
| Precomp chain | ≤2 levels; cycles refused (`KUI_PACK_MAX_PRECOMP`) |
| Frames per pass (`op - ip`) | 1..1800; if loop has non-zero `anchor`, must be a multiple |
| Frame rate (`fr`) | Whole number 1..60 |
| Scene name | 1..15 `[a-z0-9_]`, unique |
| File name | 1..40 `[A-Za-z0-9_.-]`, not starting `.`, ending `.json` or `.json.z` |
| Pack `name`/`version` | ≤31 chars |
| Scenes / reactions | ≤32 / ≤128 |
| Canvas | Exactly the role's `w x h` from the Lottie's own `w`/`h` |
| `anchor` | 0..255 (`KUI_PACK_ANCHOR_MAX`) |

`kui_pack_check_anim()` checks form only; a file that passes can still trip
ThorVG at draw time because the checks do not prove the renderer survives.
`kodygen.py --lint` additionally rejects features the board's ThorVG ignores:
pucker & bloat (`pb`), zig-zag (`zz`), any layer effect other than Gaussian
blur (`ty` 29), expressions (`x`), image layers (`ty` 2), text layers (`ty` 5)
and 3D (`ddd` 1). `kodygen.py --lint` also prints per-animation shape, keyframe
and JSON-depth costs without writing anything.

### Minimal manifest

```json
{
  "format": 1,
  "name": "My pack",
  "version": "1.0",
  "canvas": {"w": 410, "h": 334},
  "scenes": [
    {
      "name": "reloj",
      "wake": "wake.json.z",
      "loop": "loop.json.z",
      "anchor": 45,
      "on": {
        "look": ["look.json"],
        "hour": ["hour.json.z"]
      }
    }
  ],
  "face": {
    "default": "reloj",
    "hours": [
      {"from": 6, "to": 10, "scene": "reloj"}
    ]
  },
  "empty": "empty.json.z",
  "loading": "loading.json.z",
  "fault": "fault.json.z"
}
```

This manifest is readable as-is (including from a card). Installing it to the
internal FAT requires a `sha256` entry for every file it names; `kcli.py
assets-install` and `kble.py assets-install` compute missing digests before
sending.

## Installing, checking and generating

**There is no standalone `kui_pack` CLI or separate pack-tool repository.**
Verified v0.1.6 workflow:

- **Card:** copy the flat folder's files to `/kode/` on the microSD card. No
  digest is required to read a pack. The card pack wins over the FAT pack and
  built-in scene.
- **USB or BLE:** from a **KodeOS v0.1.6** checkout, with the board running
  kodeOS:
  ```bash
  python3 tools/kcli.py -p PORT assets-install DIR
  python3 tools/kble.py assets-install DIR
  ```
  `kcli.py`/`kble.py` share `kpayload.py:assets_plan()`: it reads
  `DIR/kode.json`, checks filenames and file presence/≤64 KiB, verifies any
  supplied digests, adds missing `sha256` entries, then sends `kode.json`
  first and each named file via `file_put` to `/storage/kode.new/`, wrapped in
  `assets_begin arg=<total>` and `assets_commit`. The board validates the
  manifest and every file, digest and limit, writes `.ok`, removes old named
  files from `/storage/kode/`, moves the new files in (manifest last), removes
  `.ok`, and re-resolves the source. A power failure mid-move is finished at the
  next boot from `.ok`. A failed check leaves `/storage/kode/` unchanged.
- **KodeOS console functions** (records `>|assets`, end `>ok`/`>err`):
  `assets_info`, `assets_check arg=sd|fat`, `assets_reload`,
  `assets_begin arg=<bytes>`, `assets_commit`, `assets_update [URL]`, and
  `assets_try arg="<file>"`. `assets_update` fetches the official manifest from
  `CONFIG_KGUI_ASSETS_URL` (default
  `https://assets.kode.diy/kody/v1/kode.json`) and its files from the same
  folder, stages and commits to the FAT (never the card); it needs Wi-Fi with an
  address and no image write in flight.
- **Official pack generation:** `components/kui/tools/kodygen.py` in kode-sdk
  reads `components/kui/kody/assets/kody.json` and its `kody_*.json` sources
  (schema with `animations` entries: `name`, `source`, `w`, `h`, `anchor`,
  `recolour`, `scale`, `dx`, `dy`, `builtin`, `help`; plus the `pack` block).
  It reframes/recolours/minifies, deflates to `.json.z`, drops `meta`/`mn`/`nm`
  keys, writes `kody/pack/kode.json` with digests, and regenerates built-in
  `.c`/`kui_kody_anims.h`. Modes: default writes, `--check` reports drift,
  `--lint` refuses unsupported Lottie features and prints costs without writing.
  It is the official pack generator, not a generic folder packer.
- KodeOS's root `CMakeLists.txt` copies `sdk/components/kui/kody/pack/` into
  the `storage` FAT image's `kode/` directory. `idf.py storage-flash` writes that
  partition (about 2,016 KB; a plain `idf.py flash` does not touch it). The
  `storage` partition is user-owned apart from `/storage/kode/` and
  `/storage/.kode/`; flashing it replaces all apps/settings stored there.

## Runtime, performance and memory

- **Source choice:** card `/sdcard/kode/` (checked after the card mounts, ~1 s
  or more, then re-resolved if valid) wins over FAT `/storage/kode/` (manifest
  read without waiting for the card, ~60 ms at boot), then built-in `reloj`.
  KodeOS waits up to `CONFIG_KGUI_ASSETS_WAIT_MS` (default 3000 ms) for the pack
  at boot before waking Kody in the built-in scene.
- **What is loaded:** the manifest arrays are PSRAM. At source activation
  `kgui_assets` reads the `empty`, `loading` and `fault` role files and keeps
  them. A scene's `wake` and `loop` are read when Kody is about to play them;
  reactions are read when their trigger fires; `writing`/`goodbye` are not read.
  Each file is checked once when it arrives (deflated files are inflated into a
  scratch PSRAM block for checks and freed); the player inflates it again at
  each play. Files over 64 KiB or JSON over 96 KiB are refused.
- **Dead scenes:** a refused wake/loop makes the scene dead (skipped); a refused
  reaction is dropped from its list; a refused role renders nothing. If two
  different scenes' wake-ups are refused for `canvas`, the pack is treated as
  drawn for another face and all scene files become dead while role files stay.
  A card pack whose manifest passes can still have dead files; KodeOS logs each
  refusal with its word and depth.
- **Player cost (measured/documented for Kode Dot):**
  - PSRAM: one draw buffer per player, `w * h * 4` (410x334 ARGB8888
    premultiplied = **547,760 B**), allocated on the first play and kept until
    the player object is deleted. `kui_kody_stop()` frees only the active Lottie
    child/model, not the buffer.
  - Per start: ~11 KiB inflater state for a deflated file plus a PSRAM block of
    `json_len` (≤96 KiB), both freed before the start returns. Largest built-in
    inflate measured at 1.9 ms on a Dot.
  - ThorVG model: 22–34 KiB of small `new` allocations per live model, kept to
    one model per player; board `malloc()` takes PSRAM, so no `operator new` is
    needed. The rasteriser's `rleRender` uses about 18 KiB of stack on the LVGL
    task plus LVGL's own stack.
  - Flash: ThorVG + `lv_lottie` + player + built-in streams named by the app;
    pack animations take no flash (stored in FAT/SD). The six built-in streams'
    stored sizes are 5,200; 4,334; 4,354; 4,309; 4,573; 4,777 bytes in the
    header/docs order (`kody_reloj`, `kody_despierta_reloj`,
    `kody_reloj_te_mira`, `kody_reloj_mira_hora`, `kody_reloj_lee_aviso`,
    `kody_reloj_enchufado`); only the first three are compiled by v0.1.6 CMake.
  - `kui_pack` checks depth with a non-recursive scan before cJSON (which
    recurses on the stack), so a deeply nested file cannot overflow the stack
    before being refused; precomp traversal is iterative over PSRAM flags.
- **Coordinate/placement convention:** scene canvases are 410x334 and sit on
  the glass's bottom edge; `empty` 410x369 is the launcher, cards are 410x160,
  `loading` is 264x264 centred. KodeOS draws the scene at the bottom of the
  410x502 glass.

## Kconfig and CMake

An app that draws or plays Kody needs `kui` and LVGL on the glass. Easiest is to
pin `kodediy/kscreen`, which pulls `kui`, LVGL 9.6 and cJSON:

```yaml
# main/idf_component.yml
dependencies:
  kodediy/kode:
    git: https://github.com/kodediy/kode-sdk.git
    path: components/kode
    version: v0.1.6
  kodediy/kscreen:
    git: https://github.com/kodediy/kode-sdk.git
    path: components/kscreen
    version: v0.1.6
```

```cmake
# main/CMakeLists.txt
idf_component_register(SRCS "app_main.c" "app_ao.c" INCLUDE_DIRS "."
                       REQUIRES kode
                       PRIV_REQUIRES kscreen)
```

If you use `kui_kody_*`/`kui_pack_*` headers directly in app code, `kscreen` is
still the normal component that supplies `kui`, LVGL and the display owner
(`kscreen_open()` calls `kui_init()`). `kodediy/kui` can be named directly if
you already own LVGL setup, but it still brings LVGL and cJSON; there is no
pack-only component. `kui_pack` itself has no extra CMake requirement beyond
the `kui` component.

`sdkconfig.defaults` (app config only; board settings come from
`components/kbsp/sdkconfig.board` via the template):

```ini
CONFIG_LV_USE_THORVG=y
CONFIG_LV_USE_THORVG_INTERNAL=y
CONFIG_LV_USE_LOTTIE=y
```

Without these three lines `kui_kody.c` and the built-in animations compile to
nothing and linking fails naming `kui_kody_create` (the docs `sdk/kui` warning).
KodeOS's own `sdkconfig.defaults` sets `CONFIG_LV_USE_THORVG=y` and
`CONFIG_LV_USE_LOTTIE=y`; the docs page's third line selects the internal
ThorVG implementation, so set all three in an app to be explicit. The board
file already configures PSRAM and LVGL's custom PSRAM allocator; do not copy
board settings into the app's defaults. `components/kui/CMakeLists.txt` forces
LVGL to `-O2`, moves LVGL draw thread stacks to PSRAM, and builds ThorVG
without its SVG loader or threads.
KodeOS's `kgui_assets.c` is controlled by `CONFIG_KODEOS_GUI`, with
`CONFIG_KGUI_ASSETS_URL` for the official pack URL; apps do not run
`kgui_assets` unless they build KodeOS.

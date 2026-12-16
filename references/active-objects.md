# Active Objects, events and workers

Source: <https://docs.kode.diy/sdk/overview>, [sdk/kqp](https://docs.kode.diy/sdk/kqp), [sdk/kode](https://docs.kode.diy/sdk/kode),
[internals/apps-and-examples](https://docs.kode.diy/internals/apps-and-examples), [sdk/events](https://docs.kode.diy/sdk/events), [sdk/design-rules](https://docs.kode.diy/sdk/design-rules).

For the C types, memory rules, error shapes and style, read
`references/c-for-kode.md`. For every `kode_sys` request → answer signal →
answer struct, read `references/kode-sys.md`. For a complete AO with a UI,
read `assets/app_lvgl_ui/`.

## Why an Active Object

The kode SDK is built on **QP/C**: every device has exactly one owner, an
Active Object (AO). An AO is a task with:

- its own **queue** of events;
- its own **state machine**;
- its own **stack**.

It handles one event at a time, start to finish, so its data needs no locks.
The app's UI, long-running behaviours and event reactions belong in an AO. The
template already gives you one (`main/app_ao.c`) with a worker.

If the app is a straight-line loop — read a sensor, draw, repeat — skip the AO
and use `app_main()`.

## Rules that break code

| Rule | Consequence |
|---|---|
| An AO never blocks | Its queue fills, QP asserts, board resets. The supervisor logs steps >1 s (`watch: <ao> step <ms> ms`) |
| A worker runs one job and decides nothing | The AO keeps all state, sequencing and retries |
| A job must not touch flash/NVS | Its stack is in PSRAM; a flash cache-off period makes it crash. No `kode_setting_*`, no `kode_sys_nvs_get()`, no `esp_partition_*` |
| A job's argument outlives the submit | Store it in the AO struct or a static, never on the state handler's stack |
| The app's signals start at `MAX_SIG` | They are **posted**, never published; publishing above `MAX_PUB_SIG` asserts |
| Subscribe first, then ask | Owners announce state during `kode_init()`; latecomers miss it |
| One `QACTIVE_START` per priority | A second AO at `KODE_PRIO_USER_GUI` asserts |
| Name every AO before starting | Otherwise asserts say "AO" |

## Lifecycle

```c
/* 1. Static storage: queue, stack, instance. */
static QEvtPtr     s_queue[KQP_AO_QUEUE_LEN];                         /* 16 events */
static StackType_t s_stack[KQP_AO_STACK_BYTES / sizeof(StackType_t)]; /* 8 KiB */
static AppAo       s_ao;

/* 2. Constructor. */
QActive_ctor(&s_ao.super, Q_STATE_CAST(&AppAo_initial));

/* 3. Start: task name, priority, queue, stack. */
QActive_setAttr(&s_ao.super, TASK_NAME_ATTR, "app_ao");
QACTIVE_START(&s_ao.super, KODE_PRIO_USER_LOW, s_queue, Q_DIM(s_queue),
              s_stack, sizeof(s_stack), (void *)0);
```

`app_main()` order:

```c
void app_main(void)
{
    kode_init();          /* FIRST, always: queues and owners must exist */
    AppAo_ctor();
    AppAo_start();
}
```

An AO's initial transition runs once. Subscribe to SDK signals there, start the
worker there, and ask owners for their state there.

## Priorities

| Constant | Value | For |
|---|---|---|
| `KODE_PRIO_USER_LOW` | 1 | an app's own AO at the bottom (or `KODE_PRIO_TEST_DOT`=1 when E5 test is on) |
| `KODE_PRIO_USER_GUI` | 3 | the renderer (`kscreen`) — only one |
| `KODE_PRIO_USER_HIGH` | 16 | only with `CONFIG_KODE_SCHEDULER` off |

SDK owners occupy 2, 4–15, 17–24; an app AO must not take those. Start a
non-UI AO at `KODE_PRIO_USER_LOW`, a renderer at `KODE_PRIO_USER_GUI`.

## The two extended-layer call kinds

Include `kode_sys.h` (brings `kqp.h`). Never `kode.h` in an AO file — the SDK's
own layer check forbids it, because a blocking call in an AO is a bug.

### Commands — fire and forget

```c
kode_status_t kode_sys_led_set_rgb(uint8_t r, uint8_t g, uint8_t b);
kode_status_t kode_sys_audio_tone(uint16_t hz, uint16_t ms, uint8_t amp_pct);
kode_status_t kode_sys_power_off(void);
/* ... */
```

- Builds an event, posts it to the owner, returns `kode_status_t`.
- `KODE_OK` means **accepted**, not done.
- Safe from any AO or task.
- Refused with `KODE_NO_RESOURCES` when the owner's queue is near full (the
  SDK keeps a margin), `KODE_DENIED` for a bad argument or an owner not built.

### Requests — answer by event

```c
kode_status_t kode_sys_imu_read(QActive *me);            /* IMU_SAMPLE_RSP_SIG */
kode_status_t kode_sys_file_list(QActive *me, const char *path, uint16_t skip);
kode_status_t kode_sys_http_get(QActive *me, const char *url, void *buf, uint32_t cap);
```

- Takes `me` (the asking AO), posts to the owner and returns at once.
- The answer arrives as an event on the named signal, carrying `rc` and data.
- One open door per kind of request per AO: a second before the answer is
  `KODE_DENIED`. The door frees just before the answer is posted, so the AO may
  ask again from the answer's handler.
- A buffer too large to copy is **lent**: keep it valid and untouched from the
  call until the answer arrives.

Answer signals are also published for the console and kodeOS's screens, so an
AO must **not subscribe** to an answer signal it did not ask for; it would
receive other askers' answers. The complete request/signal/answer-struct map
is in `references/kode-sys.md`.

## New in v0.1.6

| Call | Kind | What it does |
|---|---|---|
| `kode_sys_led_set_max_current(ma)` | command | 1–24 mA per colour at level 255 |
| `kode_sys_audio_mic_open(me)` | request | opens the microphone reader; `AUDIO_MIC_OPEN_RSP_SIG` |
| `kode_sys_audio_mic_read(me, buf, n, got)` | immediate | takes frames the reader holds; never waits |
| `kode_sys_audio_mic_close(me)` | request | closes it; `AUDIO_MIC_CLOSE_RSP_SIG` |
| `kode_sys_nfc_ndef_read_message(me, buf, cap, ms)` | request | whole NDEF message; `NFC_NDEF_RSP_SIG` |
| `kode_sys_nfc_record(msg, len, &pos, &rec)` | immediate | next record, one call at a time |
| `kode_sys_wifi_left()` | immediate | a leave is made and nobody asked for a network since |
| `kode_sys_wifi_none_remembered()` | immediate | the C5 knows no saved network |

- `KODE_SYS_AUDIO_MIC_FRAMES` (240000) is about 5 s at 48 kHz; a reader that
  falls that far behind ends, and the next read is `KODE_NO_RESOURCES`.
- `KODE_SYS_NFC_TEXT_MAX` is 256 and `KODE_SYS_NFC_MESSAGE_MAX` is 491.
- `KODE_SYS_EXP_IO_FIRST/LAST` are **8 and 21** (IO numbers). `kode_sys_exp_*`
  and `kode_pin_*` changed from 1–14 in v0.1.5 to IO8–IO21 in v0.1.6.

## Subscriptions and events

```c
static QState AppAo_initial(AppAo * const me, void const * const par)
{
    (void)par;
    QActive_subscribe(&me->super, BUTTON_EVT_SIG);
    QActive_subscribe(&me->super, POWER_EVT_SIG);
    return Q_TRAN(&AppAo_running);
}
```

- `QActive_subscribe(me, sig)` receives every **published** event.
- `QACTIVE_POST(me, evt, margin)` posts to one AO.
- `QACTIVE_PUBLISH(evt, margin)` publishes to all subscribers.
- Every subscription and open request occupies queue space permanently or
  temporarily. Size the queue for the burst: `KQP_AO_QUEUE_LEN` (16) suits an
  AO above AO_Storage; an AO below it that lists files needs 32+.

Signals are listed in [sdk/events](https://docs.kode.diy/sdk/events); the important ones:

| Signal | Meaning |
|---|---|
| `BUTTON_EVT_SIG` | a button changed (`ButtonEvt.id`, `pressed`) |
| `TOUCH_EVT_SIG` | finger report (`TouchEvt`) |
| `DISPLAY_STATE_SIG` | panel announced (`DisplayStateEvt`) |
| `DISPLAY_REPAINT_SIG` | redraw everything |
| `DISPLAY_PARK_SIG` | stop drawing for sleep |
| `POWER_EVT_SIG`, `POWER_CTRL_SIG` | battery/power changes |
| `POWER_CRITICAL_SIG` | cell critical |
| `HOME_SIG` | user held Back 3 s; save then `kode_sys_home_now()` |
| `IMU_SAMPLE_RSP_SIG`, `MAG_SAMPLE_RSP_SIG` | answers to requests |
| `FILE_*_RSP_SIG`, `STORAGE_ENTRY_SIG` | storage answers/listing |
| `NET_HTTP_RSP_SIG`, `MQTT_MSG_SIG` | network |
| `WIFI_SCAN_ENTRY_SIG` / `WIFI_SCAN_RSP_SIG` | scan stream |
| `AUDIO_DONE_SIG`, `AUDIO_REC_RSP_SIG` | audio |
| `IR_*_RSP_SIG` | infrared |
| `NFC_*_RSP_SIG`, `RFID_*_RSP_SIG` | tags |

## Workers

Use a worker for anything that waits: HTTP, file I/O, IMU sampling at a slow
rate, NFC reads. The worker is a task whose stack lives in **PSRAM**.

```c
/* In the AO struct */
typedef struct {
    QActive       super;
    kode_worker_t worker;
    uint16_t      job_seq;
    int16_t       sample[512];
} AppAo;

/* Initial transition */
rc = kode_worker_start(&me->worker, &me->super, "app_worker",
                       8192U, (uint8_t)KODE_PRIO_USER_LOW, 1U);

/* Submit */
static kode_status_t read_imu(void *arg, uint32_t *value)
{
    AppAo *me = (AppAo *)arg;
    kode_imu_t s = kode_imu_read();          /* allowed: blocking on worker */
    if (isnan(s.accel_x)) { return KODE_ERROR; }
    *value = (uint32_t)(s.accel_x * 1000.0f);
    return KODE_OK;
}

(void)kode_worker_submit(&me->worker, read_imu, me, (enum_t)JOB_DONE_SIG, &me->job_seq);
```

The done event is `KqpWorkerDoneEvt` / `kode_worker_done_t`:

```c
case JOB_DONE_SIG: {
    kode_worker_done_t const *d = Q_EVT_CAST(kode_worker_done_t);
    if (me->job_seq == d->seq) {
        /* d->status, d->value */
    }
    return Q_HANDLED();
}
```

- Signature: `kode_status_t fn(void *arg, uint32_t *value)`.
- Stack ≥8192 bytes; raise it for deep calls.
- `depth` = jobs that may wait besides the running one.
- Only the owning AO submits. A late done event is told by `seq`.
- Jobs cannot touch flash/NVS (see rules).

## Events from the standard layer

If the app's only concurrency need is "tell me when a button/touch/tag
happened", you can skip the AO and use `kode_event_add_listener()` in a task.
That starts the standard layer's AO at priority 3, so an app AO cannot also
take `KODE_PRIO_USER_GUI`. Do not combine event listeners with `kscreen` —
pick one model.

## Console registration (optional)

Give the board's console verbs for your app:

```c
static const kode_variable_t vars[] = { /* name, getter */ };
kode_variables_add(vars, 1);

static const kode_function_t fns[] = { /* name, callback */ };
kode_functions_add(fns, 1);
```

Available as `variable name="..." [watch=<ms>]` and `function name="..."`.
Callbacks run in AO_Console's task: return promptly, never block. Limits: 32
variables in 4 tables, 64 functions, 32 config rows.

## Going home cleanly

With `CONFIG_KODEOS_HOME_HOLD` (default in apps), holding BOT 3 s publishes
`BUTTON_HOME_HOLD_SIG`, then `HOME_SIG`, then resets into KodeOS. An app with
state to save handles `HOME_SIG` and calls `kode_sys_home_defer()`, saves, then
`kode_sys_home_now()`. The deferral is capped at 3 s from `HOME_SIG`. The
600 ms hold (`BUTTON_HOLD_SIG`) remains the app's own.

## Complete pattern (state + worker + request)

```c
#include "kode_sys.h"
#include "kode_worker.h"

enum { TICK_SIG = MAX_SIG, JOB_DONE_SIG, IMU_RSP_SIG };

typedef struct {
    QActive        super;
    kode_worker_t  worker;
    QTimeEvt       tick;
    uint16_t       job_seq;
    uint32_t       accel_mg;
} AppAo;

static QEvtPtr     s_queue[KQP_AO_QUEUE_LEN];
static StackType_t s_stack[KQP_AO_STACK_BYTES / sizeof(StackType_t)];
static AppAo       s_ao;
static QTimeEvt    s_tick;

static kode_status_t job_read(void *arg, uint32_t *value)
{
    AppAo *me = (AppAo *)arg;
    kode_imu_t s = kode_imu_read();
    if (isnan(s.accel_x)) { return KODE_ERROR; }
    *value = (uint32_t)(s.accel_x * 1000.0f);
    return KODE_OK;
}

static QState App_running(AppAo * const me, QEvt const * const e)
{
    switch (e->sig) {
    case Q_ENTRY_SIG:
        QTimeEvt_armX(&s_tick, 500U, 500U);
        return Q_HANDLED();
    case TICK_SIG:
        (void)kode_worker_submit(&me->worker, job_read, me,
                                 (enum_t)JOB_DONE_SIG, &me->job_seq);
        return Q_HANDLED();
    case JOB_DONE_SIG: {
        kode_worker_done_t const *d = Q_EVT_CAST(kode_worker_done_t);
        if (me->job_seq == d->seq) { me->accel_mg = d->value; }
        return Q_HANDLED();
    }
    default:
        return Q_SUPER(&QHsm_top);
    }
}

static QState App_initial(AppAo * const me, void const * const par)
{
    (void)par;
    (void)kode_worker_start(&me->worker, &me->super, "app_worker",
                            8192U, (uint8_t)KODE_PRIO_USER_LOW, 1U);
    return Q_TRAN(&App_running);
}

void app_main(void)
{
    kode_init();
    QActive_ctor(&s_ao.super, Q_STATE_CAST(&App_initial));
    QTimeEvt_ctorX(&s_tick, &s_ao.super, TICK_SIG, 0U);
    QActive_setAttr(&s_ao.super, TASK_NAME_ATTR, "app_ao");
    QACTIVE_START(&s_ao.super, KODE_PRIO_USER_LOW, s_queue, Q_DIM(s_queue),
                  s_stack, sizeof(s_stack), (void *)0);
}
```

## Debugging AOs

- `ps` in the console lists tasks, priorities and stacks.
- `watch: <ao> step <ms> ms (signal 0x<sig>)` means a state handler ran long.
- An assert naming a queue means the queue is too short for the burst or an AO
  blocked.
- An assert naming two owners means two AOs claimed the same device.
- `Q_onError` output and a backtrace name the AO task if
  `QActive_setAttr(..., TASK_NAME_ATTR, ...)` was set.

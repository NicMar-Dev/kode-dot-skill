/* SPDX-License-Identifier: GPL-3.0-or-later */
#include <math.h>
#include "app_ao.h"

#include "kscreen.h"
#include "kui.h"

#define TAG "app.ao" /**< This file's log tag. */

/** @brief The app's private signals start at MAX_SIG. */
enum AppSignals
{
    APP_TICK_SIG = MAX_SIG /**< kscreen's render tick. */
};

/** @brief The app's own state. */
typedef struct
{
    QActive   super;  /**< QP/C base; must stay first. */
    kscreen_t screen; /**< LVGL on the glass. */
} AppAo;

static QEvtPtr     s_queue[KQP_AO_QUEUE_LEN];                         /**< Event queue. */
static StackType_t s_stack[KQP_AO_STACK_BYTES / sizeof(StackType_t)]; /**< Stack, in words. */
static AppAo       s_ao;                                              /**< The one instance. */


QActive * const AO_App = &s_ao.super;
static lv_obj_t *battery, *compass, *axes[3], *bars[3];
static bool s_built;
static QState App_initial(AppAo * const me, void const * const par);
static QState App_running(AppAo * const me, QEvt const * const e);

static lv_obj_t *caption(lv_obj_t *page)
{
    lv_obj_t *label = lv_label_create(page);
    lv_obj_set_style_text_font(label, &kui_font_body, 0);
    lv_obj_set_style_text_color(label, KUI_COLOR_TEXT_ON_BG, 0);
    lv_label_set_text(label, "Waiting...");
    return label;
}

static void refresh(void)
{
    DashboardSample sample;
    if (!s_built || !dashboard_read(&sample)) return;
    if (sample.battery < 0) lv_label_set_text(battery, "Battery unavailable");
    else lv_label_set_text_fmt(battery, "Battery   %d%%", sample.battery);
    if (!isfinite(sample.heading)) lv_label_set_text(compass, "Compass unavailable");
    else lv_label_set_text_fmt(compass, "Heading   %d deg", (int)sample.heading);
    for (int i = 0; i < 3; ++i) {
        if (!isfinite(sample.g[i])) {
            lv_label_set_text_fmt(axes[i], "%c   unavailable", 'X' + i);
            lv_bar_set_value(bars[i], 0, LV_ANIM_OFF);
        } else {
            int mg = (int)(sample.g[i] * 1000.0f);
            lv_label_set_text_fmt(axes[i], "%c   %d mg", 'X' + i, mg);
            lv_bar_set_value(bars[i], mg, LV_ANIM_OFF);
        }
    }
}

static void build_ui(void)
{
    if ( s_built )
    {
        return;
    }

    lv_obj_t *screen = lv_screen_active();
    lv_obj_clean(screen);
    lv_obj_add_style(screen, &kui_style_screen, 0);

    lv_obj_t *page = kui_flex_create(screen, LV_FLEX_FLOW_COLUMN, KUI_SPACE_MD, 1U,
                                     LV_FLEX_ALIGN_START, LV_FLEX_ALIGN_CENTER,
                                     LV_FLEX_ALIGN_CENTER);
    lv_obj_set_size(page, LV_PCT(100), LV_PCT(100));
    lv_obj_set_style_pad_all(page, KUI_SCREEN_SIDE, 0);
    lv_obj_set_style_pad_top(page, KUI_SCREEN_TOP, 0);
    lv_obj_set_style_pad_bottom(page, KUI_SCREEN_BOTTOM, 0);

    lv_obj_t *heading = lv_label_create(page);
    lv_label_set_text(heading, "Motion");
    lv_obj_set_width(heading, LV_PCT(100));
    lv_obj_set_style_text_align(heading, LV_TEXT_ALIGN_CENTER, 0);
    lv_obj_set_style_text_font(heading, &kui_font_heading, 0);
    lv_obj_set_style_text_color(heading, KUI_COLOR_TEXT_ON_BG, 0);


    battery = caption(page);
    compass = caption(page);
    for (int i = 0; i < 3; ++i) {
        axes[i] = caption(page);
        bars[i] = lv_bar_create(page);
        lv_obj_set_size(bars[i], LV_PCT(90), 10);
        lv_bar_set_range(bars[i], -2000, 2000);
        lv_bar_set_mode(bars[i], LV_BAR_MODE_SYMMETRICAL);
        lv_obj_set_style_bg_color(bars[i], KUI_COLOR_LEVEL, LV_PART_INDICATOR);
    }
    s_built = true;
}

static QState App_initial(AppAo * const me, void const * const par)
{
    (void)par;
    kscreen_start(&me->screen);
    return Q_TRAN(&App_running);
}

/** @brief The one state: the panel, the tick, touch and the battery notice. */
static QState App_running(AppAo * const me, QEvt const * const e)
{
    switch ( e->sig )
    {
        case DISPLAY_STATE_SIG:
        {
            kode_status_t rc = kscreen_open(&me->screen, (DisplayStateEvt const *)e);

            if ( KODE_OK == rc )
            {
                build_ui();
            }
            else if ( KODE_EXISTS != rc )
            {
                KLOG_W(TAG, "display not open: %d", (int)rc);
            }
            return Q_HANDLED();
        }
        case APP_TICK_SIG:
        {
            refresh();
            kscreen_tick(&me->screen);
            return Q_HANDLED();
        }
        case TOUCH_EVT_SIG:
        {
            kscreen_touch(&me->screen, (TouchEvt const *)e);
            return Q_HANDLED();
        }
        case DISPLAY_REPAINT_SIG:
        {
            kscreen_repaint(&me->screen);
            return Q_HANDLED();
        }
        case DISPLAY_PARK_SIG:
        {
            kscreen_park(&me->screen, ((DisplayParkEvt const *)e)->seq);
            return Q_HANDLED();
        }
        case POWER_CRITICAL_SIG:
        {
            kscreen_critical(&me->screen, (PowerCriticalEvt const *)e);
            return Q_HANDLED();
        }
        default:
        {
            return Q_SUPER(&QHsm_top);
        }
    }
}

/** @brief Construct the renderer after kode_init(). */
void AppAo_ctor(void)
{
    QActive_ctor(&s_ao.super, Q_STATE_CAST(&App_initial));
    kscreen_ctor(&s_ao.screen, &s_ao.super, APP_TICK_SIG);
}

/** @brief Give the Active Object its task and start it at the renderer level. */
void AppAo_start(void)
{
    QActive_setAttr(AO_App, TASK_NAME_ATTR, "app_ao");
    QACTIVE_START(AO_App, KODE_PRIO_USER_GUI, s_queue, Q_DIM(s_queue),
                  s_stack, sizeof(s_stack), (void *)0);
}

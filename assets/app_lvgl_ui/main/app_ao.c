/* SPDX-License-Identifier: GPL-3.0-or-later */
/**
 * @file app_ao.c
 * @brief The UI Active Object: kscreen, LVGL and the kui kit in one place.
 *
 * The main screen is a heading, three kui pills and a brightness level. Tapping
 * a pill opens a kui sheet over the glass; its answer button closes it. The
 * screen is built only after AO_Display announces the panel.
 */
#include "app_ao.h"

#include "kscreen.h"
#include "kui.h"

#define TAG "app.ao" /**< This file's log tag. */

/** @brief The app's private signals start at MAX_SIG. */
enum AppSignals
{
    APP_TICK_SIG = MAX_SIG /**< kscreen's render tick. */
};

#define LEVEL_DEFAULT 60 /**< Brightness the demo starts at, per cent. */

/** @brief One pill, and what its sheet says. */
typedef struct
{
    const char *title; /**< The pill's name. */
    const char *sub;   /**< The pill's subtitle. */
    const char *body;  /**< The sheet's body text. */
} sheet_info_t;

/** @brief The app's own state. */
typedef struct
{
    QActive   super;  /**< QP/C base; must stay first. */
    kscreen_t screen; /**< LVGL on the glass. */
} AppAo;

static QEvtPtr     s_queue[KQP_AO_QUEUE_LEN];                         /**< Event queue. */
static StackType_t s_stack[KQP_AO_STACK_BYTES / sizeof(StackType_t)]; /**< Stack, in words. */
static AppAo       s_ao;                                              /**< The one instance. */

static lv_obj_t *s_sheet;       /**< The sheet root on the top layer. */
static lv_obj_t *s_value_label; /**< The brightness percentage. */
static lv_obj_t *s_body_label;  /**< The sheet's body text. */
static bool      s_built;       /**< The screen was built once. */

QActive * const AO_App = &s_ao.super;

/** @brief The three rows and their sheets. */
static const sheet_info_t s_sheets[] = {
    { "Display", "Brightness and sleep",
      "The panel is 410 x 502. Keep rows inside the safe area and nothing in the 114 px corners." },
    { "Sound", "Volume and microphone",
      "The speaker and the microphone share the codec: play or record, never both at once." },
    { "About", "Kode Dot UI kit",
      "Built with kscreen, LVGL 9.6 and kui. One Active Object owns the glass." },
};

static void build_ui(void);
static void show_sheet(const sheet_info_t *info);
static void on_pill(lv_event_t *e);
static void on_sheet_close(lv_event_t *e);
static void on_level(lv_event_t *e);
static QState App_initial(AppAo * const me, void const * const par);
static QState App_running(AppAo * const me, QEvt const * const e);

/** @brief Open the sheet with one row's text. */
static void show_sheet(const sheet_info_t *info)
{
    if ( (NULL == s_sheet) || (NULL == info) )
    {
        return;
    }

    lv_obj_t *title = lv_obj_get_child_by_name(s_sheet, "card/hdr_title");
    lv_obj_t *sub = lv_obj_get_child_by_name(s_sheet, "card/hdr_sub");
    lv_obj_t *actions = lv_obj_get_child_by_name(s_sheet, "card/actions");
    lv_obj_t *btn_text = lv_obj_get_child_by_name(s_sheet, "card/actions/btn/btn_text");

    if ( NULL != title )
    {
        lv_label_set_text(title, info->title);
    }
    if ( NULL != sub )
    {
        lv_label_set_text(sub, info->sub);
    }
    if ( NULL != s_body_label )
    {
        lv_label_set_text(s_body_label, info->body);
    }
    if ( NULL != btn_text )
    {
        lv_label_set_text(btn_text, "Close");
    }
    if ( NULL != actions )
    {
        lv_obj_set_hidden(actions, false);
    }

    lv_obj_set_hidden(s_sheet, false);
    lv_obj_move_to_index(s_sheet, -1);
}

/** @brief A pill was tapped: open its sheet. */
static void on_pill(lv_event_t *e)
{
    const uintptr_t index = (uintptr_t)lv_event_get_user_data(e);

    if ( (sizeof(s_sheets) / sizeof(s_sheets[0])) > index )
    {
        show_sheet(&s_sheets[index]);
    }
}

/** @brief The sheet's answer button: hide the sheet. */
static void on_sheet_close(lv_event_t *e)
{
    (void)e;
    if ( NULL != s_sheet )
    {
        lv_obj_set_hidden(s_sheet, true);
    }
}

/** @brief The level moved: update its percentage. */
static void on_level(lv_event_t *e)
{
    lv_obj_t *level = (lv_obj_t *)lv_event_get_target(e);

    if ( (NULL != level) && (NULL != s_value_label) )
    {
        lv_label_set_text_fmt(s_value_label, "%d%%", (int)lv_slider_get_value(level));
    }
}

/** @brief Build the main screen and the hidden sheet. Runs once, after open. */
static void build_ui(void)
{
    if ( s_built )
    {
        return;
    }

    lv_obj_t *screen = lv_screen_active();
    lv_obj_clean(screen);
    lv_obj_add_style(screen, &kui_style_screen, 0);

    lv_obj_t *page = kui_flex_create(screen, LV_FLEX_FLOW_COLUMN, KUI_SPACE_LG, 1U,
                                     LV_FLEX_ALIGN_START, LV_FLEX_ALIGN_CENTER,
                                     LV_FLEX_ALIGN_CENTER);
    lv_obj_set_size(page, LV_PCT(100), LV_PCT(100));
    lv_obj_set_style_pad_all(page, KUI_SCREEN_SIDE, 0);
    lv_obj_set_style_pad_top(page, KUI_SCREEN_TOP, 0);
    lv_obj_set_style_pad_bottom(page, KUI_SCREEN_BOTTOM, 0);

    lv_obj_t *heading = lv_label_create(page);
    lv_label_set_text(heading, "Kode UI");
    lv_obj_set_width(heading, LV_PCT(100));
    lv_obj_set_style_text_align(heading, LV_TEXT_ALIGN_CENTER, 0);
    lv_obj_set_style_text_font(heading, &kui_font_heading, 0);
    lv_obj_set_style_text_color(heading, KUI_COLOR_TEXT_ON_BG, 0);

    for ( uintptr_t i = 0U; (sizeof(s_sheets) / sizeof(s_sheets[0])) > i; ++i )
    {
        lv_obj_t *pill = kui_pill_create(page, s_sheets[i].title, s_sheets[i].sub);

        lv_obj_add_event_cb(pill, on_pill, LV_EVENT_CLICKED, (void *)(uintptr_t)i);
    }

    lv_obj_t *level_row = kui_flex_create(page, LV_FLEX_FLOW_ROW, KUI_SPACE_MD, 0U,
                                          LV_FLEX_ALIGN_SPACE_BETWEEN, LV_FLEX_ALIGN_CENTER,
                                          LV_FLEX_ALIGN_CENTER);
    lv_obj_set_width(level_row, LV_PCT(100));

    lv_obj_t *level_name = lv_label_create(level_row);
    lv_label_set_text(level_name, "Brightness");
    lv_obj_set_style_text_font(level_name, &kui_font_body, 0);
    lv_obj_set_style_text_color(level_name, KUI_COLOR_TEXT_ON_BG, 0);

    s_value_label = lv_label_create(level_row);
    lv_label_set_text_fmt(s_value_label, "%d%%", LEVEL_DEFAULT);
    lv_obj_set_style_text_font(s_value_label, &kui_font_body, 0);
    lv_obj_set_style_text_color(s_value_label, KUI_COLOR_TEXT_ON_BG, 0);

    lv_obj_t *level = kui_level_create(page, KUI_COLOR_LEVEL);
    lv_obj_set_width(level, LV_PCT(100));
    lv_slider_set_value(level, LEVEL_DEFAULT, LV_ANIM_OFF);
    lv_obj_add_event_cb(level, on_level, LV_EVENT_VALUE_CHANGED, NULL);

    /* The sheet lives on the top layer and starts hidden. */
    s_sheet = kui_sheet_create(lv_layer_top());
    if ( NULL != s_sheet )
    {
        lv_obj_set_hidden(s_sheet, true);

        lv_obj_t *body = lv_obj_get_child_by_name(s_sheet, "card/body");
        if ( NULL != body )
        {
            s_body_label = lv_label_create(body);
            lv_obj_set_width(s_body_label, KUI_PILL_W);
            lv_label_set_long_mode(s_body_label, LV_LABEL_LONG_MODE_WRAP);
            lv_obj_add_style(s_body_label, &kui_style_sheet_line, 0);
        }

        lv_obj_t *btn = lv_obj_get_child_by_name(s_sheet, "card/actions/btn");
        if ( NULL != btn )
        {
            lv_obj_add_event_cb(btn, on_sheet_close, LV_EVENT_CLICKED, NULL);
        }
    }

    s_built = true;
    KLOG_I(TAG, "UI built");
}

/** @brief Subscribe to the display and its touch, then ask for the panel. */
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

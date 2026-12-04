/* SPDX-License-Identifier: GPL-3.0-or-later */
/**
 * @file app_main.c
 * @brief A bouncing ball on the AMOLED canvas, drawn with the simple screen.
 *
 * The whole glass is one canvas. Each frame paints over the old ball in black
 * and draws the new one, so only two discs change. The Action button changes
 * the colour and the Back button resets the ball.
 */
#include "kode.h"

/** The name on the launcher and the app's category. */
KODE_APP_MANIFEST("Bounce", "games");

#define BALL_RADIUS     24 /**< Ball radius, pixels. */
#define STEP_X          5  /**< Horizontal speed, pixels a frame. */
#define STEP_Y          4  /**< Vertical speed, pixels a frame. */
#define FRAME_MS        16U /**< Time between two frames. */
#define CENTER_X        ((int32_t)KODE_CANVAS_WIDTH_MAX / 2) /**< Middle of the glass. */
#define HUD_TITLE_Y     20 /**< Top of the title. */
#define HUD_HINT_Y      58 /**< Top of the controls line. */
#define PLAY_MARGIN_TOP 90 /**< First playable row, below the HUD. */
#define PLAY_LEFT       BALL_RADIUS /**< Left bound of the ball's centre. */
#define PLAY_RIGHT      ((int32_t)KODE_CANVAS_WIDTH_MAX - BALL_RADIUS) /**< Right bound. */
#define PLAY_TOP        (PLAY_MARGIN_TOP + BALL_RADIUS) /**< Top bound. */
#define PLAY_BOTTOM     ((int32_t)KODE_CANVAS_HEIGHT_MAX - BALL_RADIUS) /**< Bottom bound. */
#define START_X         CENTER_X /**< Starting column. */
#define START_Y         ((PLAY_TOP + PLAY_BOTTOM) / 2) /**< Starting row. */

/** @brief Paint the title and the controls once, or after a reset. */
static void paint_hud(kode_canvas_t canvas)
{
    (void)kode_canvas_fill(canvas, KODE_BLACK);
    (void)kode_draw_text(canvas, CENTER_X, HUD_TITLE_Y, "Bounce", KODE_LIGHT_GREY,
                         KODE_ALIGN_CENTER);
    (void)kode_draw_text(canvas, CENTER_X, HUD_HINT_Y, "TOP colour   BOT reset", KODE_GREY,
                         KODE_ALIGN_CENTER);
}

/** @brief Start the system, build the canvas and animate forever. */
void app_main(void)
{
    int32_t x = START_X;
    int32_t y = START_Y;
    int32_t dx = STEP_X;
    int32_t dy = STEP_Y;
    kode_color_t colour = KODE_BLUE;

    kode_init();

    (void)kode_screen_new(NULL);
    kode_canvas_t canvas = kode_screen_add_canvas(KODE_CANVAS_WIDTH_MAX, KODE_CANVAS_HEIGHT_MAX);
    paint_hud(canvas);

    while ( true )
    {
        if ( kode_button_was_pressed("top") )
        {
            if ( KODE_BLUE == colour )
            {
                colour = KODE_YELLOW;
            }
            else
            {
                colour = KODE_BLUE;
            }
        }
        if ( kode_button_was_pressed("bottom") )
        {
            x = START_X;
            y = START_Y;
            dx = STEP_X;
            dy = STEP_Y;
            paint_hud(canvas);
        }

        const int32_t old_x = x;
        const int32_t old_y = y;

        x += dx;
        y += dy;
        if ( PLAY_LEFT > x )
        {
            x = PLAY_LEFT;
            dx = -dx;
        }
        if ( PLAY_RIGHT < x )
        {
            x = PLAY_RIGHT;
            dx = -dx;
        }
        if ( PLAY_TOP > y )
        {
            y = PLAY_TOP;
            dy = -dy;
        }
        if ( PLAY_BOTTOM < y )
        {
            y = PLAY_BOTTOM;
            dy = -dy;
        }

        /* Erase the old disc, draw the new one: no full-screen clear per frame. */
        (void)kode_fill_circle(canvas, old_x, old_y, BALL_RADIUS, KODE_BLACK);
        (void)kode_fill_circle(canvas, x, y, BALL_RADIUS, colour);
        kode_delay(FRAME_MS);
    }
}

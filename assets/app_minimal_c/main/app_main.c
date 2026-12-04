/* SPDX-License-Identifier: GPL-3.0-or-later */
/**
 * @file app_main.c
 * @brief A minimal Kode Dot app: one value, one button and the status LED.
 *
 * The Action button (top) adds one press, the reset button on the glass puts
 * the count back to zero, and the Back button (bottom) toggles the RGB LED.
 * It uses the simple screen from kode_screen: widgets, no LVGL in this file.
 */
#include "kode.h"

/** The name on the launcher and the app's category. */
KODE_APP_MANIFEST("Minimal", "tools");

#define POLL_MS 30U /**< Time between two reads of the buttons and the glass. */

/** @brief Start the system, build the screen and poll it forever. */
void app_main(void)
{
    uint32_t presses = 0U;

    kode_init();

    (void)kode_led_set_color(KODE_BLUE);
    (void)kode_screen_new("Minimal");

    kode_widget_t value = kode_screen_add_value("0", "presses");
    kode_widget_t reset = kode_screen_add_button("Reset");
    (void)kode_screen_add_text("TOP adds one. BOT toggles the LED.");

    while ( true )
    {
        if ( kode_button_was_pressed("top") )
        {
            presses++;
            (void)kode_widget_set_text(value, "%u", (unsigned)presses);
        }
        if ( kode_widget_was_pressed(reset) )
        {
            presses = 0U;
            (void)kode_widget_set_text(value, "0");
        }
        if ( kode_button_was_pressed("bottom") )
        {
            (void)kode_led_toggle();
        }
        kode_delay(POLL_MS);
    }
}

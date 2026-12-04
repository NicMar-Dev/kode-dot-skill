/* SPDX-License-Identifier: GPL-3.0-or-later */
/**
 * @file app_main.c
 * @brief Read the IMU twice a second and show it on the simple screen.
 *
 * A failed read returns NAN, so the app tests it with isnan() before using it
 * and keeps the last good values on the glass. The LED is green while the
 * reads work and red when one fails.
 */
#include <math.h>
#include <stdio.h>

#include "kode.h"

/** The name on the launcher and the app's category. */
KODE_APP_MANIFEST("IMU", "tools");

#define POLL_MS 200U /**< Time between two samples. */

/** @brief Start the system, build the screen and sample forever. */
void app_main(void)
{
    bool led_ok = true;

    kode_init();

    (void)kode_led_set_color(KODE_BLUE);
    (void)kode_screen_new("IMU");
    kode_widget_t accel = kode_screen_add_text("accel: -");
    kode_widget_t gyro = kode_screen_add_text("gyro: -");
    kode_widget_t temp = kode_screen_add_text("temp: -");
    kode_widget_t state = kode_screen_add_text("waiting for the IMU");

    while ( true )
    {
        kode_imu_t sample = kode_imu_read();
        const bool ok = (0 == isnan(sample.accel_x));

        if ( ok )
        {
            (void)kode_widget_set_text(accel, "X %+.2f  Y %+.2f  Z %+.2f g",
                                       (double)sample.accel_x, (double)sample.accel_y,
                                       (double)sample.accel_z);
            (void)kode_widget_set_text(gyro, "gyro %+.0f  %+.0f  %+.0f dps",
                                       (double)sample.gyro_x, (double)sample.gyro_y,
                                       (double)sample.gyro_z);
            (void)kode_widget_set_text(temp, "%.1f C", (double)sample.temp);
            (void)kode_widget_set_text(state, "OK");
        }
        else
        {
            (void)kode_widget_set_text(state, "read failed: %s", kode_error());
        }

        if ( ok != led_ok )
        {
            if ( ok )
            {
                (void)kode_led_set_color(KODE_GREEN);
            }
            else
            {
                (void)kode_led_set_color(KODE_RED);
            }
            led_ok = ok;
        }

        kode_delay(POLL_MS);
    }
}

/* SPDX-License-Identifier: GPL-3.0-or-later */
/**
 * @file app_main.c
 * @brief Take an upright 800 x 600 JPEG to the microSD card on the top button.
 *
 * Uses the Camera task layer (camera.h). Nothing is photographed at start-up:
 * the top button saves /sdcard/photo.jpg at quality 90, and the bottom button
 * ends the camera and returns to kodeOS. Holding the bottom button goes home
 * through kodeOS as in every app.
 */
#include <stdbool.h>
#include <stdint.h>

#include "kode.h"
#include "camera.h"

/** The name on the launcher and the app's category. */
KODE_APP_MANIFEST("Camera photo", "tools");

#define PHOTO_PATH      "/sdcard/photo.jpg" /**< Root of the microSD card, as the camera names it. */
#define PHOTO_QUALITY   90U                 /**< JPEG quality, 1..100. */
#define PRESENT_WAIT_MS 1000U               /**< Longest wait for frames in one turn. */
#define WAIT_TURNS_MAX  5U                  /**< Turns between two "no camera yet" lines. */
#define POLL_MS         30U                 /**< Button poll period. */

/** @brief Start the system, wait for the camera and take a photo on the top button. */
void app_main(void)
{
    uint32_t wait_turns = 0U;

    kode_init();

    if ( !camera_begin() )
    {
        kode_print("camera start: %s", camera_error());
        (void)camera_end();
        kode_exit();
        return;
    }

    kode_print("Camera photo: top saves %s; hold bottom to go home", PHOTO_PATH);
    (void)kode_button_was_pressed("top");
    (void)kode_button_was_pressed("bottom");

    while ( !kode_button_was_pressed("bottom") )
    {
        if ( kode_button_was_pressed("top") )
        {
            if ( !camera_wait_present(0U) )
            {
                kode_print("no camera: %s", camera_error());
            }
            else
            {
                camera_photo_options_t shot = {
                    .resolution = CAMERA_RESOLUTION_PREVIEW,
                    .quality = PHOTO_QUALITY,
                    .focus = false,
                };

                (void)camera_photo_recover(PHOTO_PATH);
                if ( camera_photo_save_with_options(PHOTO_PATH, &shot) )
                {
                    kode_print("saved %s", PHOTO_PATH);
                }
                else
                {
                    kode_print("photo: %s", camera_error());
                }
            }
        }

        if ( !camera_is_present() )
        {
            if ( camera_wait_present(PRESENT_WAIT_MS) )
            {
                wait_turns = 0U;
                kode_print("camera ready; press top to save %s", PHOTO_PATH);
            }
            else
            {
                wait_turns++;
                if ( wait_turns >= WAIT_TURNS_MAX )
                {
                    wait_turns = 0U;
                    kode_print("no camera yet: %s", camera_error());
                }
            }
        }
        else
        {
            wait_turns = 0U;
        }

        kode_delay(POLL_MS);
    }

    if ( !camera_end() )
    {
        kode_print("camera end: %s", camera_error());
    }
    kode_exit();
}

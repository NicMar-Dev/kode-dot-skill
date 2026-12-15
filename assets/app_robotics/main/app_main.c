/* SPDX-License-Identifier: GPL-3.0-or-later */
/**
 * @file app_main.c
 * @brief Safe Robotics task-layer demo: motor A at 50 % for 2 s on the top button.
 *
 * Nothing moves until the top button is pressed. A 5 s watchdog is set and fed
 * while the motor runs and while waiting; the drive stops early if the top
 * button is pressed again or the module leaves. Only MOTOR A is driven: no
 * stepper, servo or switched output is started. The bottom button stops
 * everything, ends the SDK and returns to kodeOS; holding it goes home through
 * kodeOS.
 */
#include <stdbool.h>
#include <stdint.h>

#include "kode.h"
#include "robotics.h"

/** The name on the launcher and the app's category. */
KODE_APP_MANIFEST("Robotics motor", "tools");

#define MOTOR_POWER_PCT 50    /**< Duty asked of motor A, -100..100. */
#define DRIVE_MS        2000U /**< How long motor A is driven. */
#define DRIVE_STEP_MS   200U  /**< Watchdog feed and abort step during the drive. */
#define WATCHDOG_MS     5000U /**< Everything off after this much silence. */
#define FEED_MS         1000U /**< Watchdog feed period while idle. */
#define WAIT_MS         1000U /**< Longest wait for the module in one turn. */
#define WAIT_TURNS_MAX  5U    /**< Turns between two "no Robotics yet" lines. */
#define POLL_MS         30U   /**< Button poll period. */

/** @brief Start the system, set the watchdog and drive motor A on the top button. */
void app_main(void)
{
    uint32_t wait_turns = 0U;
    uint32_t fed = 0U;

    kode_init();

    if ( !robotics_begin() )
    {
        kode_print("robotics start: %s", robotics_error());
        (void)robotics_end();
        kode_exit();
        return;
    }

    (void)robotics_watchdog_set(WATCHDOG_MS);
    kode_print("Robotics motor: top drives motor A %d%% for %u ms; hold bottom to go home",
               (int)MOTOR_POWER_PCT, (unsigned)DRIVE_MS);
    (void)kode_button_was_pressed("top");
    (void)kode_button_was_pressed("bottom");

    while ( !kode_button_was_pressed("bottom") )
    {
        if ( !robotics_is_present() )
        {
            if ( kode_button_was_pressed("top") )
            {
                kode_print("no Robotics on J3 yet");
            }
            if ( robotics_wait_present(WAIT_MS) )
            {
                wait_turns = 0U;
                (void)robotics_watchdog_set(WATCHDOG_MS);
                kode_print("Robotics found on J3; press top to run motor A");
            }
            else
            {
                wait_turns++;
                if ( wait_turns >= WAIT_TURNS_MAX )
                {
                    wait_turns = 0U;
                    kode_print("no Robotics yet: %s", robotics_error());
                }
            }
            kode_delay(POLL_MS);
            continue;
        }

        wait_turns = 0U;

        if ( kode_button_was_pressed("top") )
        {
            if ( !robotics_motor_drive(ROBOTICS_MOTOR_A, MOTOR_POWER_PCT) )
            {
                kode_print("motor: %s", robotics_error());
            }
            else
            {
                bool stopped = false;

                kode_print("motor A at %d%% for %u ms",
                           (int)MOTOR_POWER_PCT, (unsigned)DRIVE_MS);
                for ( uint32_t t = 0U; t < DRIVE_MS; t += DRIVE_STEP_MS )
                {
                    if ( kode_button_was_pressed("top") )
                    {
                        stopped = true;
                        break;
                    }
                    if ( !robotics_is_present() )
                    {
                        stopped = true;
                        break;
                    }
                    if ( !robotics_watchdog_set(WATCHDOG_MS) )
                    {
                        kode_print("watchdog: %s", robotics_error());
                        stopped = true;
                        break;
                    }
                    kode_delay(DRIVE_STEP_MS);
                }
                if ( stopped )
                {
                    kode_print("stopped early");
                }
                if ( !robotics_motor_coast(ROBOTICS_MOTOR_A) )
                {
                    kode_print("coast: %s", robotics_error());
                }
                else
                {
                    kode_print("motor A coasting; top runs it again");
                }
            }
            fed = 0U;
        }

        kode_delay(POLL_MS);
        fed += POLL_MS;
        if ( fed >= FEED_MS )
        {
            fed = 0U;
            if ( !robotics_watchdog_set(WATCHDOG_MS) )
            {
                kode_print("watchdog: %s", robotics_error());
            }
        }
    }

    if ( !robotics_stop() )
    {
        kode_print("robotics stop: %s", robotics_error());
    }
    if ( !robotics_end() )
    {
        kode_print("robotics end: %s", robotics_error());
    }
    kode_exit();
}

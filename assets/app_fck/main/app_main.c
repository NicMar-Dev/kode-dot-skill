/* SPDX-License-Identifier: GPL-3.0-or-later */
/**
 * @file app_main.c
 * @brief Passive 2.4 GHz Wi-Fi channel and BLE survey with the F*CK task layer (fck.h).
 *
 * Nothing is scanned at start-up and nothing is ever transmitted. On the top
 * button the app runs a passive 2.4 GHz Wi-Fi channel survey and then a
 * passive BLE scan, logging only counts, channels and signal levels: never a
 * network name, device address or payload. The bottom button ends the SDK and
 * returns to kodeOS; holding it goes home through kodeOS.
 */
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

#include "kode.h"
#include "fck.h"

/** The name on the launcher and the app's category. */
KODE_APP_MANIFEST("F*CK survey", "tools");

#define DWELL_MS        200U  /**< Listen time on each 2.4 GHz channel. */
#define BLE_SECONDS     5U    /**< Passive BLE scan length, 1..60 s. */
#define WAIT_MS         1000U /**< Longest wait for the module in one turn. */
#define WAIT_TURNS_MAX  5U    /**< Turns between two "no F*CK yet" lines. */
#define POLL_MS         30U   /**< Button poll period. */

#define ARRAY_LEN(a) (sizeof(a) / sizeof((a)[0]))

/* Static, not on the task stack: the result arrays are about 15 KB together. */
static fck_wifi_channel_t s_channels[FCK_WIFI_CHANNEL_2G_MAX];
static fck_ble_device_t s_devices[FCK_BLE_DEVICE_MAX];

/** @brief Run the two passive scans and print counts and levels only. */
static void run_survey(void)
{
    size_t count = 0U;
    size_t devices = 0U;

    if ( fck_wifi_channels(FCK_BAND_2G, DWELL_MS, s_channels,
                           ARRAY_LEN(s_channels), &count) )
    {
        kode_print("2.4 GHz survey: %u channel(s), dwell %u ms",
                   (unsigned)count, (unsigned)DWELL_MS);
        for ( size_t i = 0U; i < count; i++ )
        {
            const fck_wifi_channel_t *c = &s_channels[i];

            if ( 0U == c->frames )
            {
                kode_print("  ch %2u: quiet", (unsigned)c->channel);
            }
            else
            {
                kode_print("  ch %2u: %lu frames, max %d dBm",
                           (unsigned)c->channel, (unsigned long)c->frames,
                           (int)c->rssi_max);
            }
        }
    }
    else
    {
        kode_print("wifi channels: %s", fck_error());
    }

    if ( fck_ble_scan(BLE_SECONDS, s_devices, ARRAY_LEN(s_devices), &devices) )
    {
        kode_print("BLE passive scan (%u s): %u advertiser(s); names/addresses not logged",
                   (unsigned)BLE_SECONDS, (unsigned)devices);
    }
    else
    {
        kode_print("ble scan: %s", fck_error());
    }
}

/** @brief Start the system, wait for the module and run a passive survey on the top button. */
void app_main(void)
{
    uint32_t wait_turns = 0U;

    kode_init();

    if ( !fck_begin() )
    {
        kode_print("fck start: %s", fck_error());
        (void)fck_end();
        kode_exit();
        return;
    }

    kode_print("F*CK survey: top runs passive Wi-Fi/BLE scans (no transmit); hold bottom to go home");
    (void)kode_button_was_pressed("top");
    (void)kode_button_was_pressed("bottom");

    while ( !kode_button_was_pressed("bottom") )
    {
        if ( !fck_is_present() )
        {
            if ( kode_button_was_pressed("top") )
            {
                kode_print("no F*CK on J3 yet");
            }
            if ( fck_wait_present(WAIT_MS) )
            {
                wait_turns = 0U;
                kode_print("F*CK found on J3; press top for a passive survey");
            }
            else
            {
                wait_turns++;
                if ( wait_turns >= WAIT_TURNS_MAX )
                {
                    wait_turns = 0U;
                    kode_print("no F*CK yet: %s", fck_error());
                }
            }
            kode_delay(POLL_MS);
            continue;
        }

        wait_turns = 0U;

        if ( kode_button_was_pressed("top") )
        {
            kode_print("running passive survey (about 10 s)...");
            run_survey();
            kode_print("survey done; top runs it again");
        }

        kode_delay(POLL_MS);
    }

    if ( !fck_end() )
    {
        kode_print("fck end: %s", fck_error());
    }
    kode_exit();
}

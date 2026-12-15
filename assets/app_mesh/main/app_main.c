/* SPDX-License-Identifier: GPL-3.0-or-later */
/**
 * @file app_main.c
 * @brief Receive-only LoRa demo on 868 MHz with the Mesh task layer (mesh.h).
 *
 * Nothing is configured or received until the top button is pressed. The top
 * button configures 868 MHz at SF9 and turns continuous receive on; pressing
 * it again toggles the receiver. The bottom button stops, ends the SDK and
 * returns to kodeOS; holding it goes home through kodeOS. This app never
 * transmits.
 */
#include <stdbool.h>
#include <stdint.h>

#include "kode.h"
#include "mesh.h"

/** The name on the launcher and the app's category. */
KODE_APP_MANIFEST("Mesh receive", "tools");

#define SPREADING_FACTOR 9U    /**< LoRa spreading factor: 7..12 in the region plan. */
#define WAIT_MS          1000U /**< Longest wait for the module in one turn. */
#define WAIT_TURNS_MAX   5U    /**< Turns between two "no Mesh yet" lines. */
#define POLL_MS          30U   /**< Button poll period. */

static mesh_packet_t s_packet; /**< Static: a received packet holds a 255-byte payload. */

/** @brief Start the system, wait for the module and receive LoRa packets on demand. */
void app_main(void)
{
    bool radio_ready = false;
    bool receiving = false;
    uint32_t wait_turns = 0U;
    uint32_t heard = 0U;

    kode_init();

    if ( !mesh_begin() )
    {
        kode_print("mesh start: %s", mesh_error());
        (void)mesh_end();
        kode_exit();
        return;
    }

    kode_print("Mesh receive: top starts/stops 868 MHz SF9 RX; hold bottom to go home");
    (void)kode_button_was_pressed("top");
    (void)kode_button_was_pressed("bottom");

    while ( !kode_button_was_pressed("bottom") )
    {
        if ( !mesh_is_present() )
        {
            radio_ready = false;
            receiving = false;
            if ( kode_button_was_pressed("top") )
            {
                kode_print("no Mesh on J3 yet");
            }
            if ( mesh_wait_present(WAIT_MS) )
            {
                wait_turns = 0U;
                kode_print("Mesh found on J3; press top to start the receiver");
            }
            else
            {
                wait_turns++;
                if ( wait_turns >= WAIT_TURNS_MAX )
                {
                    wait_turns = 0U;
                    kode_print("no Mesh yet: %s", mesh_error());
                }
            }
            kode_delay(POLL_MS);
            continue;
        }

        wait_turns = 0U;

        if ( kode_button_was_pressed("top") )
        {
            if ( !radio_ready )
            {
                if ( !mesh_radio_begin(MESH_BAND_SUB_GHZ, SPREADING_FACTOR,
                                       MESH_REGION_SUB_GHZ_DBM_X10) )
                {
                    kode_print("radio: %s", mesh_error());
                }
                else
                {
                    radio_ready = true;
                    if ( !mesh_radio_receive(true) )
                    {
                        kode_print("receive on: %s", mesh_error());
                    }
                    else
                    {
                        receiving = true;
                        kode_print("receiving on 868 MHz SF%u (RX only; no transmit)",
                                   (unsigned)SPREADING_FACTOR);
                    }
                }
            }
            else
            {
                bool     want = true;
                const char *state = "on";

                if ( receiving )
                {
                    want = false;
                    state = "off";
                }
                if ( !mesh_radio_receive(want) )
                {
                    kode_print("receive %s: %s", state, mesh_error());
                }
                else
                {
                    receiving = want;
                    kode_print("receiver %s", state);
                }
            }
        }

        if ( receiving )
        {
            while ( mesh_radio_read(&s_packet) )
            {
                const char *crc = "bad/none";

                if ( s_packet.crc_valid )
                {
                    crc = "ok";
                }
                heard++;
                kode_print("rx %lu: %u bytes, RSSI %.0f dBm, SNR %.1f dB, CRC %s",
                           (unsigned long)heard, (unsigned)s_packet.length,
                           (double)s_packet.rssi_dbm, (double)s_packet.snr_db, crc);
            }
        }

        kode_delay(POLL_MS);
    }

    (void)mesh_stop();
    if ( !mesh_end() )
    {
        kode_print("mesh end: %s", mesh_error());
    }
    kode_exit();
}

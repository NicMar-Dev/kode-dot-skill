/* SPDX-License-Identifier: GPL-3.0-or-later */
/**
 * @file app_main.c
 * @brief The entry point: bring kodeOS's services up, then start the UI AO.
 */
#include "kode_sys.h"

#include "app_ao.h"

/** The name on the launcher and the app's category. */
KODE_APP_MANIFEST("UI Kit", "tools");

/** @brief ESP-IDF's entry point. */
void app_main(void)
{
    kode_init();
    AppAo_ctor();
    AppAo_start();
}

/* SPDX-License-Identifier: GPL-3.0-or-later */
#include "kode.h"
#include <stdio.h>

KODE_APP_MANIFEST("Motion logger", "tools");

#include <math.h>
#include <string.h>

static const char header[] = "elapsed_ms,ax_mg,ay_mg,az_mg\n";
static char path[32];
static uint32_t expected;

static bool begin_log(kode_widget_t status)
{
    uint64_t total, available;
    if (!kode_file_space("sd", &total, &available)) {
        kode_widget_set_text(status, "Check microSD");
        return false;
    }
    if (available < 65536U) {
        kode_widget_set_text(status, "Card full");
        return false;
    }
    for (unsigned i = 0; i < 1000; ++i) {
        snprintf(path, sizeof(path), "sd/log%03u.csv", i);
        kode_file_status_t file = kode_file_status(path);
        if (kode_error()[0]) break;
        if (file.exists) continue;
        if (!kode_file_append(path, header)) break;
        expected = sizeof(header) - 1;
        kode_widget_set_text(status, "%s", path);
        return true;
    }
    kode_widget_set_text(status, "Check card or log names");
    return false;
}

static bool append_sample(uint32_t elapsed)
{
    kode_imu_t imu = kode_imu_read();
    char row[80];
    if (!isfinite(imu.accel_x) || !isfinite(imu.accel_y) || !isfinite(imu.accel_z)) {
        snprintf(row, sizeof(row), "%lu,,,\n", (unsigned long)elapsed);
    } else {
        snprintf(row, sizeof(row), "%lu,%d,%d,%d\n", (unsigned long)elapsed,
                 (int)(imu.accel_x * 1000), (int)(imu.accel_y * 1000), (int)(imu.accel_z * 1000));
    }
    kode_file_status_t file = kode_file_status(path);
    if (!file.exists || file.is_folder || file.size != expected || !kode_file_append(path, row))
        return false;
    expected += strlen(row);
    return true;
}

void app_main(void)
{
    kode_init();
    kode_screen_new("Motion logger");
    kode_widget_t status = kode_screen_add_text("Ready");
    kode_widget_t count = kode_screen_add_text("0 rows");
    kode_widget_t toggle = kode_screen_add_button("Start / Stop");
    bool running = false;
    uint32_t start = 0, last = 0, rows = 0;
    for (;;) {
        if (kode_widget_was_pressed(toggle)) {
            if (running) {
                running = false;
                kode_widget_set_text(status, "Stopped %s", path);
            } else if (begin_log(status)) {
                running = true;
                start = kode_uptime_ms();
                last = start - 1000U;
                rows = 0;
            }
        }
        uint32_t now = kode_uptime_ms();
        if (running && now - last >= 1000U) {
            last = now;
            if (append_sample(now - start)) {
                ++rows;
                kode_widget_set_text(count, "%lu rows", (unsigned long)rows);
            } else {
                running = false;
                kode_widget_set_text(status, "Stopped. Check file or SD");
            }
        }
        kode_delay(50);
    }
}

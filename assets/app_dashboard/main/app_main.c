/* SPDX-License-Identifier: GPL-3.0-or-later */
#include "kode.h"
#include "app_ao.h"
#include "freertos/FreeRTOS.h"
#include "freertos/queue.h"
#include <assert.h>

KODE_APP_MANIFEST("Sensor dashboard", "tools");

static QueueHandle_t samples;

bool dashboard_read(DashboardSample *out)
{
    return xQueueReceive(samples, out, 0) == pdTRUE;
}

void app_main(void)
{
    kode_init();
    samples = xQueueCreate(1, sizeof(DashboardSample));
    assert(samples);
    AppAo_ctor();
    AppAo_start();
    for (;;) {
        kode_imu_t imu = kode_imu_read();
        DashboardSample sample = { .g = { imu.accel_x, imu.accel_y, imu.accel_z } };
        sample.heading = kode_mag_heading();
        sample.battery = kode_battery_level();
        if (kode_error()[0]) sample.battery = -1;
        xQueueOverwrite(samples, &sample);
        kode_delay(500);
    }
}

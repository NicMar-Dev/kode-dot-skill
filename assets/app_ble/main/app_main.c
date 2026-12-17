/* SPDX-License-Identifier: GPL-3.0-or-later */
#include "kode.h"

KODE_APP_MANIFEST("BLE scanner", "wireless");

static kode_ble_device_t devices[8];

void app_main(void)
{
    kode_init();
    kode_screen_new("Nearby BLE");
    kode_widget_t status = kode_screen_add_text("Tap Scan to listen");
    kode_widget_t device = kode_screen_add_text("-");
    kode_widget_t scan = kode_screen_add_button("Scan");
    kode_widget_t next = kode_screen_add_button("Next");
    int count = 0, index = 0;
    for (;;) {
        if (kode_widget_was_pressed(scan)) {
            kode_widget_set_text(status, "Listening for 3 seconds");
            kode_widget_set_text(device, "-");
            count = kode_ble_scan(devices, 8, 3000);
            index = 0;
            if (count < 0) kode_widget_set_text(status, "Scan failed. Retry");
            if (count == 0) kode_widget_set_text(status, "No devices found");
        } else if (count > 0 && kode_widget_was_pressed(next)) {
            index = (index + 1) % count;
        } else {
            kode_delay(50);
            continue;
        }
        if (count > 0) {
            const kode_ble_device_t *d = &devices[index];
            kode_widget_set_text(status, "%d/%d   %d dBm", index + 1, count, (int)d->rssi);
            kode_widget_set_text(device, "%s", d->name[0] ? d->name : d->address);
        }
    }
}

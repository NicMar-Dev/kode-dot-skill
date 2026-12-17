/* SPDX-License-Identifier: GPL-3.0-or-later */
#include "kode.h"

KODE_APP_MANIFEST("HTTPS reader", "wireless");

#include "cJSON.h"
#define URL "https://jsonplaceholder.typicode.com/todos/1"

static void fetch(kode_widget_t status)
{
    if (!kode_wifi_is_connected()) {
        kode_widget_set_text(status, "Join Wi-Fi in Settings");
        return;
    }
    if (kode_time_unix() < 0) {
        kode_widget_set_text(status, "Wait for clock sync");
        return;
    }
    kode_widget_set_text(status, "Loading...");
    const char *body = kode_http_get(URL, NULL);
    unsigned code = kode_http_status();
    if (!body || code < 200 || code >= 300) {
        kode_widget_set_text(status, "Request failed (%u)", code);
        return;
    }
    cJSON *root = cJSON_ParseWithOpts(body, NULL, 1);
    const cJSON *title = cJSON_GetObjectItemCaseSensitive(root, "title");
    kode_widget_set_text(status, "%.120s", cJSON_IsString(title) ? title->valuestring : "Invalid JSON title");
    cJSON_Delete(root);
}

void app_main(void)
{
    kode_init();
    kode_screen_new("HTTPS reader");
    kode_widget_t status = kode_screen_add_text("Ready");
    kode_widget_t load = kode_screen_add_button("Fetch");
    for (;;) {
        if (kode_widget_was_pressed(load)) fetch(status);
        kode_delay(50);
    }
}

/* SPDX-License-Identifier: GPL-3.0-or-later */
#include "kode.h"

KODE_APP_MANIFEST("MQTT telemetry", "wireless");

#include <stdio.h>
#include <string.h>

// Replace with your own TLS broker. No credentials in the firmware.
#define BROKER "mqtts://broker.example.invalid"
#define INBOX "kode/demo/in"
#define OUTBOX "kode/demo/battery"

// Set once before listener registration. Never replace the screen.
static kode_widget_t last;

static void on_message(const kode_event_t *event)
{
    if (strcmp(event->source, INBOX) == 0)
        kode_widget_set_text(last, "%.120s", event->text);
}

static bool connect_and_subscribe(kode_widget_t status)
{
    if (!kode_wifi_is_connected() || kode_time_unix() < 0) {
        kode_widget_set_text(status, "Check Wi-Fi and clock");
        return false;
    }
    if (strstr(BROKER, ".invalid")) {
        kode_widget_set_text(status, "Configure BROKER first");
        return false;
    }
    kode_widget_set_text(status, "Connecting...");
    if (!kode_mqtt_connect(BROKER)) {
        kode_widget_set_text(status, "Connection failed");
        return false;
    }
    if (!kode_mqtt_subscribe(INBOX)) {
        kode_mqtt_disconnect();
        kode_widget_set_text(status, "Subscribe failed");
        return false;
    }
    kode_widget_set_text(status, "Listening");
    return true;
}

void app_main(void)
{
    kode_init();
    kode_screen_new("MQTT telemetry");
    kode_widget_t status = kode_screen_add_text("Disconnected");
    last = kode_screen_add_text("No messages");
    kode_widget_t toggle = kode_screen_add_button("Connect / Stop");
    kode_widget_t send = kode_screen_add_button("Send battery");
    if (!kode_event_add_listener(KODE_EVENT_MQTT_MESSAGE, on_message)) {
        kode_widget_set_text(status, "Listener unavailable");
        return;
    }
    bool online = false;
    for (;;) {
        if (online && (!kode_wifi_is_connected() || !kode_mqtt_is_connected())) {
            kode_mqtt_disconnect();
            online = false;
            kode_widget_set_text(status, "Offline. Reconnect");
        }
        if (kode_widget_was_pressed(toggle)) {
            if (online) {
                kode_mqtt_disconnect();
                online = false;
                kode_widget_set_text(status, "Disconnected");
            } else {
                online = connect_and_subscribe(status);
            }
        }
        if (kode_widget_was_pressed(send)) {
            if (online) {
                unsigned level = kode_battery_level();
                char text[32];
                snprintf(text, sizeof(text), "{\"battery\":%u}", level);
                if (kode_error()[0]) kode_widget_set_text(status, "Battery unavailable");
                else kode_widget_set_text(status, "%s", kode_mqtt_publish(OUTBOX, text) ? "Queued" : "Send failed");
            } else {
                kode_widget_set_text(status, "Connect first");
            }
        }
        kode_delay(50);
    }
}

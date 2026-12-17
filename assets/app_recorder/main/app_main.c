/* SPDX-License-Identifier: GPL-3.0-or-later */
#include "kode.h"
#include <stdio.h>

KODE_APP_MANIFEST("Voice recorder", "media");

#define LIMIT_MS 10000U
#define WAV_BYTES_PER_MS 96U

static bool has_room(uint64_t bytes, kode_widget_t status)
{
    uint64_t total, available;
    if (!kode_file_space("sd", &total, &available)) {
        kode_widget_set_text(status, "Check microSD");
        return false;
    }
    if (available < bytes + 65536U) {
        kode_widget_set_text(status, "Card full");
        return false;
    }
    return true;
}

static bool save_clip(uint32_t frames, kode_widget_t status)
{
    if (!has_room((uint64_t)frames * 2U, status)) return false;
    for (unsigned i = 0; i < 1000; ++i) {
        // Leave any unfinished SDK write or backup alone.
        char path[32];
        const char *suffix[] = { ".tmp", ".bak", "" };
        bool taken = false;
        for (unsigned j = 0; j < 3; ++j) {
            snprintf(path, sizeof(path), "sd/clip%03u.wav%s", i, suffix[j]);
            kode_file_status_t file = kode_file_status(path);
            if (kode_error()[0]) {
                kode_widget_set_text(status, "Check microSD");
                return false;
            }
            if (file.exists) {
                taken = true;
                break;
            }
        }
        if (taken) continue;
        if (!kode_audio_record_save(path)) {
            kode_widget_set_text(status, "Save failed. Retry");
            return false;
        }
        kode_widget_set_text(status, "Saved %s", path);
        return true;
    }
    kode_widget_set_text(status, "No free clip names");
    return false;
}

void app_main(void)
{
    kode_init();
    kode_screen_new("Voice recorder");
    kode_widget_t status = kode_screen_add_text("Ready. Limit 10 s");
    kode_widget_t state = kode_screen_add_text("Mic off");
    kode_widget_t start = kode_screen_add_button("Record");
    kode_widget_t stop = kode_screen_add_button("Stop / Retry save");
    bool active = false;
    uint32_t pending = 0;
    for (;;) {
        bool record = kode_widget_was_pressed(start);
        bool save = kode_widget_was_pressed(stop);
        if (active) {
            if (save && !kode_audio_record_stop()) {
                kode_widget_set_text(status, "Stop failed. Retry");
            }
            kode_audio_record_status_t clip = kode_audio_record_status();
            if (clip.recording) {
                kode_widget_set_text(state, "Mic on   %lu ms", (unsigned long)clip.ms);
            } else {
                active = false;
                pending = clip.frames;
                save = true;
                kode_widget_set_text(state, "Mic off");
                if (!pending) kode_widget_set_text(status, "No audio captured");
            }
        } else if (record && !pending && has_room(LIMIT_MS * WAV_BYTES_PER_MS, status)) {
            active = kode_audio_record_start(LIMIT_MS);
            kode_widget_set_text(status, "%s", active ? "Recording" : "Cannot start mic");
        }
        if (pending && save) {
            if (save_clip(pending, status)) pending = 0;
            kode_widget_set_text(state, "%s", pending ? "Unsaved. Retry before exit" : "Mic off");
        }
        kode_delay(100);
    }
}

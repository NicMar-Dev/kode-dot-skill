/* SPDX-License-Identifier: GPL-3.0-or-later */
#include "kode.h"
#include <stdio.h>

KODE_APP_MANIFEST("WAV player", "media");

#include <string.h>
#include <strings.h>

// Walk one directory page at a time. Never use a truncated entry name.
static bool next_wav(char *path, uint32_t *offset, kode_widget_t status)
{
    path[0] = 0;
    for (;;) {
        const kode_file_list_t *list = kode_file_list_from("sd", *offset);
        if (kode_error()[0]) {
            *offset = 0;
            kode_widget_set_text(status, "Check microSD");
            return false;
        }
        for (uint32_t i = 0; i < list->count; ++i) {
            const kode_file_entry_t *entry = &list->entries[i];
            ++*offset;
            const char *ext = strrchr(entry->name, '.');
            if (entry->is_folder || entry->name_cut || !ext || strcasecmp(ext, ".wav")) continue;
            if (strlen(entry->name) + 4 > KODE_FILE_PATH_MAX) continue;
            strcpy(path, "sd/");
            strcat(path, entry->name);
            kode_widget_set_text(status, "Ready");
            return true;
        }
        if (!list->more || !list->count) {
            *offset = 0;
            kode_widget_set_text(status, "End. Next scans again");
            return false;
        }
    }
}

void app_main(void)
{
    kode_init();
    kode_screen_new("WAV player");
    kode_widget_t track = kode_screen_add_text("Tap Next to scan");
    kode_widget_t status = kode_screen_add_text("48 kHz mono 16-bit");
    kode_widget_t next = kode_screen_add_button("Next");
    kode_widget_t play = kode_screen_add_button("Play / Stop");
    char path[KODE_FILE_PATH_MAX] = {0};
    uint32_t offset = 0;
    bool playing = false;
    kode_delay(1500);
    for (;;) {
        if (playing && !kode_audio_is_playing()) {
            playing = false;
            kode_widget_set_text(status, "Stopped");
        }
        if (kode_widget_was_pressed(next)) {
            if (playing && !kode_audio_play_stop()) {
                kode_widget_set_text(status, "Stop failed");
            } else {
                playing = false;
                bool found = next_wav(path, &offset, status);
                kode_widget_set_text(track, "%s", found ? path : "No selection");
            }
        } else if (kode_widget_was_pressed(play)) {
            if (playing) {
                if (kode_audio_play_stop()) playing = false;
                kode_widget_set_text(status, "%s", playing ? "Stop failed" : "Stopped");
            } else if (path[0]) {
                playing = kode_audio_play_start(path);
                kode_widget_set_text(status, "%s", playing ? "Playing" : "Check WAV or card");
            } else kode_widget_set_text(status, "Select a WAV first");
        }
        kode_delay(50);
    }
}

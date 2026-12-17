/* SPDX-License-Identifier: GPL-3.0-or-later */
#include "kode.h"
#include <stdio.h>

KODE_APP_MANIFEST("SD browser", "tools");

#include <string.h>

void app_main(void)
{
    kode_init();
    kode_screen_new("SD browser");
    kode_widget_t location = kode_screen_add_text("sd");
    kode_widget_t name = kode_screen_add_text("-");
    kode_widget_t info = kode_screen_add_text("-");
    kode_widget_t next = kode_screen_add_button("Next / Refresh");
    kode_widget_t open_dir = kode_screen_add_button("Open");
    kode_widget_t up = kode_screen_add_button("Up");
    char folder[KODE_FILE_PATH_MAX] = "sd";
    uint32_t offset = 0;
    const kode_file_entry_t *entry = NULL;
    bool reload = true;
    for (;;) {
        if (kode_widget_was_pressed(up)) {
            char *slash = strrchr(folder, '/');
            if (slash) *slash = 0;
            offset = 0;
            reload = true;
        } else if (kode_widget_was_pressed(next)) {
            offset = entry ? offset + 1 : 0;
            reload = true;
        } else if (kode_widget_was_pressed(open_dir) && entry && entry->is_folder) {
            if (entry->name_cut || strlen(folder) + strlen(entry->name) + 2 > sizeof(folder)) {
                kode_widget_set_text(info, "Path too long");
            } else {
                strcat(folder, "/");
                strcat(folder, entry->name);
                offset = 0;
                reload = true;
            }
        }
        if (reload) {
            reload = false;
            kode_widget_set_text(location, "%s", folder);
            const kode_file_list_t *page = kode_file_list_from(folder, offset);
            bool error = kode_error()[0] != 0;
            entry = page->count ? &page->entries[0] : NULL;
            if (!entry) {
                kode_widget_set_text(name, "-");
                kode_widget_set_text(info, "%s", error ? "Check card or folder" :
                                     (offset ? "End. Next restarts" : "Empty folder"));
            } else {
                kode_widget_set_text(name, "%s%s", entry->name, entry->name_cut ? "..." : "");
                if (entry->is_folder) kode_widget_set_text(info, "Folder");
                else kode_widget_set_text(info, "%lu bytes", (unsigned long)entry->size);
            }
        }
        kode_delay(50);
    }
}

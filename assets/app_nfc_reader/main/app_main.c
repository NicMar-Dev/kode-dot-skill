/* SPDX-License-Identifier: GPL-3.0-or-later */
#include "kode.h"
#include <stdio.h>
#include <string.h>
KODE_APP_MANIFEST("NFC reader", "tools");
void app_main(void){
 kode_init();
 kode_screen_new("NFC reader");
 kode_widget_t status=kode_screen_add_text("Ready");
 kode_widget_t action=kode_screen_add_button("Read");
 for(;;){
 if (kode_widget_was_pressed(action)) {
 kode_tag_t tag=kode_nfc_read_id(5000);
 kode_widget_set_text(status,"%s",tag.ok?tag.id:"No tag. Retry");
}
 kode_delay(50);
 }
}

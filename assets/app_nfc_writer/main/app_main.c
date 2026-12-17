/* SPDX-License-Identifier: GPL-3.0-or-later */
#include "kode.h"
#include <stdio.h>
#include <string.h>
KODE_APP_MANIFEST("NFC writer", "tools");
void app_main(void){
 kode_init();
 kode_screen_new("NFC writer");
 kode_widget_t status=kode_screen_add_text("Ready");
 kode_widget_t action=kode_screen_add_button("Write and verify");
 for(;;){
 if (kode_widget_was_pressed(action)) {
 bool ok=kode_nfc_write(KODE_NFC_TEXT,"Hello Kode Dot",5000);
 kode_widget_set_text(status,"%s",ok?"Written. Keep tag near":"Write failed. Retry");
 if(ok){
 const char *text=kode_nfc_read(KODE_NFC_TEXT,5000);
 kode_widget_set_text(status,"%s",strcmp(text,"Hello Kode Dot")==0?"Verified":"Verification failed");
 }
}
 kode_delay(50);
 }
}

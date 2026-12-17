/* SPDX-License-Identifier: GPL-3.0-or-later */
#include "kode.h"
#include <stdio.h>
#include <string.h>
KODE_APP_MANIFEST("IR remote", "tools");
void app_main(void){
 kode_init();
 kode_screen_new("IR remote");
 kode_widget_t status=kode_screen_add_text("Ready");
 kode_widget_t action=kode_screen_add_button("Send");
 for(;;){
 if (kode_widget_was_pressed(action)) {
 bool ok=kode_ir_send(KODE_IR_NEC,0x00,0x10);
 kode_widget_set_text(status,"%s",ok?"Sent NEC 00 / 10":"Send failed");
}
 kode_delay(50);
 }
}

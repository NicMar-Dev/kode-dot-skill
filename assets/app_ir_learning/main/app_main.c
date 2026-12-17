/* SPDX-License-Identifier: GPL-3.0-or-later */
#include "kode.h"
#include <stdio.h>
#include <string.h>
KODE_APP_MANIFEST("IR learning", "tools");
void app_main(void){
 kode_init();
 kode_screen_new("IR learning");
 kode_widget_t status=kode_screen_add_text("Ready");
 kode_widget_t action=kode_screen_add_button("Read");
 for(;;){
 if (kode_widget_was_pressed(action)) {
 kode_ir_code_t code=kode_ir_receive(5000);
 if(!code.ok) kode_widget_set_text(status,"No signal. Retry");
 else if(strcmp(code.protocol,KODE_IR_NEC)!=0) kode_widget_set_text(status,"Unsupported protocol");
 else {
 char text[96];
 snprintf(text,sizeof(text),"# kode ir capture v1\n\nnec 0x%04lx 0x%04lx\n",(unsigned long)code.address,(unsigned long)code.command);
 unsigned i;
 for(i=0;i<1000;i++){
 char path[40];snprintf(path,sizeof(path),"sd/remote%03u.txt",i);
 kode_file_status_t file=kode_file_status(path);
 if(kode_error()[0]) {kode_widget_set_text(status,"Check microSD");break;}
 if(file.exists)continue;
 bool ok=kode_file_write(path,text);
 kode_widget_set_text(status,"%s",ok?path:"Save failed");break;
 }
 if(i==1000)kode_widget_set_text(status,"No free names");
 }
}
 kode_delay(50);
 }
}

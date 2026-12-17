/* SPDX-License-Identifier: GPL-3.0-or-later */
/**
 * @file app_ao.h
 * @brief The UI Active Object: it owns kscreen and builds the kui screens.
 */
#ifndef APP_AO_H_
#define APP_AO_H_

#include "kode_sys.h"

#ifdef __cplusplus
extern "C" {
#endif

typedef struct {
    float g[3];
    float heading;
    int battery;
} DashboardSample;

bool dashboard_read(DashboardSample *out);

/** @brief The one Active Object, opaque outside app_ao.c. */
extern QActive * const AO_App;

/** @brief Construct the Active Object; call after kode_init(). */
void AppAo_ctor(void);

/** @brief Start its task, queue and stack. */
void AppAo_start(void);

#ifdef __cplusplus
}
#endif

#endif /* APP_AO_H_ */

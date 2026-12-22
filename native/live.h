#pragma once
#include <stdint.h>

// Borrowed, top-down BGRA. High byte ignored. Stride is measured in pixels.
typedef struct {
    const uint32_t *pixels;
    int32_t width, height, stride;
    uint64_t time_ms;
} GisFrame;

enum GisEvent { GIS_START, GIS_FRAME, GIS_RESET, GIS_STOP };
enum GisAction { GIS_NONE, GIS_F, GIS_SPACE };
typedef int (*GisLive)(int event, const GisFrame *frame);

#ifdef GIS_LIVE_PLUGIN
#define GIS_LIVE_EXPORT __declspec(dllexport)

#ifdef __cplusplus
extern "C"
#endif
    GIS_LIVE_EXPORT int gis_live_v1(int event, const GisFrame *frame);
#endif

#pragma once
#include <stdint.h>
typedef struct { int32_t left, top, width, height, windowWidth, windowHeight; } Area;
typedef struct { int32_t x, y; } Point;
typedef int (*Place)(const Area*, Point*);
#ifdef GIS_PLUGIN
#define GIS_EXPORT __declspec(dllexport)
#else
#define GIS_EXPORT
#endif
#ifdef __cplusplus
extern "C"
#endif
GIS_EXPORT int gis_place_v1(const Area*, Point*);

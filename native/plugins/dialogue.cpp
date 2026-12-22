#define GIS_LIVE_PLUGIN
#include "vision.h"

int gis_live_v1(int event, const GisFrame *frame) {
    if (event != GIS_FRAME)
        return event == GIS_START;
    View v{*frame};
    if (v.blocked() || v.normal() || !v.dialogue())
        return GIS_NONE;
    return GIS_SPACE;
}

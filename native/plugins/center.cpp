#define GIS_PLUGIN
#include "plugin.h"

int gis_place_v1(const Area* a, Point* p) {
    p->x = a->left + (a->width - a->windowWidth) / 2;
    p->y = a->top + (a->height - a->windowHeight) / 2;
    return 1;
}

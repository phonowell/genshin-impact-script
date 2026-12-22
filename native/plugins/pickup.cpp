#define GIS_LIVE_PLUGIN
#include "vision.h"

static bool forbidden(View v, Hit h) {
    static constexpr uint32_t shapes[][2] = {
#include "shapes.inc"
    };
    for (auto &shape : shapes)
        if (v.pixel(h.x, h.y + 1) == shape[0] && v.pixel(h.x + 1, h.y) == shape[1])
            return true;
    return false;
}

int gis_live_v1(int event, const GisFrame *frame) {
    if (event != GIS_FRAME)
        return event == GIS_START;
    View v{*frame};
    if (v.blocked() || !v.normal() || v.has(45, 79, 55, 82, 0xffc300))
        return GIS_NONE;
    if (v.has(1, 9, 3, 13, 0x38425c) && v.has(1, 9, 3, 13, 0xffffff))
        return GIS_NONE;
    auto prompt = v.find(v.x(57), v.y(30), v.x(59), v.y(70), {0x323232}, true);
    if (!prompt)
        return GIS_NONE;
    int y = prompt.y;
    auto title = v.find(v.x(63), y, v.x(65), y + 20,
                        {0xffffff, 0xcccccc, 0xacff45, 0x4ff4ff, 0xf998ff}, true);
    if (!title)
        return GIS_NONE;
    if (title.color == 0xffffff) {
        auto icon = v.find(v.x(61), y - v.y(1), v.x(63), y, {0xffffff});
        if (!icon || forbidden(v, icon))
            return GIS_NONE;
    }
    return GIS_F;
}

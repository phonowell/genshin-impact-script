#pragma once
#include "live.h"
#include <algorithm>
#include <initializer_list>

struct Hit {
    int x = -1, y = -1;
    uint32_t color = 0;
    explicit operator bool() const { return x >= 0; }
};

struct View {
    const GisFrame &f;
    int x(int pct) const { return (f.width * pct + 50) / 100; }
    int y(int pct) const { return (f.height * pct + 50) / 100; }
    uint32_t pixel(int i, int j) const {
        if (i < 0 || i >= f.width || j < 0 || j >= f.height)
            return UINT32_MAX;
        return f.pixels[size_t(j) * f.stride + i] & 0xffffff;
    }
    Hit find(int left, int top, int right, int bottom, std::initializer_list<uint32_t> colors,
             bool requireCluster = false) const {
        for (int j = std::max(top, 0); j <= std::min(bottom, f.height - 1); ++j)
            for (int i = std::max(left, 0); i <= std::min(right, f.width - 1); ++i) {
                auto c = pixel(i, j);
                for (auto wanted : colors)
                    if (c == wanted && (!requireCluster || cluster({i, j, c}, left, right, bottom)))
                        return {i, j, c};
            }
        return {};
    }
    bool has(int l, int t, int r, int b, uint32_t c) const {
        return bool(find(x(l), y(t), x(r), y(b), {c}));
    }
    bool blocked() const {
        auto edge = pixel(f.width - 1, y(50));
        if (edge == 0 || edge == 0xffffff || edge == 0x1c1c22)
            return true;
        for (int l : {1, 95})
            if (has(l, 3, l + 2, 6, 0x3b4255) && has(l, 3, l + 2, 6, 0xece5d8))
                return true;
        return false;
    }
    bool cluster(Hit h, int left, int right, int bottom) const {
        unsigned count = 0;
        for (int j = h.y; j <= std::min(bottom, h.y + 4); ++j)
            for (int i = std::max(left, h.x - 4); i <= std::min(right, h.x + 4); ++i)
                if (pixel(i, j) == h.color && ++count >= 5)
                    return true;
        return false;
    }
    bool normal() const { return has(2, 17, 4, 21, 0xffffff) || has(1, 9, 3, 13, 0xffffff); }
    bool dialogue() const {
        return find(x(45), y(79), x(55), y(82), {0xffc300}, true) &&
               find(x(22), y(82), x(78), y(94), {0xffffff}, true) &&
               !find(x(65), y(40), x(70), y(80), {0x806200, 0xffcc32, 0xffffff});
    }
};

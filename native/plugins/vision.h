#pragma once
#include "live.h"
#include <algorithm>
#include <initializer_list>

// Pixel bounds are half-open. A shared edge belongs to just one region.
struct Region {
    int left, top, right, bottom;
};

struct View {
    const GisFrame &f;
    int x(int pct) const { return (f.width * pct + 50) / 100; }
    int y(int pct) const { return (f.height * pct + 50) / 100; }
    // Percentage ranges include both endpoints in the original scene rules.
    Region area(int l, int t, int r, int b) const { return {x(l), y(t), x(r) + 1, y(b) + 1}; }
    uint32_t pixel(int i, int j) const {
        if (i < 0 || i >= f.width || j < 0 || j >= f.height)
            return UINT32_MAX;
        return f.pixels[size_t(j) * f.stride + i] & 0xffffff;
    }

    static constexpr int required = 5;

    // The caller has already matched the seed. Count up to five connected
    // pixels, including diagonals, without allocating a frame-sized map.
    template <class Matches>
    static bool connected(Region region, int i, int j, Matches matches) {
        struct Point { int x, y; };
        Point seen[required] = {{i, j}};
        int count = 1;
        for (int k = 0; k < count; ++k) {
            auto p = seen[k];
            for (int y = std::max(region.top, p.y - 1); y < std::min(region.bottom, p.y + 2); ++y)
                for (int x = std::max(region.left, p.x - 1); x < std::min(region.right, p.x + 2); ++x) {
                    if (!matches(x, y))
                        continue;
                    auto visited = [x, y](Point q) { return q.x == x && q.y == y; };
                    if (std::any_of(seen, seen + count, visited))
                        continue;
                    seen[count++] = {x, y};
                    if (count == required)
                        return true;
                }
        }
        return false;
    }

    bool cluster(Region region, int i, int j, uint32_t color) const {
        return connected(region, i, j, [&](int x, int y) { return pixel(x, y) == color; });
    }

    bool contains(Region region, std::initializer_list<uint32_t> colors, bool grouped) const {
        for (int j = region.top; j < region.bottom; ++j)
            for (int i = region.left; i < region.right; ++i) {
                auto c = pixel(i, j);
                for (auto wanted : colors)
                    if (c == wanted && (!grouped || cluster(region, i, j, c)))
                        return true;
            }
        return false;
    }
    bool has(int l, int t, int r, int b, uint32_t c) const {
        return contains(area(l, t, r, b), {c}, false);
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
    bool normal() const { return has(2, 17, 4, 21, 0xffffff) || has(1, 9, 3, 13, 0xffffff); }
    bool dialogueMarker() const { return contains(area(45, 79, 55, 82), {0xffc300}, true); }
    bool dialogue() const {
        return dialogueMarker() && contains(area(22, 82, 78, 94), {0xffffff}, true) &&
               !contains(area(65, 40, 70, 80), {0x806200, 0xffcc32, 0xffffff}, false);
    }
};

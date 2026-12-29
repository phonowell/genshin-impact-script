#include "plugin.h"
#include "runtime.h"
#include "target.h"
#include <algorithm>
#include <cstdio>
#include <vector>
#define CHECK(x)                                                                                   \
    do {                                                                                           \
        if (!(x)) {                                                                                \
            fprintf(stderr, "failed line %d: %s\n", __LINE__, #x);                                 \
            return 1;                                                                              \
        }                                                                                          \
    } while (0)

// Standalone unit-test process, never linked into gis. The real process token
// gate is tested separately by launching the actual executable.
static bool standard = false;
bool ordinaryUser() { return standard; }

struct Scene {
    int w, h, stride;
    std::vector<uint32_t> pixels;
    uint64_t time = 0;
    int reports = 0, clears = 0, hint = GIS_NONE, grabs = 0;
    bool failed = false;
    Scene(int height)
        : w(height * 16 / 9), h(height), stride(w + 9), pixels(h * stride, 0xff101010) {}
    uint32_t &at(int x, int y) { return pixels[(h * y + 50) / 100 * stride + (w * x + 50) / 100]; }
    void stripe(int x, int y, uint32_t c) { std::fill_n(&at(x, y), 6, c); }
    GisFrame grab(uint64_t now) {
        ++grabs;
        return {failed ? nullptr : pixels.data(), w, h, stride, now};
    }
    void clear() { ++clears; }
    void report(int action) {
        hint = action;
        ++reports;
    }
    int next(Runtime &r, bool change = true) {
        time += 120;
        if (change)
            pixels[h / 4 * stride + w / 4] ^= 1;
        hint = GIS_NONE;
        return r.step(time, *this, [] { return true; }, [&] { return time; }) ? hint : -1;
    }
};

int main(int argc, char **) {
    Target original{};
    original.window = reinterpret_cast<HWND>(1);
    original.pid = 42;
    CHECK(original.sameInstance(original));
    for (int i = 0; i < 6; i++) {
        Target changed = original;
        switch (i) {
        case 0:
            changed.window = nullptr;
            break;
        case 1:
            ++changed.pid;
            break;
        case 2:
            ++changed.created.dwLowDateTime;
            break;
        case 3:
            ++changed.client.right;
            break;
        case 4:
            ++changed.bounds.left;
            break;
        case 5:
            ++changed.work.bottom;
            break;
        }
        CHECK(!original.sameInstance(changed));
    }
    CHECK(!loadApproved(Plugin::Center));
    standard = true;
    if (argc > 1) {
        CHECK(!loadApproved(Plugin::Center));
        CHECK(!loadApproved(Plugin::Pickup));
        CHECK(!GetModuleHandleW(L"center.dll") && !GetModuleHandleW(L"pickup.dll"));
        puts("untrusted modules rejected");
        return 0;
    }
    for (auto id : {Plugin::Center, Plugin::Left}) {
        auto m = loadApproved(id);
        CHECK(m);
        auto fn = reinterpret_cast<Place>(GetProcAddress(m, "gis_place_v1"));
        Area area{-1600, 30, 1600, 900, 320, 480};
        Point p{};
        CHECK(fn && fn(&area, &p) == 1 && p.y == 240 &&
              p.x == (id == Plugin::Center ? -960 : -1600));
        FreeLibrary(m);
    }
    CHECK(Runtime::combine(0, GIS_F, GIS_SPACE) < 0);
    CHECK(Runtime::combine(GIS_F, GIS_SPACE, GIS_SPACE) < 0);
    CHECK(Runtime::combine(0, 99, GIS_SPACE) < 0);
    CHECK(Runtime::combine(-1, GIS_F, GIS_F) < 0);
    for (int h : {720, 1080, 1440, 2160}) {
        Runtime r;
        CHECK(!r.load(Plugin::Center));
        CHECK(r.load(Plugin::Pickup) && !r.load(Plugin::Pickup) && r.load(Plugin::Dialogue));
        Scene s(h);
        s.at(50, 80) = 0xffc300;
        CHECK(!s.next(r) && !s.next(r));
        s.stripe(50, 80, 0xffc300);
        CHECK(!s.next(r) && !s.next(r));
        // Isolated hits before the valid clusters must not mask them.
        s.at(46, 79) = 0xffc300;
        s.at(24, 83) = 0xffffff;
        s.stripe(40, 88, 0xffffff);
        s.at(67, 55) = 0xffcc32;
        CHECK(!s.next(r) && !s.next(r));
        s.at(67, 55) = 0;
        CHECK(!s.next(r) && !s.next(r, false));
        CHECK(s.next(r) == GIS_SPACE);
        for (int i = 0; i < 84; i++)
            CHECK(!s.next(r));
        s.at(46, 79) = 0;
        s.stripe(50, 80, 0);
        CHECK(!s.next(r) && !s.next(r));
        s.at(3, 19) = 0xffffff;
        s.at(58, 50) = 0x323232;
        s.at(64, 50) = 0xacff45;
        CHECK(!s.next(r) && !s.next(r));
        s.at(58, 35) = 0x323232;
        s.at(63, 50) = 0xacff45;
        s.stripe(58, 50, 0x323232);
        s.stripe(64, 50, 0xffffff);
        CHECK(!s.next(r) && !s.next(r));
        auto icon = &s.at(62, 50);
        icon[0] = icon[s.stride] = 0xffffff;
        icon[1] = 0xfefefe;
        CHECK(!s.next(r) && !s.next(r));
        s.stripe(61, 50, 0xffffff);
        icon[0] = icon[1] = icon[s.stride] = 0;
        CHECK(!s.next(r) && s.next(r) == GIS_F);
        s.stripe(61, 50, 0);
        // Two empty samples separated by a long stall do not rearm reports.
        CHECK(!s.next(r));
        s.time += 240;
        CHECK(!s.next(r));
        s.stripe(61, 50, 0xffffff);
        CHECK(!s.next(r) && !s.next(r));
        s.stripe(61, 50, 0);
        CHECK(!s.next(r) && !s.next(r));
        s.stripe(64, 50, 0xacff45);
        s.at(2, 10) = 0x38425c;
        s.at(2, 11) = 0xffffff;
        CHECK(!s.next(r) && !s.next(r));
        s.at(2, 11) = 0;
        s.at(96, 5) = 0x3b4255;
        s.at(96, 4) = 0xece5d8;
        CHECK(!s.next(r) && !s.next(r));
        s.at(96, 4) = 0;
        auto &edge = s.pixels[h / 2 * s.stride + s.w - 1];
        edge = 0x1c1c22;
        CHECK(!s.next(r) && !s.next(r));
        edge = 0x101010;
        CHECK(!s.next(r) && s.next(r) == GIS_F);
        CHECK(r.enable(0, false) && r.enable(0, false) && !s.next(r) && !s.next(r));
        CHECK(r.enable(1, false) && !r.anyEnabled() && s.next(r) == -1);
        standard = false;
        CHECK(!r.enable(0, true));
        standard = true;
        CHECK(r.enable(0, true) && !s.next(r) && s.next(r) == GIS_F);
        const int grabs = s.grabs;
        CHECK(r.step(s.time + 119, s, [] { return true; }, [&] { return s.time + 119; }));
        CHECK(s.grabs == grabs);
        const int stride = s.stride;
        s.stride = 1;
        CHECK(s.next(r, false) == -1);
        s.stride = stride;
        CHECK(s.clears == 2);
        s.reports = s.clears = 0;
        auto step = [&](int reject, int elapsed) {
            int calls = 0;
            s.time += 120;
            s.pixels[h / 4 * s.stride + s.w / 4] ^= 1;
            return r.step(
                s.time, s, [&] { return ++calls != reject; }, [&] { return s.time + elapsed; });
        };
        CHECK(!step(1, 0) && !step(2, 0));
        s.failed = true;
        CHECK(!step(0, 0));
        s.failed = false;
        CHECK(step(0, 0) && !step(3, 0));
        CHECK(step(0, 0) && !step(0, 121));
        CHECK(!s.reports && s.clears == 5);
        CHECK(step(0, 0) && step(0, 0) && s.reports == 1);
    }
    CHECK(!GetModuleHandleW(L"pickup.dll"));
    puts("live tests passed");
    return 0;
}

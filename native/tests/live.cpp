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
    bool confirms(Runtime &r, int expected) {
        r.reset();
        return next(r) == GIS_NONE && next(r) == expected;
    }
};

static int sharedSamples(Runtime &r, int height) {
    Scene s(height);
    s.at(3, 19) = 0xffffff;
    s.stripe(58, 50, 0x323232);
    std::fill_n(&s.at(58, 50) - 2 * s.stride, 6, 0x323232);
    s.stripe(64, 50, 0xacff45);
    auto lower = &s.at(62, 50) - s.stride;
    lower[0] = lower[s.stride] = 0xffffff;
    CHECK(s.confirms(r, GIS_F));
    // The upper symbol owns the pixel to the right of the lower stroke.
    // The same RGB triplet must only veto when all three samples are available.
    auto upper = lower - s.stride + 1;
    upper[0] = upper[s.stride] = 0xffffff;
    upper[1] = 0xfefefe;
    CHECK(s.confirms(r, GIS_F));
    upper[0] = upper[1] = 0;
    CHECK(s.confirms(r, GIS_NONE));
    return 0;
}

static int promptComponents(Runtime &r, int height) {
    Scene s(height);
    s.at(3, 19) = 0xffffff;
    auto p = &s.at(58, 50);
    auto icon = &s.at(62, 50);
    auto title = &s.at(64, 50);
    // Unequal arms join below both starting points. Only cutting the bridge
    // should allow the other arm to make a separate, unblocked candidate.
    for (int depth : {6, 17}) {
        for (int y = 0; y <= depth; ++y)
            p[y * s.stride] = 0x323232;
        std::fill_n(p + depth * s.stride, 6, 0x323232);
        std::fill_n(title + (depth + 1) * s.stride, 6, 0xacff45);
        icon[0] = icon[s.stride] = 0xffffff;
        icon[1] = 0xfefefe;
        CHECK(s.confirms(r, GIS_NONE));
        for (int y = depth - 1; y >= 2; --y) {
            p[y * s.stride + 5] = 0x323232;
            CHECK(s.confirms(r, GIS_NONE));
        }
        p[depth * s.stride + 3] = 0;
        CHECK(s.confirms(r, GIS_F));
        p[(depth - 1) * s.stride + 3] = 0x323232;
        CHECK(s.confirms(r, GIS_NONE));
        icon[0] = icon[1] = icon[s.stride] = 0;
        CHECK(s.confirms(r, GIS_F));
        std::fill(s.pixels.begin(), s.pixels.end(), 0xff101010);
        s.at(3, 19) = 0xffffff;
    }
    return 0;
}

static int rowOwnership(Runtime &r, int height) {
    Scene s(height);
    s.at(3, 19) = 0xffffff;
    s.stripe(58, 50, 0x323232);
    const int depth = (height + 50) / 100;
    auto prompt = &s.at(58, 50);
    auto icon = &s.at(62, 50);
    auto magnifier = [&](uint32_t *p, bool visible) {
        p[0] = p[s.stride] = visible ? 0xffffff : 0;
        p[1] = visible ? 0xfefefe : 0;
    };
    for (int gap = 2; gap <= depth + 5; ++gap) {
        auto upper = icon - gap * s.stride;
        std::fill_n(prompt - gap * s.stride, 6, 0x323232);
        // The upper prompt has no title. Its icon can neither supply the
        // missing white evidence below nor veto a valid coloured title.
        s.stripe(64, 50, 0xffffff);
        CHECK(s.confirms(r, GIS_NONE));
        std::fill_n(upper, 6, 0xffffff);
        CHECK(s.confirms(r, GIS_NONE));
        std::fill_n(upper, 6, 0);
        s.stripe(62, 50, 0xffffff);
        CHECK(s.confirms(r, GIS_F));
        s.stripe(62, 50, 0);
        s.stripe(64, 50, 0xacff45);
        CHECK(s.confirms(r, GIS_F));
        magnifier(upper, true);
        CHECK(s.confirms(r, GIS_F));
        // Even when only one scanline separates the prompts, the lower
        // stroke of the first symbol cannot hide the second symbol.
        magnifier(icon, true);
        CHECK(s.confirms(r, GIS_NONE));
        magnifier(upper, false);
        CHECK(s.confirms(r, GIS_NONE));
        magnifier(icon, false);
        std::fill_n(prompt - gap * s.stride, 6, 0);
    }
    // Only the middle row has a title. Test both adjacent boundaries.
    for (int direction : {-1, 1}) {
        const int offset = direction * 2 * s.stride;
        std::fill_n(prompt + offset, 6, 0x323232);
        std::fill_n(icon + offset, 6, 0xffffff);
    }
    s.stripe(64, 50, 0xffffff);
    CHECK(s.confirms(r, GIS_NONE));
    s.stripe(62, 50, 0xffffff);
    CHECK(s.confirms(r, GIS_F));
    // The interior of the upper stripe is not a shape origin. Its pixels
    // cannot claim a separate five-pixel stroke immediately underneath it.
    s.stripe(62, 50, 0);
    std::fill_n(icon - 2 * s.stride, 6, 0);
    std::fill_n(icon - 2 * s.stride - 1, 6, 0xffffff);
    std::fill_n(icon - s.stride, 5, 0xffffff);
    CHECK(s.confirms(r, GIS_F));
    // A real magnifier consumes its lower pixel, leaving just four.
    std::fill_n(icon - 2 * s.stride - 1, 6, 0);
    magnifier(icon - 2 * s.stride, true);
    CHECK(s.confirms(r, GIS_NONE));
    r.reset();
    return 0;
}

static int pickupCandidates(Runtime &r, int height) {
    Scene s(height);
    auto reports = [&](int expected) { return s.confirms(r, expected); };
    s.at(3, 19) = 0xffffff;
    s.stripe(58, 50, 0x323232);
    s.stripe(61, 50, 0xffffff);
    for (auto color : {0xffffff, 0xacff45}) {
        s.stripe(64, 50, color);
        CHECK(reports(GIS_F));
        // Move the entire magnifier signature, not just its white anchor.
        auto boundary = &s.at(63, 50) - 2 * s.stride;
        for (int offset : {-2, -1, 0}) {
            auto anchor = boundary + offset;
            anchor[0] = anchor[s.stride] = 0xffffff;
            anchor[1] = 0xfefefe;
            CHECK(reports(offset < 0 ? GIS_NONE : GIS_F));
            anchor[0] = anchor[s.stride] = anchor[1] = 0;
        }
    }
    // Neither an incomplete earlier row nor isolated yellow noise masks a match.
    s.stripe(58, 35, 0x323232);
    CHECK(reports(GIS_F));
    s.stripe(64, 35, 0xffffff);
    CHECK(reports(GIS_F));
    // Swapping the order of a complete and an incomplete row also works.
    s.stripe(64, 35, 0xacff45);
    s.stripe(64, 50, 0);
    CHECK(reports(GIS_F));
    s.stripe(64, 35, 0xffffff);
    CHECK(reports(GIS_NONE));
    s.stripe(64, 50, 0xacff45);
    s.at(50, 80) = 0xffc300;
    CHECK(reports(GIS_F));
    s.stripe(50, 80, 0xffc300);
    CHECK(reports(GIS_NONE));
    s.stripe(50, 80, 0);
    // A nearby earlier prompt must not borrow the later row's title to evade a veto.
    auto prompt = &s.at(58, 50);
    std::fill_n(prompt - 4 * s.stride, 6, 0x323232);
    auto icon = &s.at(62, 50);
    icon[0] = icon[s.stride] = 0xffffff;
    icon[1] = 0xfefefe;
    CHECK(reports(GIS_NONE));
    icon[0] = icon[s.stride] = icon[1] = 0;
    CHECK(reports(GIS_F));

    // The earlier prompt owns this symbol until that prompt disappears.
    s.stripe(64, 50, 0);
    std::fill_n(&s.at(64, 50) + 5 * s.stride, 6, 0xacff45);
    auto top = icon - ((height + 50) / 100) * s.stride;
    top[0] = top[s.stride] = 0xffffff;
    top[1] = 0xfefefe;
    CHECK(reports(GIS_F));
    std::fill_n(prompt - 4 * s.stride, 6, 0);
    CHECK(reports(GIS_NONE));
    // The lower end of a slanted stroke cannot start a second candidate.
    for (int i = 1; i <= 4; ++i)
        prompt[i * (s.stride - 1)] = 0x323232;
    CHECK(reports(GIS_NONE));
    std::fill_n(prompt - 4 * s.stride, 6, 0x323232);
    CHECK(reports(GIS_F));
    std::fill_n(prompt - 4 * s.stride, 6, 0);
    CHECK(reports(GIS_NONE));
    top[0] = top[s.stride] = top[1] = 0;
    CHECK(reports(GIS_F));
    r.reset();
    return 0;
}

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
        CHECK(sharedSamples(r, h) == 0);
        CHECK(promptComponents(r, h) == 0);
        CHECK(rowOwnership(r, h) == 0);
        CHECK(pickupCandidates(r, h) == 0);
        Scene s(h);
        s.at(50, 80) = 0xffc300;
        CHECK(!s.next(r) && !s.next(r));
        s.stripe(50, 80, 0xffc300);
        CHECK(!s.next(r) && !s.next(r));
        auto subtitle = &s.at(40, 88);
        for (int i = -4; i <= 4; i += 2)
            subtitle[i] = 0xffffff;
        CHECK(!s.next(r) && !s.next(r));
        std::fill_n(subtitle - 4, 9, 0);
        // Isolated hits before the valid clusters must not mask them.
        s.at(46, 79) = 0xffc300;
        s.at(24, 83) = 0xffffff;
        // A five-pixel diagonal is a single connected subtitle stroke.
        for (int i = 0; i < 5; ++i)
            subtitle[i * (s.stride + 1)] = 0xffffff;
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
        // The first column of the title cannot double as an icon.
        s.stripe(63, 50, 0xffffff);
        CHECK(!s.next(r) && !s.next(r));
        // An extra coloured hit cannot bypass a white title's icon check.
        s.stripe(63, 50, 0xacff45);
        CHECK(!s.next(r) && !s.next(r));
        s.stripe(63, 50, 0);
        s.at(61, 50) = 0xffffff;
        CHECK(!s.next(r) && !s.next(r));
        auto icon = &s.at(62, 50);
        for (int i = -4; i <= 4; i += 2)
            icon[i] = 0xffffff;
        CHECK(!s.next(r) && !s.next(r));
        std::fill_n(icon - 4, 9, 0);
        icon[0] = icon[s.stride] = 0xffffff;
        icon[1] = 0xfefefe;
        CHECK(!s.next(r) && !s.next(r));
        // A separate white cluster must neither hide a forbidden icon nor
        // prevent a valid observation after the forbidden icon disappears.
        s.stripe(61, 50, 0xffffff);
        CHECK(!s.next(r) && !s.next(r));
        s.stripe(64, 50, 0xacff45);
        CHECK(!s.next(r) && !s.next(r));
        s.stripe(64, 50, 0xffffff);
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
        // A white stroke can widen below its tip. Interior pixels are not
        // independent shape anchors.
        icon[-2 * s.stride] = 0xffffff;
        std::fill_n(icon - s.stride, 3, 0xffffff);
        std::fill_n(icon, 3, 0xffffff);
        CHECK(!s.next(r) && s.next(r) == GIS_F);
        icon[-2 * s.stride] = 0;
        std::fill_n(icon - s.stride, 3, 0);
        std::fill_n(icon, 3, 0);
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

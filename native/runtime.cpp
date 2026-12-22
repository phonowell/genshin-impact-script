#include "runtime.h"
#include "dll.h"
#include <algorithm>

Runtime::Module::~Module() {
    if (running)
        call(GIS_STOP, nullptr);
    if (handle)
        FreeLibrary(handle);
}

bool Runtime::load(Plugin plugin) {
    if (count == modules.size() || (plugin != Plugin::Pickup && plugin != Plugin::Dialogue))
        return false;
    int permitted = plugin == Plugin::Pickup ? GIS_F : GIS_SPACE;
    for (auto &m : modules)
        if (m.permitted == permitted)
            return false;
    auto handle = loadApproved(plugin);
    if (!handle)
        return false;
    auto &slot = modules[count];
    slot.permitted = permitted;
    auto call = reinterpret_cast<GisLive>(GetProcAddress(handle, "gis_live_v1"));
    if (!call || call(GIS_START, nullptr) != 1) {
        slot.permitted = GIS_NONE;
        FreeLibrary(handle);
        return false;
    }
    slot.handle = handle;
    slot.call = call;
    slot.running = true;
    ++count;
    return true;
}

bool Runtime::enabled(size_t i) const { return i < count && modules[i].running; }

bool Runtime::enable(size_t i, bool value) {
    if (i >= count)
        return false;
    auto &m = modules[i];
    if (m.running == value)
        return true;
    reset();
    if (value) {
        if (!ordinaryUser() || m.call(GIS_START, nullptr) != 1)
            return false;
    } else
        m.call(GIS_STOP, nullptr);
    m.running = value;
    return true;
}

bool Runtime::ready(uint64_t now) const { return now >= due && anyEnabled(); }

bool Runtime::anyEnabled() const {
    return std::any_of(modules.begin(), modules.end(), [](auto &m) { return m.running; });
}

void Runtime::reset() {
    if (active)
        for (auto &m : modules)
            if (m.running)
                m.call(GIS_RESET, nullptr);
    active = false;
    due = stamp = 0;
    previous = reported = GIS_NONE;
    absent = 0;
}

int Runtime::combine(int current, int candidate, int permitted) {
    if (!candidate)
        return current;
    if (candidate != permitted || (current && current != candidate))
        return -1;
    return candidate;
}

int Runtime::classify(const GisFrame &frame) {
    int result = GIS_NONE;
    for (auto &m : modules)
        if (m.running)
            result = combine(result, m.call(GIS_FRAME, &frame), m.permitted);
    return result;
}

// Evidence aggregation is for diagnostics only. A hint never authorizes input.
int Runtime::observe(const GisFrame &frame) {
    if (!frame.pixels || frame.width < 320 || frame.height < 180 || frame.width > 16384 ||
        frame.height > 16384 || frame.stride < frame.width || frame.stride > 32768) {
        reset();
        return GIS_NONE;
    }
    if (!ready(frame.time_ms))
        return GIS_NONE;
    if (active && (width != frame.width || height != frame.height || frame.time_ms > due + 120))
        previous = GIS_NONE;
    width = frame.width;
    height = frame.height;
    active = true;
    due = frame.time_ms + 120;
    int candidate = classify(frame);
    if (candidate <= 0) {
        previous = GIS_NONE;
        if (candidate == GIS_NONE && ++absent >= 2)
            reported = GIS_NONE;
        return GIS_NONE;
    }
    absent = 0;
    // Ignore identical frames. Sample the central region, never retain an image.
    uint64_t sample = 0;
    for (int y = height / 4; y < height * 3 / 4; y += 17)
        for (int x = width / 4; x < width * 3 / 4; x += 17)
            sample = sample * 131 + (frame.pixels[size_t(y) * frame.stride + x] & 0xffffff);
    bool confirmed = candidate == previous && sample != stamp && !reported;
    previous = candidate;
    stamp = sample;
    if (!confirmed)
        return GIS_NONE;
    reported = candidate;
    return candidate;
}

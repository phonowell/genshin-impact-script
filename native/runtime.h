#pragma once
#include "dll.h"
#include "live.h"
#include <array>

class Runtime {
    struct Module {
        HMODULE handle{};
        GisLive call{};
        int permitted{};
        bool running{};
        ~Module();
    };
    std::array<Module, 2> modules{};
    size_t count{};
    bool active{};
    uint64_t due{};
    int previous{}, reported{};
    bool absent{};
    int width{}, height{};
    uint64_t stamp{};
    int classify(const GisFrame &frame);
    int observe(const GisFrame &frame);

  public:
    static constexpr unsigned intervalMs = 120;
    Runtime() = default;
    Runtime(const Runtime &) = delete;
    Runtime &operator=(const Runtime &) = delete;
    bool load(Plugin plugin);
    bool enable(size_t index, bool value);
    bool enabled(size_t index) const;
    bool anyEnabled() const;
    void reset();
    static int combine(int current, int candidate, int permitted);

    template <class Source, class Allowed, class Clock>
    bool step(uint64_t now, Source &source, Allowed allowed, Clock clock) {
        auto discard = [&] {
            reset();
            source.clear();
            return false;
        };
        if (!anyEnabled() || !allowed())
            return discard();
        if (now < due)
            return true;
        auto frame = source.grab(now);
        if (!frame.pixels || frame.time_ms != now || frame.width < 320 || frame.height < 180 ||
            frame.width > 16384 || frame.height > 16384 || frame.stride < frame.width ||
            frame.stride > 32768 || !allowed())
            return discard();
        int hint = observe(frame);
        if (!allowed() || clock() - now > intervalMs)
            return discard();
        if (hint)
            source.report(hint);
        return true;
    }
};

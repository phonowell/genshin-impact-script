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
    unsigned absent{};
    int width{}, height{};
    uint64_t stamp{};
    int classify(const GisFrame &frame);

  public:
    Runtime() = default;
    Runtime(const Runtime &) = delete;
    Runtime &operator=(const Runtime &) = delete;
    bool load(Plugin plugin);
    bool enable(size_t index, bool value);
    bool enabled(size_t index) const;
    bool anyEnabled() const;
    bool ready(uint64_t now) const;
    void reset();
    int observe(const GisFrame &frame);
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
        if (!ready(now))
            return true;
        auto frame = source.grab(now);
        if (!frame.pixels || frame.time_ms != now || !allowed())
            return discard();
        int hint = observe(frame);
        if (!allowed() || clock() - now > 120)
            return discard();
        if (hint)
            source.report(hint);
        return true;
    }
};

#define GIS_LIVE_PLUGIN
#include "vision.h"
#include <array>
#include <cstdlib>
#include <memory>

static bool forbidden(uint32_t below, uint32_t right) {
    static constexpr uint32_t shapes[][2] = {
#include "shapes.inc"
    };
    for (const auto &shape : shapes)
        if (below == shape[0] && right == shape[1])
            return true;
    return false;
}

// The icon strip spans 2% of the host's maximum 16384-pixel frame width.
// Only the pixel below a matched signature can extend into the next row.
using IconMask = std::array<bool, (16384 * 2 + 99) / 100>;

static bool validIcon(View v, Region icon, int previous, bool requireWhite,
                      const IconMask &claimed, IconMask &outgoing) {
    auto sample = [&](int x, int y) -> uint32_t {
        if (y == previous + 1 && x >= icon.left && x < icon.right && claimed[x - icon.left])
            return UINT32_MAX;
        return v.pixel(x, y);
    };
    auto white = [&](int x, int y) { return sample(x, y) == 0xffffff; };
    bool found = false, blocked = false;
    for (int j = icon.top; j < icon.bottom; ++j)
        for (int i = icon.left; i < icon.right; ++i) {
            if (!white(i, j))
                continue;
            // Only stroke origins can anchor a signature. Its two neighbours
            // may lie outside the icon, but cannot contribute to its cluster.
            if ((i > icon.left && white(i - 1, j)) || (j > icon.top && white(i, j - 1)))
                continue;
            if (forbidden(sample(i, j + 1), sample(i + 1, j))) {
                blocked = true;
                if (j + 1 == icon.bottom)
                    outgoing[i - icon.left] = true;
            }
            if (requireWhite && !found)
                found = View::connected(icon, i, j, white);
        }
    return !blocked && (!requireWhite || found);
}

// Consume the entire component even after reaching the size threshold.
// A one-pixel empty border keeps every neighbour inside the scratch mask.
static int consumeComponent(uint8_t *mask, int pitch, int seed, int *queue) {
    mask[seed] = 0;
    queue[0] = seed;
    int count = 1;
    for (int k = 0; k < count; ++k)
        for (int dy : {-pitch, 0, pitch})
            for (int dx = -1; dx <= 1; ++dx) {
                const int n = queue[k] + dy + dx;
                if (mask[n]) {
                    mask[n] = 0;
                    queue[count++] = n;
                }
            }
    return count;
}

struct PickupRow {
    int previous, y, next;

    bool matches(View v, IconMask &claimed) const {
        // Icons point down to their prompt, titles up. Neither search may
        // include the neighbouring prompt, even when that row is incomplete.
        const int split = v.x(63);
        const Region icon{v.x(61), std::max(previous + 1, y - v.y(1)), split, y + 1};
        const Region title{split, y, v.x(65) + 1, std::min(next, y + 21)};
        const bool white = v.contains(title, {0xffffff}, true);
        // Incomplete rows still own their icon samples.
        IconMask outgoing{};
        const bool valid = validIcon(v, icon, previous, white, claimed, outgoing);
        claimed = outgoing;
        return valid && (white || v.contains(title, {0xcccccc, 0xacff45, 0x4ff4ff, 0xf998ff}, true));
    }
};

static bool pickup(View v) {
    const auto prompts = v.area(57, 30, 59, 70);
    const int pitch = prompts.right - prompts.left + 2;
    const size_t cells = size_t(prompts.bottom - prompts.top + 2) * pitch;
    std::unique_ptr<uint8_t[], decltype(&std::free)> mask(
        static_cast<uint8_t *>(std::calloc(cells, 1)), std::free);
    std::unique_ptr<int[], decltype(&std::free)> queue(
        static_cast<int *>(std::malloc(cells * sizeof(int))), std::free);
    if (!mask || !queue)
        return false;
    auto offset = [&](int y) { return (y - prompts.top + 1) * pitch; };
    for (int y = prompts.top; y < prompts.bottom; ++y)
        for (int x = prompts.left; x < prompts.right; ++x)
            mask[offset(y) + x - prompts.left + 1] = v.pixel(x, y) == 0x323232;

    // Row-major traversal visits each component at its topmost row. Consume
    // every seed on that row before returning a single shared boundary.
    auto nextPrompt = [&](int from) {
        for (int y = from; y < prompts.bottom; ++y) {
            bool found = false;
            const int row = offset(y);
            for (int i = row + 1; i < row + pitch - 1; ++i)
                if (mask[i] && consumeComponent(mask.get(), pitch, i, queue.get()) >= View::required)
                    found = true;
            if (found)
                return y;
        }
        return v.f.height;
    };
    // Look ahead one prompt so both borders are known before matching.
    IconMask claimed{};
    if (v.x(63) - v.x(61) > static_cast<int>(claimed.size()))
        return false;
    int previous = -1;
    int y = nextPrompt(prompts.top);
    while (y < v.f.height) {
        const int next = nextPrompt(y + 1);
        if (PickupRow{previous, y, next}.matches(v, claimed))
            return true;
        previous = y;
        y = next;
    }
    return false;
}

int gis_live_v1(int event, const GisFrame *frame) {
    if (event != GIS_FRAME)
        return event == GIS_START;
    View v{*frame};
    if (v.blocked() || !v.normal() || v.dialogueMarker())
        return GIS_NONE;
    if (v.has(1, 9, 3, 13, 0x38425c) && v.has(1, 9, 3, 13, 0xffffff))
        return GIS_NONE;
    return pickup(v) ? GIS_F : GIS_NONE;
}

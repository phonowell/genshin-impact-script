#include "runtime.h"
#include "target.h"
#include <cstdio>

namespace {
struct Capture {
    HDC dc{};
    HBITMAP bitmap{};
    void *bits{};
    int w{}, h{};
    ~Capture() { clear(); }
    void clear() {
        if (bits)
            SecureZeroMemory(bits, size_t(w) * h * 4);
        if (dc)
            DeleteDC(dc);
        if (bitmap)
            DeleteObject(bitmap);
        dc = nullptr;
        bitmap = nullptr;
        bits = nullptr;
    }
    HWND target{};
    GisFrame grab(uint64_t now) {
        if (!capture(target))
            return {};
        return {static_cast<const uint32_t *>(bits), w, h, w, now};
    }
    void report(int action) { puts(action == GIS_F ? "Possible pickup" : "Possible dialogue"); }
    bool capture(HWND window) {
        RECT r{};
        if (!GetClientRect(window, &r) || r.right < 320 || r.bottom < 180 || r.right > 16384 ||
            r.bottom > 16384 || int64_t(r.right) * r.bottom > 16777216)
            return false;
        HDC source = GetDC(window);
        if (!source)
            return false;
        if (!bits || w != r.right || h != r.bottom) {
            clear();
            w = r.right;
            h = r.bottom;
            BITMAPINFO info{};
            info.bmiHeader = {sizeof(BITMAPINFOHEADER), w, -h, 1, 32, BI_RGB};
            dc = CreateCompatibleDC(source);
            bitmap = CreateDIBSection(source, &info, DIB_RGB_COLORS, &bits, nullptr, 0);
            if (!dc || !bitmap || !bits || !SelectObject(dc, bitmap))
                clear();
        }
        bool ok = bits && BitBlt(dc, 0, 0, w, h, source, 0, 0, SRCCOPY) && GdiFlush();
        ReleaseDC(window, source);
        return ok;
    }
};

struct Session {
    HANDLE instance = CreateMutexW(nullptr, FALSE, L"Local\\GIS.Native.Live.v1");
    bool unique = instance && GetLastError() != ERROR_ALREADY_EXISTS;
    UINT_PTR timer{};
    int count{};
    bool bind(UINT key) {
        if (!RegisterHotKey(nullptr, count + 1, MOD_CONTROL | MOD_ALT | MOD_NOREPEAT, key)) {
            fprintf(stderr, "Hotkey unavailable: Ctrl+Alt+%c\n", int(key));
            return false;
        }
        ++count;
        return true;
    }
    bool schedule(bool enabled) {
        if (!enabled && timer) {
            KillTimer(nullptr, timer);
            timer = 0;
        }
        if (enabled && !timer)
            timer = SetTimer(nullptr, 0, Runtime::intervalMs, nullptr);
        return !enabled || timer;
    }
    ~Session() {
        if (timer)
            KillTimer(nullptr, timer);
        while (count)
            UnregisterHotKey(nullptr, count--);
        if (instance)
            CloseHandle(instance);
    }
};
} // namespace

int runObserver(const wchar_t *image) {
    setvbuf(stdout, nullptr, _IONBF, 0);
    Session session;
    if (!session.unique)
        return 1;
    SetProcessDPIAware();
    Runtime runtime;
    if (!runtime.load(Plugin::Dialogue) || !runtime.load(Plugin::Pickup)) {
        fputs("Plugin trust check failed.\n", stderr);
        return 1;
    }
    if (!session.bind('Q') || !session.bind('P') || !session.bind('1') || !session.bind('2'))
        return 2;
    puts("Observation only. Focus the selected game, then Ctrl+Alt+P to start/pause, Q to quit, 1 "
         "dialogue, 2 pickup.");
    Capture capture;
    Target target{};
    bool paused = true;
    auto pause = [&] {
        session.schedule(false);
        runtime.reset();
        capture.clear();
        paused = true;
        puts("Paused. Ctrl+Alt+P to bind again.");
    };
    MSG msg{};
    for (;;) {
        int status = GetMessageW(&msg, nullptr, 0, 0);
        if (status <= 0)
            return status < 0;
        if (msg.message == WM_HOTKEY) {
            if (msg.wParam == 1)
                return 0;
            if (msg.wParam == 2) {
                if (!paused || !runtime.anyEnabled() || !target.bind(image)) {
                    pause();
                    continue;
                }
                capture.target = target.window;
                if (!session.schedule(true))
                    return 3;
                paused = false;
                puts("Observing");
            } else if (msg.wParam == 3 || msg.wParam == 4) {
                size_t i = msg.wParam - 3;
                pause();
                if (!runtime.enable(i, !runtime.enabled(i)))
                    return 4;
                printf("%u %s\n", unsigned(i + 1), runtime.enabled(i) ? "on" : "off");
            }
            continue;
        }
        if (paused || msg.message != WM_TIMER || msg.wParam != session.timer)
            continue;
        auto allowed = [&] {
            MSG pending{};
            return !PeekMessageW(&pending, nullptr, WM_HOTKEY, WM_HOTKEY, PM_NOREMOVE) &&
                   target.current();
        };
        if (!runtime.step(GetTickCount64(), capture, allowed, [] { return GetTickCount64(); }))
            pause();
    }
}

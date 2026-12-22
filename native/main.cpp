#include "dll.h"
#include "plugin.h"
#include "target.h"
#include <cstdio>
#include <string_view>

int runObserver(const wchar_t *image);

int wmain(int argc, wchar_t **argv) {
    if (argc == 1) {
        puts("gis center|left --preview\ngis center|left --apply <absolute-game-exe>\ngis "
             "--observe <absolute-game-exe>");
        return 0;
    }
    const std::wstring_view command(argv[1]);
    if (command == L"--run") {
        fputs("Automatic input unavailable: scene and action semantics are not verified.\n",
              stderr);
        return 6;
    }
    if (argc == 2 && command == L"--bench-idle") {
        puts("ready");
        fflush(stdout);
        Sleep(5000);
        return 0;
    }
    if (!ordinaryUser() || !SetDefaultDllDirectories(LOAD_LIBRARY_SEARCH_SYSTEM32)) {
        fputs("Use a standard user session. Unable to establish safe process permissions.\n",
              stderr);
        return 7;
    }
    if (argc == 3 && command == L"--observe")
        return runObserver(argv[2]);
    if (argc < 3)
        return 2;
    const std::wstring_view mode(argv[2]);
    bool apply = mode == L"--apply";
    if (!(apply ? argc == 4 : argc == 3 && mode == L"--preview"))
        return 2;
    Plugin plugin;
    if (command == L"center" || command == L"plugins/center.dll" ||
        command == L"plugins\\center.dll")
        plugin = Plugin::Center;
    else if (command == L"left" || command == L"plugins/left.dll" ||
             command == L"plugins\\left.dll")
        plugin = Plugin::Left;
    else
        return 2;

    Area a{-1600, 30, 1600, 900, 320, 480};
    Target target{};
    if (apply) {
        SetProcessDPIAware();
        Sleep(3000);
        if (!target.bind(argv[3]) || IsZoomed(target.window))
            return 3;
        auto w = target.work, r = target.bounds;
        a = {int32_t(w.left),           int32_t(w.top),
             int32_t(w.right - w.left), int32_t(w.bottom - w.top),
             int32_t(r.right - r.left), int32_t(r.bottom - r.top)};
    }
    if (a.windowWidth <= 0 || a.windowHeight <= 0 || a.windowWidth > a.width ||
        a.windowHeight > a.height)
        return 3;
    auto module = loadApproved(plugin);
    if (!module) {
        fputs("Plugin trust check failed.\n", stderr);
        return 1;
    }
    auto place = reinterpret_cast<Place>(GetProcAddress(module, "gis_place_v1"));
    Point p{};
    bool ok = place && place(&a, &p) == 1;
    FreeLibrary(module);
    if (!ok || p.x < a.left || p.y < a.top ||
        int64_t(p.x) + a.windowWidth > int64_t(a.left) + a.width ||
        int64_t(p.y) + a.windowHeight > int64_t(a.top) + a.height)
        return 1;
    if (apply && (IsZoomed(target.window) || !target.current() ||
                  !SetWindowPos(target.window, nullptr, p.x, p.y, 0, 0,
                                SWP_NOSIZE | SWP_NOACTIVATE | SWP_NOZORDER)))
        return 4;
    printf("%d %d\n", p.x, p.y);
}

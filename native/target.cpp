#include "target.h"

namespace {
bool inspect(Target &t) {
    HDESK input = OpenInputDesktop(0, FALSE, DESKTOP_READOBJECTS);
    if (!input)
        return false;
    wchar_t name[256]{};
    DWORD length{};
    bool desktop = GetUserObjectInformationW(input, UOI_NAME, name, sizeof(name), &length) &&
                   !_wcsicmp(name, L"Default");
    CloseDesktop(input);
    if (!desktop || !t.window || t.window != GetForegroundWindow() ||
        GetAncestor(t.window, GA_ROOT) != t.window || !IsWindowVisible(t.window) ||
        IsIconic(t.window) || !GetWindowThreadProcessId(t.window, &t.pid))
        return false;
    HANDLE process = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, t.pid);
    if (!process)
        return false;
    wchar_t path[32768];
    DWORD size = 32768;
    FILETIME exit{}, kernel{}, user{};
    bool ok = QueryFullProcessImageNameW(process, 0, path, &size) &&
              CompareStringOrdinal(path, -1, t.image, -1, TRUE) == CSTR_EQUAL &&
              GetProcessTimes(process, &t.created, &exit, &kernel, &user);
    CloseHandle(process);
    MONITORINFO monitor{sizeof(MONITORINFO)};
    if (!ok || !GetWindowRect(t.window, &t.bounds) || !GetClientRect(t.window, &t.client) ||
        !GetMonitorInfoW(MonitorFromWindow(t.window, MONITOR_DEFAULTTONULL), &monitor))
        return false;
    t.work = monitor.rcWork;
    // Refuse partially covered windows, including overlays, rather than sampling their pixels.
    RECT client = t.client;
    POINT origin{};
    if (!ClientToScreen(t.window, &origin))
        return false;
    OffsetRect(&client, origin.x, origin.y);
    if (!IntersectRect(&client, &client, &monitor.rcMonitor) ||
        client.right - client.left != t.client.right ||
        client.bottom - client.top != t.client.bottom)
        return false;
    int budget = 1024;
    for (HWND w = GetWindow(t.window, GW_HWNDPREV); w; w = GetWindow(w, GW_HWNDPREV)) {
        if (!--budget)
            return false;
        if (!IsWindowVisible(w) || IsIconic(w))
            continue;
        RECT r{}, overlap{};
        if (!GetWindowRect(w, &r) || IntersectRect(&overlap, &r, &client))
            return false;
    }
    return t.window == GetForegroundWindow();
}
} // namespace

bool Target::bind(const wchar_t *expected) {
    if (!expected || wcslen(expected) < 4 || expected[1] != L':' || expected[2] != L'\\')
        return false;
    auto name = wcsrchr(expected, L'\\') + 1;
    if (_wcsicmp(name, L"YuanShen.exe") && _wcsicmp(name, L"GenshinImpact.exe"))
        return false;
    wchar_t root[] = {expected[0], L':', L'\\', 0};
    if (GetDriveTypeW(root) != DRIVE_FIXED)
        return false;
    image = expected;
    window = GetForegroundWindow();
    return inspect(*this);
}

bool Target::current() const {
    Target now{};
    now.window = window;
    now.image = image;
    return window && image && inspect(now) && sameInstance(now);
}

#include <windows.h>
#define GIS_PLUGIN
#include "plugin.h"

// This test DLL must never initialize, even when renamed to a first-party DLL.
BOOL WINAPI DllMain(HINSTANCE module, DWORD reason, LPVOID reserved) {
    (void)module;
    (void)reserved;
    if (reason == DLL_PROCESS_ATTACH) {
        HANDLE marker = CreateFileW(L"untrusted-initialized", GENERIC_WRITE, 0, NULL,
                                    CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, NULL);
        if (marker != INVALID_HANDLE_VALUE) CloseHandle(marker);
    }
    return TRUE;
}
int gis_place_v1(const Area *area, Point *point) {
    point->x = area->left;
    point->y = area->top;
    return 1;
}

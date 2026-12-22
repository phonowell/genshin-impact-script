#pragma once
#include <cwchar>
#include <windows.h>

struct Target {
    HWND window{};
    DWORD pid{};
    FILETIME created{};
    RECT client{}, bounds{}, work{};
    const wchar_t *image{};

    bool bind(const wchar_t *expected);
    bool sameInstance(const Target &other) const {
        return window && window == other.window && pid == other.pid &&
               !CompareFileTime(&created, &other.created) && EqualRect(&client, &other.client) &&
               EqualRect(&bounds, &other.bounds) && EqualRect(&work, &other.work);
    }
    bool current() const;
};

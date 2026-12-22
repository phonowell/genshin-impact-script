#include "dll.h"
bool ordinaryUser() {
    HANDLE token{};
    if (!OpenProcessToken(GetCurrentProcess(), TOKEN_QUERY, &token))
        return false;
    DWORD size{};
    TOKEN_ELEVATION elevation{};
    bool ok = GetTokenInformation(token, TokenElevation, &elevation, sizeof(elevation), &size) &&
              !elevation.TokenIsElevated;
    CloseHandle(token);
    return ok;
}

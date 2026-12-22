#include "dll.h"
#include "pins.h"
#include <array>
#include <bcrypt.h>

namespace {
struct Lock {
    HANDLE file = INVALID_HANDLE_VALUE;
    ~Lock() {
        if (file != INVALID_HANDLE_VALUE)
            CloseHandle(file);
    }
    bool open(const wchar_t *path, bool directory) {
        file = CreateFileW(path, directory ? FILE_READ_ATTRIBUTES : GENERIC_READ, FILE_SHARE_READ,
                           nullptr, OPEN_EXISTING,
                           FILE_FLAG_OPEN_REPARSE_POINT | FILE_FLAG_BACKUP_SEMANTICS, nullptr);
        BY_HANDLE_FILE_INFORMATION info{};
        return file != INVALID_HANDLE_VALUE && GetFileInformationByHandle(file, &info) &&
               !(info.dwFileAttributes & FILE_ATTRIBUTE_REPARSE_POINT) &&
               bool(info.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY) == directory &&
               (directory || (info.nNumberOfLinks == 1 && !info.nFileSizeHigh &&
                              info.nFileSizeLow > 0 && info.nFileSizeLow <= 16 * 1024 * 1024));
    }
};

bool matches(HANDLE file, const char *expected) {
    BCRYPT_ALG_HANDLE alg{};
    if (BCryptOpenAlgorithmProvider(&alg, BCRYPT_SHA256_ALGORITHM, nullptr, 0) < 0)
        return false;
    BCRYPT_HASH_HANDLE hash{};
    bool ok = BCryptCreateHash(alg, &hash, nullptr, 0, nullptr, 0, 0) >= 0;
    BYTE buffer[16384], digest[32];
    while (ok) {
        DWORD n{};
        if (!ReadFile(file, buffer, sizeof(buffer), &n, nullptr)) {
            ok = false;
            break;
        }
        if (!n)
            break;
        ok = BCryptHashData(hash, buffer, n, 0) >= 0;
    }
    ok = ok && BCryptFinishHash(hash, digest, sizeof(digest), 0) >= 0;
    if (hash)
        BCryptDestroyHash(hash);
    BCryptCloseAlgorithmProvider(alg, 0);
    if (!ok)
        return false;
    constexpr char hex[] = "0123456789abcdef";
    for (auto byte : digest)
        if (*expected++ != hex[byte >> 4] || *expected++ != hex[byte & 15])
            return false;
    return true;
}
} // namespace

HMODULE loadApproved(Plugin plugin) {
    struct Entry {
        const wchar_t *relative;
        const char *digest;
    };
    static constexpr Entry entries[] = {{L"plugins\\center.dll", center_digest},
                                        {L"plugins\\left.dll", left_digest},
                                        {L"plugins\\live\\dialogue.dll", dialogue_digest},
                                        {L"plugins\\live\\pickup.dll", pickup_digest}};
    auto index = static_cast<unsigned>(plugin);
    if (index >= 4 || !ordinaryUser())
        return nullptr;
    const auto &entry = entries[index];
    wchar_t path[32768];
    auto length = GetModuleFileNameW(nullptr, path, 32768);
    if (!length || length >= 32768 || path[1] != L':' || path[2] != L'\\')
        return nullptr;
    wchar_t root[] = {path[0], L':', L'\\', 0};
    if (GetDriveTypeW(root) != DRIVE_FIXED)
        return nullptr;
    auto name = wcsrchr(path, L'\\') + 1;
    if (wcslen(entry.relative) >= 32768 - size_t(name - path))
        return nullptr;
    wcscpy_s(name, 32768 - (name - path), entry.relative);

    // Keep all components open without delete sharing until the loader has mapped the image.
    std::array<Lock, 64> locks;
    size_t count = 0;
    for (auto p = path + 3; *p; ++p) {
        if (*p != L'\\')
            continue;
        *p = 0;
        if (count >= locks.size() || !locks[count++].open(path, true))
            return nullptr;
        *p = L'\\';
    }
    Lock dll;
    if (!dll.open(path, false) || !matches(dll.file, entry.digest))
        return nullptr;
    return LoadLibraryExW(path, nullptr, LOAD_LIBRARY_SEARCH_SYSTEM32);
}

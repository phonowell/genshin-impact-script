#pragma once
#include <cwchar>
#include <windows.h>

enum class Plugin { Center, Left, Dialogue, Pickup };
bool ordinaryUser();
HMODULE loadApproved(Plugin plugin);

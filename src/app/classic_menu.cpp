#include "classic_menu.h"

#include <windows.h>
#include <shlobj.h>

#include <string>

namespace unlocker::ui::classic_menu {
namespace {

// "*" ist hier ein Schlüsselname (alle Dateien), kein Platzhalter
constexpr const wchar_t* kKeys[] = {L"Software\\Classes\\*\\shell\\Unlocker",
                                    L"Software\\Classes\\Directory\\shell\\Unlocker"};

std::wstring command_line(const std::filesystem::path& exe) { return L"\"" + exe.wstring() + L"\" \"%1\""; }

std::wstring read_default(const std::wstring& key) {
    DWORD bytes = 0;
    if (RegGetValueW(HKEY_CURRENT_USER, key.c_str(), nullptr, RRF_RT_REG_SZ, nullptr, nullptr, &bytes) != ERROR_SUCCESS) return {};
    std::wstring value(bytes / sizeof(wchar_t) + 1, L'\0');
    bytes = static_cast<DWORD>(value.size() * sizeof(wchar_t));
    if (RegGetValueW(HKEY_CURRENT_USER, key.c_str(), nullptr, RRF_RT_REG_SZ, nullptr, value.data(), &bytes) != ERROR_SUCCESS) return {};
    value.resize(wcslen(value.c_str()));
    return value;
}

LSTATUS write(const std::wstring& key, const wchar_t* name, const std::wstring& value) {
    return RegSetKeyValueW(HKEY_CURRENT_USER, key.c_str(), name, REG_SZ, value.c_str(),
                           static_cast<DWORD>((value.size() + 1) * sizeof(wchar_t)));
}

std::error_code to_error(LSTATUS status) { return {static_cast<int>(status), std::system_category()}; }

LSTATUS remove_keys() {
    LSTATUS result = ERROR_SUCCESS;
    for (const auto* key : kKeys) {
        const LSTATUS status = RegDeleteTreeW(HKEY_CURRENT_USER, key);
        if (status != ERROR_SUCCESS && status != ERROR_FILE_NOT_FOUND) result = status;
    }
    return result;
}

void notify_explorer() { SHChangeNotify(SHCNE_ASSOCCHANGED, SHCNF_IDLIST, nullptr, nullptr); }

}  // namespace

bool registered(const std::filesystem::path& exe) {
    const std::wstring expected = command_line(exe);
    for (const auto* key : kKeys) {
        const std::wstring actual = read_default(std::wstring(key) + L"\\command");
        if (CompareStringOrdinal(actual.c_str(), -1, expected.c_str(), -1, TRUE) != CSTR_EQUAL) return false;
    }
    return true;
}

std::error_code enable(const std::filesystem::path& exe, const wchar_t* title) {
    LSTATUS status = ERROR_SUCCESS;
    for (const auto* name : kKeys) {
        const std::wstring key = name;
        if (status == ERROR_SUCCESS) status = write(key, nullptr, title);
        if (status == ERROR_SUCCESS) status = write(key, L"Icon", L"\"" + exe.wstring() + L"\",0");
        if (status == ERROR_SUCCESS) status = write(key, L"MultiSelectModel", L"Player");
        if (status == ERROR_SUCCESS) status = write(key + L"\\command", nullptr, command_line(exe));
    }
    if (status != ERROR_SUCCESS) remove_keys();  // keine halben Einträge zurücklassen
    notify_explorer();
    return to_error(status);
}

std::error_code disable() {
    const LSTATUS status = remove_keys();
    notify_explorer();
    return to_error(status);
}

}  // namespace unlocker::ui::classic_menu

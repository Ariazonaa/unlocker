#pragma once

#include <filesystem>
#include <system_error>

// Klassisches Explorer-Kontextmenü (HKCU, keine Adminrechte, keine Signatur) aus der App ein- und ausschalten –
// dieselben Schlüssel wie packaging\register-classic-menu.ps1. Unter Windows 11 steht der Eintrag unter
// "Weitere Optionen anzeigen" (Umschalt+F10); das neue Menü braucht das signierte Paket (shell_package.h).
namespace unlocker::ui::classic_menu {

// true = Einträge für Dateien und Ordner sind da und starten genau diese EXE. Zeigen sie woandershin (Ordner
// verschoben, andere Version), ist das false – enable() richtet sie dann neu ein.
bool registered(const std::filesystem::path& exe);

std::error_code enable(const std::filesystem::path& exe, const wchar_t* title);
std::error_code disable();

}  // namespace unlocker::ui::classic_menu

# Privacy policy

For Unlocker from <https://github.com/Ariazonaa/unlocker>: the window (`unlocker.exe`), the command line tool
(`unlockerc.exe`) and the Explorer context menu. Last changed: 1 January 2027.

## In short

- The maintainer collects nothing. Unlocker has no server and no account, and sends no statistics and no crash reports.
- Unlocker does not connect to the internet. It does not look for updates.
- What it finds out about your files and programs is shown to you and not saved.

## What Unlocker reads

To find out what is holding a file or folder, Unlocker looks at:

- the files and folders you choose, and the list of files in a folder you choose
- the running programs: name, process ID, location, open files, loaded modules and working directory
- if a file is opened through a network share of your PC: the user name and, if it can be told, the name of the computer
  that has it open. This needs administrator rights.

This is used for the list you see and for the action you choose, such as unlocking or deleting. It is gone when you
close the program. Unlocker writes no log.

The command line tool prints the result to the console. If you redirect it into a file, that file is yours to keep or
delete.

If you choose a file on a network drive, Windows reads it from that server, as Explorer does.

## What is kept on your PC

| Where | Holds | Kept |
| --- | --- | --- |
| `settings.json`, next to `unlocker.exe` if `portable.ini` is there (as in the download), otherwise in `%LOCALAPPDATA%\Unlocker` | window position, columns, sorting, and the names of programs whose groups you collapsed in the list. No file names and no paths | until you delete it |
| `HKCU\Software\Classes`, the `Unlocker` keys under `*\shell` and `Directory\shell` | the classic right-click menu entry with the location of `unlocker.exe`, only if you add it | until you remove the entry |
| Windows' own list of files to delete on the next restart | the path of a file or folder, only if you choose "delete on restart" | until the restart |

The optional script for the new Windows 11 menu (`register-w11-menu.ps1`) also creates a certificate in your Windows
certificate store, its public part as `unlocker-dev.cer` in the temp folder, and the package `unlocker-sparse.msix` next
to the settings. These stay until you remove them.

## Sharing

The maintainer receives no data from Unlocker and so has none to share or sell. Unlocker does not pass data on to anyone
else.

If you open an issue on GitHub, what you write and attach there is public. Output and screenshots can show file paths,
user names and program names, so look through them first.

## Deleting your data

Switch off the right-click menu entries, then delete the program folder and, if it exists, `%LOCALAPPDATA%\Unlocker`.

## Changes and questions

Changes to this policy are made in this file, and its
[history](https://github.com/Ariazonaa/unlocker/commits/main/PRIVACY.md) shows them. Questions are welcome as an
[issue](https://github.com/Ariazonaa/unlocker/issues).

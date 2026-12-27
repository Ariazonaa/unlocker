<#
.SYNOPSIS
    Prüft den Schalter "Weitere > Rechtsklick-Menü im Explorer" (IDM_CLASSIC_MENU) an der echten unlocker.exe:
    gleiche Registry-Werte wie packaging\register-classic-menu.ps1, Häkchen, Reparatur eines alten Pfads, Start per Verb.
    Ändert HKCU\Software\Classes und öffnet Fenster – läuft deshalb nur in der CI (Wegwerf-Rechner) oder mit -Force.
#>
param(
    [string]$BinDir = (Join-Path $PSScriptRoot "..\build\x64-release\bin"),
    [string]$OutDir = (Join-Path $PSScriptRoot "..\build\classic-menu-shots"),
    [switch]$Force
)
$ErrorActionPreference = "Stop"
if (-not $Force -and $env:GITHUB_ACTIONS -ne "true") { throw "Ändert das Kontextmenü dieses Benutzers - nur in der CI oder mit -Force." }

$exe = [IO.Path]::GetFullPath((Join-Path $BinDir "unlocker.exe"))
$script = Join-Path $PSScriptRoot "..\packaging\register-classic-menu.ps1"
New-Item -ItemType Directory -Force $OutDir | Out-Null
$fileKey = "HKCU:\Software\Classes\*\shell\Unlocker"
$dirKey = "HKCU:\Software\Classes\Directory\shell\Unlocker"
$neighbor = "HKCU:\Software\Classes\Directory\shell\UnlockerTestNeighbor"
$failed = 0
function Check($name, $ok, $detail = "") {
    if ($ok) { "PASS  $name" } else { "FAIL  $name $detail"; $script:failed++ }
}

Add-Type -AssemblyName System.Drawing, System.Windows.Forms
Add-Type @"
using System; using System.Text; using System.Collections.Generic; using System.Runtime.InteropServices;
public static class W {
    delegate bool EnumProc(IntPtr h, IntPtr l);
    [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc p, IntPtr l);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
    [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassNameW(IntPtr h, StringBuilder s, int n);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetWindowTextW(IntPtr h, StringBuilder s, int n);
    [DllImport("user32.dll")] public static extern bool PostMessageW(IntPtr h, uint m, IntPtr w, IntPtr l);
    [DllImport("user32.dll")] static extern IntPtr SendMessageW(IntPtr h, uint m, IntPtr w, IntPtr l);
    [DllImport("user32.dll")] static extern uint GetMenuState(IntPtr menu, uint id, uint flags);
    [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr dc, uint flags);
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
    public struct RECT { public int L, T, R, B; }
    public static string Class(IntPtr h) { var s = new StringBuilder(256); GetClassNameW(h, s, 256); return s.ToString(); }
    public static string Text(IntPtr h) { var s = new StringBuilder(512); GetWindowTextW(h, s, 512); return s.ToString(); }
    public static IntPtr[] Windows(uint pid) {
        var list = new List<IntPtr>();
        EnumWindows((h, l) => { uint p; GetWindowThreadProcessId(h, out p); if (p == pid && IsWindowVisible(h)) list.Add(h); return true; }, IntPtr.Zero);
        return list.ToArray();
    }
    public static int ItemState(IntPtr popup, uint id) { return unchecked((int)GetMenuState(SendMessageW(popup, 0x01E1, IntPtr.Zero, IntPtr.Zero), id, 0)); }
}
"@

function Wait-Until([scriptblock]$test, $seconds = 10) {
    $deadline = (Get-Date).AddSeconds($seconds)
    do { $value = & $test; if ($value) { return $value }; Start-Sleep -Milliseconds 150 } while ((Get-Date) -lt $deadline)
}
function Get-Main($id) { [W]::Windows([uint32]$id) | Where-Object { [W]::Class($_) -ne "#32768" } | Select-Object -First 1 }
function Send-Command($id) { [W]::PostMessageW($main, 0x0111, [IntPtr]$id, [IntPtr]::Zero) | Out-Null }
function Save-Window($h, $name) {
    $r = New-Object W+RECT; [W]::GetWindowRect($h, [ref]$r) | Out-Null
    $bmp = New-Object Drawing.Bitmap ([Math]::Max(1, $r.R - $r.L)), ([Math]::Max(1, $r.B - $r.T))
    $g = [Drawing.Graphics]::FromImage($bmp); $dc = $g.GetHdc()
    [W]::PrintWindow($h, $dc, 2) | Out-Null
    $g.ReleaseHdc($dc); $g.Dispose(); $bmp.Save((Join-Path $OutDir "$name.png")); $bmp.Dispose()
}
function Get-ItemState($shot) {
    Send-Command 1007   # IDC_MORE
    $popup = Wait-Until { [W]::Windows([uint32]$app.Id) | Where-Object { [W]::Class($_) -eq "#32768" } | Select-Object -First 1 }
    if (-not $popup) { return -2 }
    Start-Sleep -Milliseconds 300
    $state = [W]::ItemState($popup, 2031)
    Save-Window $popup $shot
    [W]::PostMessageW($main, 0x001F, [IntPtr]::Zero, [IntPtr]::Zero) | Out-Null   # WM_CANCELMODE
    Wait-Until { -not ([W]::Windows([uint32]$app.Id) | Where-Object { [W]::Class($_) -eq "#32768" }) } | Out-Null
    return $state
}
function Get-Values {
    foreach ($key in $fileKey, $dirKey) {
        if (-not (Test-Path -LiteralPath $key)) { "-"; continue }
        $p = Get-ItemProperty -LiteralPath $key
        @($p."(default)", $p.Icon, $p.MultiSelectModel, (Get-ItemProperty -LiteralPath "$key\command")."(default)") -join "|"
    }
}

$app = $null
try {
    & $script -ExePath $exe | Out-Null
    $expected = @(Get-Values)
    New-Item -Path $neighbor -Force | Out-Null

    $app = Start-Process $exe -PassThru
    $main = Wait-Until { Get-Main $app.Id } 20
    Check "Fenster da" ([bool]$main)
    if (-not $main) { throw "Kein Fenster." }

    $state = Get-ItemState "menu-on"
    Check "Häkchen nach Registrierung per Skript" ($state -ge 0 -and ($state -band 8)) "(state $state)"

    Send-Command 2031
    Check "Aus: beide Einträge entfernt" ([bool](Wait-Until { -not (Test-Path -LiteralPath $fileKey) -and -not (Test-Path -LiteralPath $dirKey) }))
    Check "Aus: fremder Eintrag daneben bleibt" (Test-Path -LiteralPath $neighbor)
    $state = Get-ItemState "menu-off"
    Check "Aus: Häkchen weg" ($state -ge 0 -and -not ($state -band 8)) "(state $state)"
    Save-Window $main "window-off"

    Send-Command 2031
    Check "An: gleiche Werte wie das Skript" ([bool](Wait-Until { (@(Get-Values) -join "`n") -eq ($expected -join "`n") })) "($(@(Get-Values) -join ' / '))"
    Start-Sleep -Milliseconds 300
    Save-Window $main "window-on"

    Set-ItemProperty -LiteralPath "$fileKey\command" -Name "(default)" -Value '"C:\Old\unlocker.exe" "%1"'
    $state = Get-ItemState "menu-old-path"
    Check "Alter Pfad: kein Häkchen" ($state -ge 0 -and -not ($state -band 8)) "(state $state)"
    Send-Command 2031
    Check "Alter Pfad: ein Klick repariert" ([bool](Wait-Until { (@(Get-Values) -join "`n") -eq ($expected -join "`n") }))
    Check "Kein Fehlerdialog" (@([W]::Windows([uint32]$app.Id)).Count -eq 1)
    Stop-Process -Id $app.Id -Force; $app.WaitForExit(); $app = $null

    # Der Eintrag startet Unlocker mit der Datei und mit dem Ordner
    $work = New-Item -ItemType Directory -Force (Join-Path ([IO.Path]::GetTempPath()) "unlocker-classic ü")
    Set-Content (Join-Path $work.FullName "pick me.txt") "x"
    $shell = New-Object -ComObject Shell.Application
    foreach ($case in @{ Dir = $work.FullName; Name = "pick me.txt" }, @{ Dir = $work.Parent.FullName; Name = $work.Name }) {
        $shell.Namespace($case.Dir).ParseName($case.Name).InvokeVerb("Unlocker")
        $title = Wait-Until { Get-Process unlocker -ErrorAction SilentlyContinue | ForEach-Object { $h = Get-Main $_.Id; if ($h) { [W]::Text($h) } } | Where-Object { $_ -like "$($case.Name)*" } } 20
        Check "Verb startet Unlocker mit '$($case.Name)'" ([bool]$title)
        Get-Process unlocker -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $exe } | Stop-Process -Force
        Start-Sleep -Milliseconds 500
    }
    Remove-Item -LiteralPath $work.FullName -Recurse -Force
} finally {
    if ($app -and -not $app.HasExited) { Stop-Process -Id $app.Id -Force }
    Remove-Item -LiteralPath $neighbor -Recurse -Force -ErrorAction SilentlyContinue
    & $script -Remove | Out-Null
}
"$failed Fehler"
exit [int]($failed -gt 0)

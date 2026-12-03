[CmdletBinding()]
param(
    [string]$ExePath,
    [string]$OutputDir
)

$ErrorActionPreference = "Stop"

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$rootDir = Split-Path -Parent $scriptDir

if (-not $ExePath) {
    $cand64 = Join-Path $rootDir "emka-w64.exe"
    $cand32 = Join-Path $rootDir "emka-w32.exe"
    if (Test-Path $cand64 -PathType Leaf) {
        $ExePath = $cand64
    }
    elseif (Test-Path $cand32 -PathType Leaf) {
        $ExePath = $cand32
    }
    else {
        throw "Nie znaleziono emka-w64.exe ani emka-w32.exe w katalogu: $rootDir"
    }
}

if (-not (Test-Path $ExePath -PathType Leaf)) {
    throw "Brak pliku wykonywalnego: $ExePath"
}

if (-not $OutputDir) {
    $OutputDir = Join-Path $rootDir "docs\images"
}
New-Item -ItemType Directory -Force -Path $OutputDir | Out-Null

Add-Type -AssemblyName System.Drawing

if (-not ("Win32EmkaCap" -as [type])) {
    Add-Type @"
using System;
using System.Text;
using System.Collections.Generic;
using System.Runtime.InteropServices;

public static class Win32EmkaCap {
    [StructLayout(LayoutKind.Sequential)]
    public struct RECT { public int Left, Top, Right, Bottom; }

    public class ChildInfo {
        public IntPtr Handle;
        public IntPtr Parent;
        public int CtrlId;
        public string ClassName;
        public string Text;
        public RECT Rect;
        public bool Visible;
        public bool Enabled;
    }

    public delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);

    [DllImport("user32.dll")]
    public static extern bool EnumWindows(EnumWindowsProc lpEnumFunc, IntPtr lParam);

    [DllImport("user32.dll")]
    public static extern bool EnumChildWindows(IntPtr hWndParent, EnumWindowsProc lpEnumFunc, IntPtr lParam);

    [DllImport("user32.dll")]
    public static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint lpdwProcessId);

    [DllImport("user32.dll")]
    public static extern bool IsWindowVisible(IntPtr hWnd);

    [DllImport("user32.dll")]
    public static extern bool IsWindowEnabled(IntPtr hWnd);

    [DllImport("user32.dll")]
    public static extern IntPtr GetParent(IntPtr hWnd);

    [DllImport("user32.dll")]
    public static extern int GetDlgCtrlID(IntPtr hWnd);

    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    public static extern int GetWindowText(IntPtr hWnd, StringBuilder lpString, int nMaxCount);

    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    public static extern int GetClassName(IntPtr hWnd, StringBuilder lpClassName, int nMaxCount);

    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    public static extern IntPtr SendMessage(IntPtr hWnd, uint Msg, IntPtr wParam, string lParam);

    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    public static extern IntPtr SendMessage(IntPtr hWnd, uint Msg, IntPtr wParam, IntPtr lParam);

    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    public static extern bool PostMessage(IntPtr hWnd, uint Msg, IntPtr wParam, IntPtr lParam);

    [DllImport("user32.dll")]
    public static extern bool SetForegroundWindow(IntPtr hWnd);

    [DllImport("user32.dll")]
    public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);

    [DllImport("user32.dll")]
    public static extern bool GetWindowRect(IntPtr hWnd, out RECT lpRect);

    [DllImport("user32.dll")]
    public static extern bool MoveWindow(IntPtr hWnd, int X, int Y, int nWidth, int nHeight, bool bRepaint);

    [DllImport("user32.dll")]
    public static extern bool SetProcessDpiAwarenessContext(IntPtr dpiContext);

    [DllImport("user32.dll")]
    public static extern bool PrintWindow(IntPtr hwnd, IntPtr hdcBlt, uint nFlags);

    public static IntPtr FindVisibleWindowByPid(int pid, string titleContains) {
        IntPtr found = IntPtr.Zero;
        EnumWindows((hWnd, lParam) => {
            uint wPid;
            GetWindowThreadProcessId(hWnd, out wPid);
            if (wPid == (uint)pid && IsWindowVisible(hWnd)) {
                var sb = new StringBuilder(256);
                GetWindowText(hWnd, sb, sb.Capacity);
                if (string.IsNullOrEmpty(titleContains) || sb.ToString().Contains(titleContains)) {
                    found = hWnd;
                    return false;
                }
            }
            return true;
        }, IntPtr.Zero);
        return found;
    }

    public static IntPtr FindDialogByPid(int pid, IntPtr excludeHwnd) {
        IntPtr found = IntPtr.Zero;
        EnumWindows((hWnd, lParam) => {
            uint wPid;
            GetWindowThreadProcessId(hWnd, out wPid);
            if (wPid == (uint)pid && hWnd != excludeHwnd && IsWindowVisible(hWnd)) {
                var cls = new StringBuilder(128);
                GetClassName(hWnd, cls, cls.Capacity);
                if (cls.ToString() == "#32770") {
                    found = hWnd;
                    return false;
                }
            }
            return true;
        }, IntPtr.Zero);
        return found;
    }

    public static List<ChildInfo> GetChildren(IntPtr parent) {
        var list = new List<ChildInfo>();
        EnumChildWindows(parent, (hWnd, lParam) => {
            var cls = new StringBuilder(128);
            var txt = new StringBuilder(256);
            GetClassName(hWnd, cls, cls.Capacity);
            GetWindowText(hWnd, txt, txt.Capacity);
            RECT r;
            GetWindowRect(hWnd, out r);
            list.Add(new ChildInfo {
                Handle = hWnd,
                Parent = GetParent(hWnd),
                CtrlId = GetDlgCtrlID(hWnd),
                ClassName = cls.ToString(),
                Text = txt.ToString(),
                Rect = r,
                Visible = IsWindowVisible(hWnd),
                Enabled = IsWindowEnabled(hWnd)
            });
            return true;
        }, IntPtr.Zero);
        return list;
    }

    public static void SetEdit(IntPtr hWnd, string text) {
        SendMessage(hWnd, 0x000C, IntPtr.Zero, text); // WM_SETTEXT
    }

    public static void ClickBtn(IntPtr hWnd) {
        SendMessage(hWnd, 0x00F5, IntPtr.Zero, IntPtr.Zero); // BM_CLICK
    }

    public static void SelectComboIndex(ChildInfo combo, int idx) {
        SendMessage(combo.Handle, 0x014E, (IntPtr)idx, IntPtr.Zero); // CB_SETCURSEL
        IntPtr wParam = (IntPtr)((1 << 16) | (combo.CtrlId & 0xFFFF)); // CBN_SELCHANGE
        SendMessage(combo.Parent, 0x0111, wParam, combo.Handle); // WM_COMMAND
    }

    public static void SelectTab(IntPtr hTab, int idx) {
        SendMessage(hTab, 0x1330, (IntPtr)idx, IntPtr.Zero); // TCM_SETCURFOCUS
    }

    public static void SendCharText(IntPtr hWnd, string text) {
        foreach (char ch in text) {
            PostMessage(hWnd, 0x0102, (IntPtr)ch, IntPtr.Zero); // WM_CHAR
            System.Threading.Thread.Sleep(25);
        }
    }
}
"@
}

[Win32EmkaCap]::SetProcessDpiAwarenessContext([IntPtr](-4)) | Out-Null

$sampleCsv = Join-Path $env:TEMP ("emka_przykladowe_10_lat_" + [guid]::NewGuid().ToString("N") + ".csv")
$csvContent = @"
Okres;Sr. pensja mies. brutto (PLN)
2016;5100,00
2017;5450,00
2018;5850,00
2019;6200,00
2020;6600,00
2021;7100,00
2022;7750,00
2023;8400,00
2024;9050,00
2025;9600,00
"@
[System.IO.File]::WriteAllText($sampleCsv, $csvContent, [System.Text.UTF8Encoding]::new($true))

$proc = Start-Process -FilePath $ExePath -WorkingDirectory $rootDir -PassThru

try {
    $hwnd = [IntPtr]::Zero
    for ($i = 0; $i -lt 40; $i++) {
        Start-Sleep -Milliseconds 250
        $hwnd = [Win32EmkaCap]::FindVisibleWindowByPid($proc.Id, "Symulator Emerytury")
        if ($hwnd -ne [IntPtr]::Zero) { break }
    }
    if ($hwnd -eq [IntPtr]::Zero) {
        throw "Nie znaleziono widocznego okna aplikacji: $ExePath"
    }

    # Poczekaj na sprawdzenie statusu online i ustabilizowanie layoutu DPI
    Start-Sleep -Seconds 3
    [Win32EmkaCap]::ShowWindow($hwnd, 9) | Out-Null
    [Win32EmkaCap]::SetForegroundWindow($hwnd) | Out-Null
    Start-Sleep -Milliseconds 350

    function Refresh-Children { [Win32EmkaCap]::GetChildren($hwnd) }

    function Find-Btn([string]$text) {
        $ch = Refresh-Children
        $m = $ch | Where-Object { $_.ClassName -eq "Button" -and $_.Text -eq $text -and $_.Visible } | Select-Object -First 1
        if (-not $m) { throw "Nie znaleziono widocznego przycisku: $text" }
        return $m
    }

    function Capture-Window([string]$fileName) {
        Start-Sleep -Milliseconds 300
        $rect = New-Object Win32EmkaCap+RECT
        [Win32EmkaCap]::GetWindowRect($hwnd, [ref]$rect) | Out-Null
        $w = $rect.Right - $rect.Left
        $h = $rect.Bottom - $rect.Top
        $bmp = New-Object System.Drawing.Bitmap($w, $h)
        $gfx = [System.Drawing.Graphics]::FromImage($bmp)
        $hdc = $gfx.GetHdc()
        [Win32EmkaCap]::PrintWindow($hwnd, $hdc, 2) | Out-Null
        $gfx.ReleaseHdc($hdc)
        $gfx.Dispose()
        $dest = Join-Path $OutputDir $fileName
        $bmp.Save($dest, [System.Drawing.Imaging.ImageFormat]::Png)
        $bmp.Dispose()
        Write-Host "Zapisano zrzut: $dest ($w x $h)"
    }

    $ch = Refresh-Children
    $tabCtrl = $ch | Where-Object { $_.ClassName -eq "SysTabControl32" } | Select-Object -First 1

    # 1. Wyliczenie emerytury (art. 15)
    $editsVis = $ch | Where-Object { $_.ClassName -eq "Edit" -and $_.Visible -and $_.Enabled } | Sort-Object { $_.Rect.Top }, { $_.Rect.Left }
    [Win32EmkaCap]::SetEdit($editsVis[0].Handle, "8500")
    [Win32EmkaCap]::SetEdit($editsVis[1].Handle, "500")
    [Win32EmkaCap]::SetEdit($editsVis[2].Handle, "58,2")
    [Win32EmkaCap]::ClickBtn((Find-Btn "Oblicz Emeryturę").Handle)
    Start-Sleep -Milliseconds 350
    Capture-Window "01-wyliczenie-emerytury.png"

    # 2. Przyszla emerytura (prognoza 15 lat)
    [Win32EmkaCap]::SelectTab($tabCtrl.Handle, 1)
    Start-Sleep -Milliseconds 350
    Capture-Window "03-przyszla-emerytura.png"

    # 3. Symulacja waloryzacji
    [Win32EmkaCap]::SelectTab($tabCtrl.Handle, 0)
    Start-Sleep -Milliseconds 250
    [Win32EmkaCap]::ClickBtn((Find-Btn "Oblicz waloryzację emerytury").Handle)
    Start-Sleep -Milliseconds 350

    $chWal = Refresh-Children
    $dtPicker = $chWal | Where-Object {
        $_.ClassName -eq "Window" -and $_.Visible -and
        ($_.Rect.Bottom - $_.Rect.Top) -le 35 -and
        ($_.Rect.Right - $_.Rect.Left) -ge 35 -and
        ($_.Rect.Right - $_.Rect.Left) -le 110
    } | Select-Object -First 1
    if ($dtPicker) {
        [Win32EmkaCap]::SendMessage($dtPicker.Handle, 0x0007, [IntPtr]::Zero, [IntPtr]::Zero) | Out-Null
        [Win32EmkaCap]::SendCharText($dtPicker.Handle, "2019")
        Start-Sleep -Milliseconds 200
    }
    [Win32EmkaCap]::ClickBtn((Find-Btn "Oblicz").Handle)
    Start-Sleep -Milliseconds 350
    Capture-Window "04-symulacja-waloryzacji.png"

    # 4. System od 01.01.2013 r. (art. 18 - 10 lat + import CSV)
    [Win32EmkaCap]::SelectTab($tabCtrl.Handle, 0)
    Start-Sleep -Milliseconds 250
    $chTab0 = Refresh-Children
    $comboSys = $chTab0 | Where-Object { $_.ClassName -eq "LCLComboBox" -and $_.Visible } | Sort-Object { $_.Rect.Top } | Select-Object -First 1
    [Win32EmkaCap]::SelectComboIndex($comboSys, 2)
    Start-Sleep -Milliseconds 350

    $btnImport = Find-Btn "Importuj (Excel / CSV)..."
    [Win32EmkaCap]::PostMessage($btnImport.Handle, 0x00F5, [IntPtr]::Zero, [IntPtr]::Zero) | Out-Null

    $dlg = [IntPtr]::Zero
    for ($i = 0; $i -lt 30; $i++) {
        Start-Sleep -Milliseconds 150
        $dlg = [Win32EmkaCap]::FindDialogByPid($proc.Id, $hwnd)
        if ($dlg -ne [IntPtr]::Zero) { break }
    }
    if ($dlg -ne [IntPtr]::Zero) {
        Start-Sleep -Milliseconds 300
        $dlgCh = [Win32EmkaCap]::GetChildren($dlg)
        $dlgEdit = $dlgCh | Where-Object { $_.ClassName -eq "Edit" -and $_.Visible } | Select-Object -First 1
        $dlgOk = $dlgCh | Where-Object { $_.ClassName -eq "Button" -and $_.CtrlId -eq 1 } | Select-Object -First 1
        if ($dlgEdit -and $dlgOk) {
            [Win32EmkaCap]::SetEdit($dlgEdit.Handle, $sampleCsv)
            Start-Sleep -Milliseconds 150
            [Win32EmkaCap]::ClickBtn($dlgOk.Handle)
        }
        for ($i = 0; $i -lt 25; $i++) {
            Start-Sleep -Milliseconds 150
            $msgDlg = [Win32EmkaCap]::FindDialogByPid($proc.Id, $hwnd)
            if ($msgDlg -ne [IntPtr]::Zero -and $msgDlg -ne $dlg) {
                $mCh = [Win32EmkaCap]::GetChildren($msgDlg)
                $mOk = $mCh | Where-Object { $_.ClassName -eq "Button" } | Select-Object -First 1
                if ($mOk) { [Win32EmkaCap]::ClickBtn($mOk.Handle) }
                break
            }
        }
    }

    Start-Sleep -Milliseconds 300
    $chArt18 = Refresh-Children
    $edits18 = $chArt18 | Where-Object { $_.ClassName -eq "Edit" -and $_.Visible -and $_.Enabled } | Sort-Object { $_.Rect.Top }, { $_.Rect.Left }
    $editWys18 = $edits18 | Where-Object { ($_.Rect.Right - $_.Rect.Left) -le 70 } | Select-Object -First 1
    if ($editWys18) {
        [Win32EmkaCap]::SetEdit($editWys18.Handle, "60")
    }
    [Win32EmkaCap]::ClickBtn((Find-Btn "Oblicz Emeryturę").Handle)
    Start-Sleep -Milliseconds 350

    $r18 = New-Object Win32EmkaCap+RECT
    [Win32EmkaCap]::GetWindowRect($hwnd, [ref]$r18) | Out-Null
    [Win32EmkaCap]::MoveWindow($hwnd, $r18.Left, [Math]::Max(20, $r18.Top - 50), ($r18.Right - $r18.Left), ($r18.Bottom - $r18.Top) + 120, $true) | Out-Null
    Start-Sleep -Milliseconds 300
    Capture-Window "02-art18-10-lat.png"
}
finally {
    if ($proc -and -not $proc.HasExited) {
        $proc.CloseMainWindow() | Out-Null
        Start-Sleep -Milliseconds 400
        if (-not $proc.HasExited) { $proc.Kill() }
    }
    if (Test-Path $sampleCsv) {
        Remove-Item -Path $sampleCsv -Force -ErrorAction SilentlyContinue
    }
}

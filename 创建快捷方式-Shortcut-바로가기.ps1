# =============================================================================
#  中文：在桌面创建（或修复）「GitHub Copilot 中文版」快捷方式。
#  English: Create (or repair) the "GitHub Copilot Chinese" shortcut on the desktop.
#  한국어: 바탕 화면에 "GitHub Copilot 중국어판" 바로가기를 만들거나 복구합니다.
#
#  中文：用 Windows 原生 IShellLinkW 接口写快捷方式，因为韩文/中文文件名
#        无法通过 WScript.Shell 传递（那套接口是 ANSI 的，会报"值超出范围"）。
#  English: Uses the native IShellLinkW API. WScript.Shell is ANSI-based and fails
#           on Korean/CJK file names with "value does not fall within the expected range".
#  한국어: 네이티브 IShellLinkW 를 사용합니다. WScript.Shell 은 ANSI 기반이라
#          한글/중국어 파일명에서 "값이 범위를 벗어났습니다" 오류가 납니다.
#
#  中文：双击「创建快捷方式-Shortcut-바로가기.bat」即可运行，无需手改参数。
#  English: Just double-click the .bat next to it; no parameters needed.
#  한국어: 옆의 .bat 을 더블클릭하면 됩니다. 매개변수는 필요 없습니다.
# =============================================================================

$ErrorActionPreference = 'Stop'

$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$Exe  = Join-Path $Root '启动器-Launcher-실행기.exe'   # 启动器本体 / launcher exe / 실행기 본체
$Bat  = Join-Path $Root '双击启动-Run-실행.bat'        # 备用启动 / fallback / 대체 실행
$App  = Join-Path $env:LOCALAPPDATA 'Programs\GitHub Copilot\github.exe'

# 中文：找不到就退回默认安装路径；两者都没有就不设图标。
# English: Fall back to the default install path; if missing, skip the icon.
# 한국어: 없으면 기본 설치 경로로 대체하고, 그래도 없으면 아이콘은 생략합니다.
if (-not (Test-Path -LiteralPath $App)) {
    $App = 'C:\Users\Administrator\AppData\Local\Programs\GitHub Copilot\github.exe'
}

$target = $Exe
if (-not (Test-Path -LiteralPath $target)) { $target = $Bat }

$desktop = [Environment]::GetFolderPath('Desktop')
if (-not $desktop) { $desktop = Join-Path $env:USERPROFILE 'Desktop' }
$lnkPath = Join-Path $desktop 'GitHub Copilot 中文版.lnk'

# 中文：下面的 C# 只做一件事：用 Unicode 接口写 .lnk 文件。
# English: The C# below only writes a .lnk through the Unicode shell API.
# 한국어: 아래 C# 코드는 유니코드 셸 API 로 .lnk 를 쓰는 역할만 합니다.
$code = @'
using System;
using System.Runtime.InteropServices;
using System.Runtime.InteropServices.ComTypes;

[ComImport, Guid("00021401-0000-0000-C000-000000000046")]
public class ShellLinkCoClass { }

[ComImport, InterfaceType(ComInterfaceType.InterfaceIsIUnknown), Guid("000214F9-0000-0000-C000-000000000046")]
public interface IShellLinkW
{
    void GetPath([Out, MarshalAs(UnmanagedType.LPWStr)] System.Text.StringBuilder pszFile, int cch, IntPtr pfd, uint fFlags);
    void GetIDList(out IntPtr ppidl);
    void SetIDList(IntPtr pidl);
    void GetDescription([Out, MarshalAs(UnmanagedType.LPWStr)] System.Text.StringBuilder pszName, int cch);
    void SetDescription([MarshalAs(UnmanagedType.LPWStr)] string pszName);
    void GetWorkingDirectory([Out, MarshalAs(UnmanagedType.LPWStr)] System.Text.StringBuilder pszDir, int cch);
    void SetWorkingDirectory([MarshalAs(UnmanagedType.LPWStr)] string pszDir);
    void GetArguments([Out, MarshalAs(UnmanagedType.LPWStr)] System.Text.StringBuilder pszArgs, int cch);
    void SetArguments([MarshalAs(UnmanagedType.LPWStr)] string pszArgs);
    void GetHotkey(out short pwHotkey);
    void SetHotkey(short wHotkey);
    void GetShowCmd(out int piShowCmd);
    void SetShowCmd(int iShowCmd);
    void GetIconLocation([Out, MarshalAs(UnmanagedType.LPWStr)] System.Text.StringBuilder pszIconPath, int cch, out int piIcon);
    void SetIconLocation([MarshalAs(UnmanagedType.LPWStr)] string pszIconPath, int iIcon);
    void SetRelativePath([MarshalAs(UnmanagedType.LPWStr)] string pszPathRel, uint dwReserved);
    void Resolve(IntPtr hwnd, uint fFlags);
    void SetPath([MarshalAs(UnmanagedType.LPWStr)] string pszFile);
}

public static class ShortcutWriter
{
    public static void Create(string lnkPath, string target, string workDir, string description, string iconPath)
    {
        var link = (IShellLinkW)new ShellLinkCoClass();
        link.SetPath(target);
        if (!string.IsNullOrEmpty(workDir)) link.SetWorkingDirectory(workDir);
        if (!string.IsNullOrEmpty(description)) link.SetDescription(description);
        if (!string.IsNullOrEmpty(iconPath)) link.SetIconLocation(iconPath, 0);
        ((IPersistFile)link).Save(lnkPath, true);
    }
}
'@

Add-Type -TypeDefinition $code -Language CSharp | Out-Null

$icon = $null
if (Test-Path -LiteralPath $App) { $icon = $App }
[ShortcutWriter]::Create($lnkPath, $target, $Root, 'GitHub Copilot 中文界面 / Chinese UI / 중국어 UI', $icon)

Write-Host "快捷方式已创建 / Shortcut ready / 바로가기 생성: $lnkPath"
Write-Host "指向 / Target / 대상: $target"

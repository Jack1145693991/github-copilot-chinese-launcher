// =============================================================================
//  GitHub Copilot 中文版 · 启动器外壳（无控制台窗口）
//  GitHub Copilot Chinese Edition · launcher shell (no console window)
//  GitHub Copilot 중국어판 · 실행기 셸 (콘솔 창 없음)
//
//  中文：双击 exe 后，它在后台调用同目录的 PowerShell 脚本，然后自己立刻退出。
//  English: On double-click it silently runs the PowerShell script in the same folder, then exits.
//  한국어: 더블클릭하면 같은 폴더의 PowerShell 스크립트를 숨김 실행하고 즉시 종료합니다.
//
//  中文：编译命令见 README；需要 .NET Framework 自带的 csc.exe，无需安装任何东西。
//  English: Build command is in README; it only needs the built-in csc.exe from .NET Framework.
//  한국어: 빌드 명령은 README 참고. .NET Framework 기본 csc.exe 만 있으면 됩니다.
// =============================================================================

using System;
using System.Diagnostics;
using System.IO;
using System.Windows.Forms;

internal static class Program
{
    // 中文：脚本文件名保持不变；改名时这里和仓库工作流要一起改。
    // English: Keep this script name in sync with the workflow if you rename files.
    // 한국어: 파일명을 바꾸면 워크플로와 이 상수도 함께 바꿔야 합니다.
    private const string ScriptName = "启动器-Launcher-실행기.ps1";

    [STAThread]
    private static void Main()
    {
        try
        {
            string dir = AppDomain.CurrentDomain.BaseDirectory;
            string script = Path.Combine(dir, ScriptName);

            if (!File.Exists(script))
            {
                MessageBox.Show(
                    "找不到启动脚本 / Launcher script not found / 실행 스크립트 없음:\r\n" + script +
                    "\r\n\r\n请保留整个文件夹 / Keep the whole folder together / 폴더 전체를 유지하세요.",
                    "GitHub Copilot 中文版", MessageBoxButtons.OK, MessageBoxIcon.Error);
                return;
            }

            // 中文：把脚本按 UTF-8 读出来，复制成带 BOM 的临时文件再运行。
            //       这样无论仓库里存的是不是 BOM，PowerShell 5.1 都不会把中文读成乱码。
            // English: Copy the script into a temp file saved as UTF-8 with BOM and run that.
            //          PowerShell 5.1 then reads CJK correctly no matter how the repo stored it.
            // 한국어: 스크립트를 UTF-8 로 읽어 BOM 을 붙인 임시 파일로 복사해 실행합니다.
            //          저장소에 BOM 이 없어도 PowerShell 5.1 에서 한글/중국어가 깨지지 않습니다.
            string body = File.ReadAllText(script, new System.Text.UTF8Encoding(false));
            string tempScript = Path.Combine(Path.GetTempPath(), "copilot-zh-launcher.ps1");
            File.WriteAllText(tempScript, body, new System.Text.UTF8Encoding(true));

            // 中文：-Root 告诉脚本真实目录在哪（临时文件所在目录不是它）。
            // English: -Root passes the real folder, since the temp copy lives elsewhere.
            // 한국어: -Root 로 실제 폴더를 알려 줍니다(임시 파일 위치와 다르므로).
            var psi = new ProcessStartInfo(
                "powershell.exe",
                "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File \"" + tempScript +
                "\" -Root \"" + dir.TrimEnd('\\') + "\"")
            {
                UseShellExecute = false,
                CreateNoWindow = true,
                WorkingDirectory = dir
            };

            Process.Start(psi);
        }
        catch (Exception ex)
        {
            // 中文：极端情况下才提示，正常路径完全不打扰用户。
            // English: Only surfaces on unexpected failure; the happy path stays silent.
            // 한국어: 예외 상황에서만 표시되며 정상 경로는 조용합니다.
            MessageBox.Show("启动失败 / Launch failed / 실행 실패: " + ex.Message,
                "GitHub Copilot 中文版", MessageBoxButtons.OK, MessageBoxIcon.Error);
        }
    }
}

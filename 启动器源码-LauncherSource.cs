// =============================================================================
//  GitHub Copilot 中文版 · 启动器外壳（对话框版，无控制台窗口）
//  GitHub Copilot Chinese Edition · launcher shell with a control dialog
//
//  中文：双击 exe 后只弹出一个对话框，不会立刻改动界面；点按钮才真正开启/关闭中文。
//  English: Double-click only opens a small dialog; nothing changes until you press the button.
//
//  中文：对话框由本文件编译出的 exe 自己绘制，实际动作交给同目录的 PowerShell 脚本执行。
//  English: The dialog is drawn by this exe; the real work runs in the PowerShell script beside it.
//
//  中文：编译命令见 README，只需要 .NET Framework 自带的 csc.exe。
//  English: Build command is in README; it only needs the built-in csc.exe from .NET Framework.
// =============================================================================

using System;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Text;
using System.Threading;
using System.Windows.Forms;

internal static class Program
{
    // 中文：文件名改了要同步改这里和仓库里的工作流。
    // English: If you rename files, update these constants and the GitHub workflow too.
    internal const string ScriptName = "启动器-Launcher.ps1";
    internal const string ExeName = "启动器-Launcher.exe";
    internal const string OldExeName = "启动器-Launcher.old.exe";
    internal const string LogName = "运行日志-Log.txt";

    internal static string Root;

    [STAThread]
    private static void Main()
    {
        Root = AppDomain.CurrentDomain.BaseDirectory.TrimEnd('\\');

        // 中文：上次自动更新留下的旧 exe，开机时顺手清掉（删不掉就下次再删）。
        // English: Clean up the old exe left by a previous auto update (ignore failures).
        try
        {
            string old = Path.Combine(Root, OldExeName);
            if (File.Exists(old)) File.Delete(old);
        }
        catch { }

        bool created;
        using (var mutex = new Mutex(true, "Global\\GitHubCopilotZhCNGui", out created))
        {
            if (!created)
            {
                MessageBox.Show(
                    "GitHub Copilot 中文版已经打开了，请看任务栏上的窗口。\r\n" +
                    "The Chinese launcher dialog is already open.\r\n" +
                    "请先关掉旧窗口再双击。",
                    "GitHub Copilot 中文版", MessageBoxButtons.OK, MessageBoxIcon.Information);
                return;
            }

            if (!File.Exists(Path.Combine(Root, ScriptName)))
            {
                MessageBox.Show(
                    "缺少启动脚本 / Missing launcher script:\r\n" + Path.Combine(Root, ScriptName) +
                    "\r\n\r\n请把整个文件夹一起保留（exe、ps1、js、json 缺一不可）。\r\n" +
                    "Keep the whole folder together (exe, ps1, js and json are all required).",
                    "GitHub Copilot 中文版", MessageBoxButtons.OK, MessageBoxIcon.Error);
                return;
            }

            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            Application.Run(new ControlForm());
        }
    }

    // 中文：调用脚本执行一个动作，返回它打印的 KEY=VALUE 文本。
    // English: Run one script action and return its KEY=VALUE output.
    internal static string RunAction(string action)
    {
        try
        {
            string script = Path.Combine(Root, ScriptName);

            // 中文：把脚本读出来再写成带 BOM 的临时文件，保证 PowerShell 5.1 不会把中文读乱。
            //       文件名带动作和进程号，多次调用互不覆盖。
            // English: Re-save the script as UTF-8 with BOM so PowerShell 5.1 reads CJK correctly.
            //          The temp name includes the action and process id so calls never collide.
            string body = File.ReadAllText(script, new UTF8Encoding(false));
            string tempScript = Path.Combine(Path.GetTempPath(),
                "copilot-zh-launcher-" + action + "-" + Process.GetCurrentProcess().Id + ".ps1");
            File.WriteAllText(tempScript, body, new UTF8Encoding(true));

            string powershell = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.System),
                @"WindowsPowerShell\v1.0\powershell.exe");
            if (!File.Exists(powershell)) powershell = "powershell.exe";

            var psi = new ProcessStartInfo(powershell,
                "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File \"" + tempScript +
                "\" -Root \"" + Root + "\" -Action " + action);
            psi.UseShellExecute = false;
            psi.CreateNoWindow = true;
            psi.RedirectStandardOutput = true;
            psi.RedirectStandardError = true;
            psi.StandardOutputEncoding = Encoding.UTF8;
            psi.StandardErrorEncoding = Encoding.UTF8;
            psi.WorkingDirectory = Root;

            using (Process p = Process.Start(psi))
            {
                string stdout = p.StandardOutput.ReadToEnd();
                string stderr = p.StandardError.ReadToEnd();
                if (!p.WaitForExit(180000))
                {
                    try { p.Kill(); } catch { }
                    return "STATE=timeout";
                }
                if (!string.IsNullOrEmpty(stderr) && stderr.Trim().Length > 0)
                {
                    try
                    {
                        File.AppendAllText(Path.Combine(Root, LogName),
                            Environment.NewLine + "STDERR: " + stderr.Trim(), Encoding.UTF8);
                    }
                    catch { }
                }
                return stdout;
            }
        }
        catch (Exception ex)
        {
            return "STATE=error\r\nMSG=" + ex.Message;
        }
    }

    // 中文：从输出里取出某一行的值，找不到返回空串。
    // English: Pick one KEY=VALUE line out of the output; empty string when missing.
    internal static string Value(string output, string key)
    {
        if (string.IsNullOrEmpty(output)) return "";
        string[] lines = output.Split('\n');
        for (int i = 0; i < lines.Length; i++)
        {
            string line = lines[i].Trim();
            if (line.StartsWith(key + "=", StringComparison.OrdinalIgnoreCase))
            {
                return line.Substring(key.Length + 1).Trim();
            }
        }
        return "";
    }
}

internal sealed class ControlForm : Form
{
    private readonly Label statusLabel;
    private readonly Label hintLabel;
    private readonly Button toggleButton;
    private bool busy;

    public ControlForm()
    {
        Text = "GitHub Copilot 中文版";
        ClientSize = new Size(424, 246);
        FormBorderStyle = FormBorderStyle.FixedDialog;
        MaximizeBox = false;
        MinimizeBox = true;
        StartPosition = FormStartPosition.CenterScreen;
        TopMost = true;
        Font = new Font("Microsoft YaHei UI", 9f);

        var title = new Label();
        title.Text = "GitHub Copilot 中文版";
        title.Font = new Font("Microsoft YaHei UI", 14f, FontStyle.Bold);
        title.AutoSize = true;
        title.Location = new Point(24, 16);

        var subtitle = new Label();
        subtitle.Text = "Chinese Launcher · 点下面的按钮开启或关闭中文界面";
        subtitle.AutoSize = true;
        subtitle.ForeColor = Color.DimGray;
        subtitle.Location = new Point(26, 54);

        statusLabel = new Label();
        statusLabel.Text = "正在检测当前状态…";
        statusLabel.Font = new Font("Microsoft YaHei UI", 10.5f, FontStyle.Bold);
        statusLabel.AutoSize = false;
        statusLabel.Size = new Size(372, 26);
        statusLabel.Location = new Point(26, 84);

        toggleButton = new Button();
        toggleButton.Text = "启动 / 关闭中文";
        toggleButton.Font = new Font("Microsoft YaHei UI", 11f, FontStyle.Bold);
        toggleButton.Size = new Size(372, 48);
        toggleButton.Location = new Point(26, 116);
        toggleButton.Click += OnToggleClick;

        hintLabel = new Label();
        hintLabel.Text = "点开后才会生效；不点按钮不会改动 Copilot。";
        hintLabel.AutoSize = false;
        hintLabel.Size = new Size(372, 58);
        hintLabel.Location = new Point(26, 176);
        hintLabel.ForeColor = Color.Gray;

        Controls.Add(title);
        Controls.Add(subtitle);
        Controls.Add(statusLabel);
        Controls.Add(toggleButton);
        Controls.Add(hintLabel);
    }

    protected override void OnShown(EventArgs e)
    {
        base.OnShown(e);
        // 中文：先查状态，再在后台查一次更新；两者串行，避免抢同一个临时文件。
        // English: Query the state first, then check for updates - serial, so calls never collide.
        Thread t = new Thread(delegate()
        {
            string output = Program.RunAction("status");
            string state = Program.Value(output, "STATE");
            SafeUpdate(delegate { ApplyState(state, ""); });

            string update = Program.RunAction("update");
            string result = Program.Value(update, "UPDATE");
            SafeUpdate(delegate
            {
                if (result == "updated" || File.Exists(Path.Combine(Program.Root, Program.OldExeName)))
                {
                    hintLabel.Text = "已自动下载新版本，下次打开这个程序就是新版。";
                }
            });
        });
        t.IsBackground = true;
        t.Start();
    }

    private void OnToggleClick(object sender, EventArgs e)
    {
        if (busy) return;

        busy = true;
        toggleButton.Enabled = false;
        toggleButton.Text = "处理中，请稍候…";
        statusLabel.ForeColor = Color.DimGray;
        statusLabel.Text = "正在切换，首次切换可能要几十秒…";
        hintLabel.Text = "切换到中文时若 Copilot 正在运行，会自动重启一次，聊天记录不会丢失。";

        Thread t = new Thread(delegate()
        {
            string output = Program.RunAction("toggle");
            string state = Program.Value(output, "STATE");
            string msg = Program.Value(output, "MSG");
            SafeUpdate(delegate
            {
                busy = false;
                toggleButton.Enabled = true;
                ApplyState(state, msg);
            });
        });
        t.IsBackground = true;
        t.Start();
    }

    // 中文：把脚本返回的状态翻译成人能看懂的一句话。
    // English: Turn the script result into one plain sentence for the user.
    private void ApplyState(string state, string message)
    {
        toggleButton.Enabled = true;

        switch ((state ?? "").ToLowerInvariant())
        {
            case "zh":
                statusLabel.Text = "当前状态：中文已开启";
                statusLabel.ForeColor = Color.SeaGreen;
                toggleButton.Text = "关闭中文";
                hintLabel.Text = "需要英文原版时，再点一次这个按钮即可还原。";
                break;

            case "en":
                statusLabel.Text = "当前状态：英文（中文未开启）";
                statusLabel.ForeColor = Color.DimGray;
                toggleButton.Text = "启动中文";
                hintLabel.Text = "点「启动中文」后界面变成中文；下次打开请再点这个按钮。";
                break;

            case "noapp":
                statusLabel.Text = "当前状态：未检测到 GitHub Copilot";
                statusLabel.ForeColor = Color.Firebrick;
                toggleButton.Text = "启动 / 关闭中文";
                toggleButton.Enabled = false;
                hintLabel.Text = "请先安装官方 GitHub Copilot 桌面版，再回来点按钮。";
                break;

            case "noport":
                statusLabel.Text = "当前状态：应用已打开，但中文层没接上";
                statusLabel.ForeColor = Color.Firebrick;
                toggleButton.Text = "再试一次";
                hintLabel.Text = "请稍等几秒再点一次按钮；若仍失败，关掉 Copilot 后重试。";
                break;

            case "timeout":
                statusLabel.Text = "当前状态：等待超时";
                statusLabel.ForeColor = Color.Firebrick;
                toggleButton.Text = "启动 / 关闭中文";
                hintLabel.Text = "本次操作超过 3 分钟没有完成，请再点一次按钮。";
                break;

            default:
                statusLabel.Text = "当前状态：未知，请重试";
                statusLabel.ForeColor = Color.Firebrick;
                toggleButton.Text = "启动 / 关闭中文";
                hintLabel.Text = string.IsNullOrEmpty(message) ? "点按钮再试一次。" : message;
                break;
        }
    }

    // 中文：跨线程更新界面用这个，避免线程异常。
    // English: Update the UI from a worker thread safely.
    private void SafeUpdate(MethodInvoker action)
    {
        try
        {
            if (IsDisposed) return;
            if (InvokeRequired) BeginInvoke(action);
            else action();
        }
        catch { }
    }
}

param(
    [int]$DebugPort = 9333,
    [string]$Root = ''
)

# =============================================================================
#  GitHub Copilot 中文版 · 双击即用的中文启动器
#  GitHub Copilot Chinese Edition · double-click launcher
#  GitHub Copilot 중국어판 · 더블클릭 실행기
#
#  中文：本脚本以「可汉化」方式启动 GitHub Copilot，并向界面注入中文词典。
#  English: This script launches GitHub Copilot with a local debugging port and
#           injects a Chinese dictionary into its UI. No official file is modified.
#  한국어: 이 스크립트는 GitHub Copilot 을 디버깅 포트와 함께 실행하고 UI 에
#          중국어 사전을 주입합니다. 공식 파일은 수정하지 않습니다.
#
#  中文：文件编码必须为 UTF-8 with BOM，否则 Windows PowerShell 5.1 会把中文读成乱码。
#  English: Keep this file UTF-8 with BOM, otherwise PowerShell 5.1 garbles CJK text.
#  한국어: 이 파일은 반드시 UTF-8(BOM) 이어야 합니다. 아니면 PowerShell 5.1 에서 깨집니다.
# =============================================================================

$ErrorActionPreference = 'Stop'

# ---- 路径与常量 / Paths and constants / 경로와 상수 -------------------------
# 中文：启动器 exe 会把脚本复制成带 BOM 的临时文件再运行，此时用 -Root 传回真实目录。
# English: The exe runs a BOM-safe temp copy and passes the real folder via -Root.
# 한국어: exe 는 BOM 이 있는 임시 복사본을 실행하며 실제 폴더를 -Root 로 넘깁니다.
$Root        = if ($Root) { $Root } else { Split-Path -Parent $MyInvocation.MyCommand.Path }
$LogFile     = Join-Path $Root '运行日志-Log-로그.txt'
$DictFile    = Join-Path $Root '汉化词典-Dictionary-사전.json'
$EngineFile  = Join-Path $Root '汉化引擎-Engine-엔진.js'
$ExeFile     = Join-Path $Root '启动器-Launcher-실행기.exe'
$VersionFile = Join-Path $Root '版本-Version-버전.txt'
$MutexName   = 'Global\GitHubCopilotZhCN'
$RepoSlug    = 'Jack1145693991/github-copilot-chinese-launcher'

# ---- 日志 / Logging / 로그 ---------------------------------------------------
function Write-Log([string]$msg) {
    try {
        $line = '{0}  {1}' -f (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'), $msg
        Add-Content -LiteralPath $LogFile -Value $line -Encoding UTF8
    } catch { }
}

# ---- 弹窗 / Message boxes / 메시지 박스 --------------------------------------
function Show-Message([string]$text, [string]$title, [string]$kind = 'Info') {
    Add-Type -AssemblyName System.Windows.Forms -ErrorAction SilentlyContinue
    switch ($kind) {
        'Error' { [void][System.Windows.Forms.MessageBox]::Show($text, $title, 'OK', 'Error') }
        'Ask'   { return [System.Windows.Forms.MessageBox]::Show($text, $title, 'YesNo', 'Question') }
        default { [void][System.Windows.Forms.MessageBox]::Show($text, $title, 'OK', 'Information') }
    }
}

# ---- 顶部提示条 / Toast tip / 상단 토스트 ------------------------------------
# 中文：2.6 秒自动消失的小黑条，用于告知结果，不做任何阻断。
# English: A small dark bar that disappears after 2.6s. It never blocks the user.
# 한국어: 2.6 초 후 사라지는 작은 검은 바. 사용자를 막지 않습니다.
function Show-Toast([string]$text) {
    try {
        Add-Type -AssemblyName System.Windows.Forms
        Add-Type -AssemblyName System.Drawing
        $form = New-Object System.Windows.Forms.Form
        $form.FormBorderStyle = 'None'
        $form.StartPosition = 'Manual'
        $form.ShowInTaskbar = $false
        $form.TopMost = $true
        $form.BackColor = [System.Drawing.Color]::FromArgb(32, 32, 32)
        $form.Size = New-Object System.Drawing.Size(380, 66)
        $area = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
        $form.Location = New-Object System.Drawing.Point([int](($area.Width - 380) / 2), [int]($area.Top + 48))

        $label = New-Object System.Windows.Forms.Label
        $label.Text = $text
        $label.ForeColor = [System.Drawing.Color]::White
        $label.Font = New-Object System.Drawing.Font('Microsoft YaHei', 11)
        $label.TextAlign = 'MiddleCenter'
        $label.Dock = 'Fill'
        [void]$form.Controls.Add($label)

        $form.Show()
        $deadline = (Get-Date).AddMilliseconds(2600)
        while ((Get-Date) -lt $deadline) {
            [System.Windows.Forms.Application]::DoEvents()
            Start-Sleep -Milliseconds 60
        }
        $form.Close()
        $form.Dispose()
    } catch { }
}

# ---- 查找 GitHub Copilot 安装位置 / Locate the app / 앱 위치 찾기 -------------
function Find-AppPath {
    $candidates = @(
        "$env:LOCALAPPDATA\Programs\GitHub Copilot\github.exe",
        "$env:ProgramFiles\GitHub Copilot\github.exe",
        "${env:ProgramFiles(x86)}\GitHub Copilot\github.exe"
    )
    foreach ($c in $candidates) { if (Test-Path -LiteralPath $c) { return $c } }

    foreach ($key in @(
            'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*',
            'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*',
            'HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*')) {
        try {
            $item = Get-ItemProperty $key -ErrorAction SilentlyContinue |
                Where-Object { $_.DisplayName -like '*GitHub Copilot*' } | Select-Object -First 1
            if ($item) {
                foreach ($field in @('DisplayIcon', 'InstallLocation')) {
                    $v = $item.$field
                    if (-not $v) { continue }
                    $v = $v.Trim('"')
                    if ($v -like '*.exe' -and (Test-Path -LiteralPath $v)) { return $v }
                    $p = Join-Path $v 'github.exe'
                    if (Test-Path -LiteralPath $p) { return $p }
                }
            }
        } catch { }
    }
    return $null
}

# ---- 端口与 CDP 通信 / Port and CDP helpers / 포트와 CDP 통신 -----------------
function Test-PortFree([int]$port) {
    try {
        $c = New-Object System.Net.Sockets.TcpClient
        $c.Connect('127.0.0.1', $port)
        $c.Close()
        return $false
    } catch { return $true }
}

function Get-CdpTargets([int]$port) {
    $r = Invoke-RestMethod -Uri "http://127.0.0.1:$port/json/list" -TimeoutSec 4
    return @($r)
}

# 中文：向页面执行一段 JS（走 DevTools WebSocket 的 Runtime.evaluate）。
# English: Run JS inside the page through the DevTools WebSocket (Runtime.evaluate).
# 한국어: DevTools WebSocket(Runtime.evaluate) 로 페이지 안에서 JS 를 실행합니다.
function Invoke-JsOnPage([string]$wsUrl, [string]$js, [int]$timeoutSec = 20) {
    $ws = [System.Net.WebSockets.ClientWebSocket]::new()
    try {
        [void]$ws.ConnectAsync([Uri]$wsUrl, [System.Threading.CancellationToken]::None).GetAwaiter().GetResult()
        $payload = @{
            id     = 1
            method = 'Runtime.evaluate'
            params = @{ expression = $js; returnByValue = $true; awaitPromise = $true }
        } | ConvertTo-Json -Depth 10 -Compress

        $bytes = [Text.Encoding]::UTF8.GetBytes($payload)
        [void]$ws.SendAsync([ArraySegment[byte]]::new($bytes), [System.Net.WebSockets.WebSocketMessageType]::Text, $true, [System.Threading.CancellationToken]::None).GetAwaiter().GetResult()

        $buffer = New-Object byte[] 65536
        $sb = New-Object System.Text.StringBuilder
        $deadline = (Get-Date).AddSeconds($timeoutSec)
        while ((Get-Date) -lt $deadline) {
            $task = $ws.ReceiveAsync([ArraySegment[byte]]::new($buffer), [System.Threading.CancellationToken]::None)
            if (-not $task.Wait($timeoutSec * 1000)) { throw 'receive timeout' }
            $res = $task.Result
            [void]$sb.Append([Text.Encoding]::UTF8.GetString($buffer, 0, $res.Count))
            if ($res.EndOfMessage) {
                $text = $sb.ToString()
                [void]$sb.Clear()
                if ($text) {
                    $msg = $text | ConvertFrom-Json
                    if ($msg.id -eq 1) {
                        if ($msg.result.exceptionDetails) { throw ('page script error: ' + $msg.result.exceptionDetails.text) }
                        return $msg.result.result.value
                    }
                }
            }
        }
        throw 'no response from page'
    } finally {
        try { $ws.Dispose() } catch { }
    }
}

# ---- 词典脚本 / Dictionary script / 사전 스크립트 -----------------------------
function Get-DictScript {
    $json = Get-Content -LiteralPath $DictFile -Raw -Encoding UTF8 | ConvertFrom-Json
    $mini = $json | ConvertTo-Json -Depth 8 -Compress
    return "window.__ZH_DICT__ = $mini; 'dict-ready';"
}

# ---- 自动更新 / Auto update / 자동 업데이트 ----------------------------------
# 中文：从 GitHub Releases 读取最新版本；比本地新就下载并替换启动器 exe。
# English: Read the latest release from GitHub; if newer, download and replace the launcher exe.
# 한국어: GitHub Releases 의 최신 버전을 확인하고, 더 새로우면 exe 를 내려받아 교체합니다.
function Get-LocalVersion {
    try {
        if (Test-Path -LiteralPath $VersionFile) {
            $v = (Get-Content -LiteralPath $VersionFile -Raw -Encoding UTF8).Trim()
            if ($v) { return $v }
        }
    } catch { }
    return '0.0.0'
}

function Invoke-SelfUpdate {
    try {
        $headers = @{ 'User-Agent' = 'CopilotZhLauncher'; 'Accept' = 'application/vnd.github+json' }
        $rel = Invoke-RestMethod -Uri "https://api.github.com/repos/$RepoSlug/releases/latest" -Headers $headers -TimeoutSec 8
        if (-not $rel -or -not $rel.tag_name) { return }

        $remote = ($rel.tag_name -replace '^v', '').Trim()
        $local = Get-LocalVersion
        if ([version]$remote -le [version]$local) { Write-Log "版本已是最新: $local"; return }

        $asset = @($rel.assets) | Where-Object { $_.name -like '*.exe' } | Select-Object -First 1
        if (-not $asset) { Write-Log '最新版本没有 exe 资产，跳过更新'; return }

        $tmp = Join-Path $env:TEMP ('copilot-zh-' + $remote + '.exe')
        Invoke-WebRequest -Uri $asset.browser_download_url -OutFile $tmp -Headers @{ 'User-Agent' = 'CopilotZhLauncher' } -TimeoutSec 60
        if ((Get-Item -LiteralPath $tmp).Length -lt 1024) { Write-Log '下载文件过小，放弃更新'; return }

        Move-Item -LiteralPath $tmp -Destination $ExeFile -Force
        Set-Content -LiteralPath $VersionFile -Value $remote -Encoding UTF8
        Write-Log "启动器已更新: $local -> $remote"
        Show-Toast "启动器已更新到 v$remote"
    } catch {
        Write-Log "更新检查失败: $($_.Exception.Message)"
    }
}

# ---- 常驻守护 / Watchdog / 상주 감시 ----------------------------------------
# 中文：每 3 秒检查一次页面是否还带中文层，应用退出即结束自身。
# English: Every 3s verify the Chinese layer is alive; exit when the app exits.
# 한국어: 3 초마다 중국어 레이어를 확인하고, 앱이 종료되면 함께 종료합니다.
function Start-Watch([int]$port, [string]$dictScript, [int]$appPid) {
    while ($true) {
        Start-Sleep -Seconds 3
        try {
            if (-not (Get-Process -Id $appPid -ErrorAction SilentlyContinue)) { break }
            foreach ($t in (Get-CdpTargets $port)) {
                if ($t.type -ne 'page') { continue }
                try {
                    $state = Invoke-JsOnPage $t.webSocketDebuggerUrl "(()=>{if(!window.__zhCN)return false;window.__zhCN.refresh();return true})()"
                    if (-not $state) {
                        [void](Invoke-JsOnPage $t.webSocketDebuggerUrl $dictScript)
                        $r = Invoke-JsOnPage $t.webSocketDebuggerUrl (Get-Content -LiteralPath $EngineFile -Raw -Encoding UTF8)
                        Write-Log "已注入页面: $($t.url) -> $r"
                    }
                } catch { Write-Log "注入单页失败: $($_.Exception.Message)" }
            }
        } catch { }
    }
    Write-Log '应用已退出，汉化进程结束'
}

# =============================================================================
#  主流程 / Main flow / 메인 흐름
# =============================================================================
Write-Log '===== 启动器已运行 ====='

$appPath = Find-AppPath
if (-not $appPath) {
    Write-Log '未找到 github.exe'
    [void](Show-Message "未找到 GitHub Copilot 的安装位置。`n`nGitHub Copilot is not installed.`n`nGitHub Copilot 설치 위치를 찾을 수 없습니다." 'GitHub Copilot 中文版' 'Error')
    exit 1
}
Write-Log "应用路径: $appPath"

foreach ($f in @($DictFile, $EngineFile)) {
    if (-not (Test-Path -LiteralPath $f)) {
        [void](Show-Message "缺少文件 / Missing file / 파일 없음：`n$f`n`n请把整个文件夹完整复制后再运行。`nKeep the whole folder together.`n폴더 전체를 함께 두고 실행하세요." 'GitHub Copilot 中文版' 'Error')
        exit 1
    }
}

$running = @(Get-Process -Name 'github' -ErrorAction SilentlyContinue)
$mutex = $null
$isNew = $false
try {
    $mutex = New-Object System.Threading.Mutex($false, $MutexName)
    try { $isNew = $mutex.WaitOne(0) }
    catch [System.Threading.AbandonedMutexException] { $isNew = $true }
    catch { $isNew = $true }
} catch { $isNew = $true }

if ($running.Count -gt 0) {
    if (-not $isNew) {
        # 中文：已在中文版中运行，只把窗口叫到前台。
        # English: Already running in Chinese mode; just bring the window forward.
        # 한국어: 이미 중국어 모드로 실행 중이므로 창만 앞으로 가져옵니다.
        try {
            Add-Type -AssemblyName Microsoft.VisualBasic -ErrorAction SilentlyContinue
            $h = (Get-Process -Id $running[0].Id).MainWindowHandle
            if ($h -ne 0) { [void][Microsoft.VisualBasic.Interaction]::AppActivate('GitHub Copilot') }
        } catch { }
        Show-Toast 'Copilot 中文版已在运行 / Already running / 이미 실행 중'
        exit 0
    }

    $ans = Show-Message @"
GitHub Copilot 正在运行，需要重启才能加载中文界面。
GitHub Copilot is running. Restart it to load the Chinese UI?
GitHub Copilot 이 실행 중입니다. 중국어 UI 를 위해 다시 시작할까요?

点「是」= 关闭并重开（聊天记录不会丢失）
Yes = restart now (your chats are kept)
예 = 지금 다시 시작 (대화 기록은 유지)

点「否」= 取消
No = cancel
아니오 = 취소
"@ 'GitHub Copilot 中文版' 'Ask'

    if ($ans -ne 'Yes') {
        Write-Log '用户取消重启'
        if ($mutex) { try { $mutex.ReleaseMutex() } catch { } }
        exit 0
    }
    Write-Log '关闭正在运行的应用'
    & taskkill.exe /IM github.exe /T /F 2>$null | Out-Null
    for ($i = 0; $i -lt 40; $i++) {
        if (-not (Get-Process -Name 'github' -ErrorAction SilentlyContinue)) { break }
        Start-Sleep -Milliseconds 250
    }
    Start-Sleep -Milliseconds 600
}
elseif (-not $isNew) {
    Write-Log '检测到旧汉化进程，继续'
}

# 中文：挑一个空闲端口，仅本机可访问。
# English: Pick a free port; it only listens on localhost.
# 한국어: 사용 가능한 포트를 고르며, 로컬에서만 접근됩니다.
$port = $DebugPort
while (-not (Test-PortFree $port)) { $port++ }

$env:WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS = "--remote-debugging-port=$port"
Write-Log "启动应用，调试端口 $port"
$proc = Start-Process -FilePath $appPath -PassThru
$appPid = $proc.Id

# 中文：等界面加载完成（最多约 42 秒）。
# English: Wait for the UI to load (up to ~42s).
# 한국어: UI 로딩을 최대 약 42 초까지 기다립니다.
$targets = $null
for ($i = 0; $i -lt 60; $i++) {
    Start-Sleep -Milliseconds 700
    try {
        $targets = Get-CdpTargets $port
        if ($targets -and @($targets | Where-Object { $_.type -eq 'page' }).Count -gt 0) { break }
    } catch { }
}

if (-not $targets) {
    Write-Log '未能连接界面（应用照常打开，但未汉化）'
    [void](Show-Message "应用已打开，但这次没能接入中文界面。`n`nThe app is running, but the Chinese layer could not attach this time.`n`n앱은 실행되었지만 중국어 레이어를 붙이지 못했습니다.`n`n应用可以正常使用，稍后重新双击启动器再试即可。" 'GitHub Copilot 中文版' 'Error')
    exit 1
}

try {
    $dictScript = Get-DictScript
    $engine = Get-Content -LiteralPath $EngineFile -Raw -Encoding UTF8
    $done = $false
    foreach ($t in @($targets | Where-Object { $_.type -eq 'page' })) {
        try {
            [void](Invoke-JsOnPage $t.webSocketDebuggerUrl $dictScript)
            $r = Invoke-JsOnPage $t.webSocketDebuggerUrl $engine
            Write-Log "注入成功: $($t.url) -> $r"
            $done = $true
        } catch { Write-Log "注入失败: $($_.Exception.Message)" }
    }
    if ($done) {
        Show-Toast 'GitHub Copilot 中文版已启动 / Chinese UI ready / 중국어 UI 준비 완료'
    } else {
        [void](Show-Message '界面汉化没有成功，应用已按原版打开。`nThe Chinese layer failed; the app opened in English.`n중국어 레이어 실패, 영어 UI 로 열렸습니다.' 'GitHub Copilot 中文版' 'Error')
    }
} catch {
    Write-Log "注入过程异常: $($_.Exception.Message)"
}

# 中文：界面已经中文后再检查更新，不会拖慢启动；更新下个版本生效。
# English: Check for updates only after the UI is ready, so startup stays fast.
# 한국어: UI 가 준비된 뒤에 업데이트를 확인해 시작이 느려지지 않습니다.1
Invoke-SelfUpdate

Start-Watch -port $port -dictScript (Get-DictScript) -appPid $appPid

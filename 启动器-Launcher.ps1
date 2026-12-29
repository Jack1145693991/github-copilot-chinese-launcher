param(
    [string]$Root = '',
    [ValidateSet('status', 'on', 'off', 'toggle', 'update')]
    [string]$Action = 'status',
    [int]$BasePort = 9333
)

# =============================================================================
#  GitHub Copilot 中文版 · 中文开关脚本
#  GitHub Copilot Chinese Edition · Chinese UI switch script
#
#  中文：本脚本不直接弹窗，由「启动器-Launcher.exe」调用，按 -Action 执行一件事：
#        status=查询当前是否中文  on=打开中文  off=关闭中文  toggle=开/关  update=检查更新。
#  English: This script is driven by the launcher exe through -Action:
#           status = report current state, on = enable Chinese, off = disable,
#           toggle = switch either way, update = check GitHub for a newer exe.
#
#  中文：所有结果以 KEY=VALUE 形式输出到标准输出，启动器读取后显示在对话框里。
#  English: Every result is printed as KEY=VALUE so the launcher can show it.
#
#  中文：文件编码必须为 UTF-8 with BOM，否则 PowerShell 5.1 会把中文读成乱码。
#  English: Keep this file UTF-8 with BOM, otherwise PowerShell 5.1 garbles CJK text.
# =============================================================================

$ErrorActionPreference = 'Stop'

# ---- 路径与常量 / Paths and constants ---------------------------------------
# 中文：启动器会把脚本复制成带 BOM 的临时文件再运行，此时用 -Root 传回真实目录。
# English: The launcher runs a BOM-safe temp copy and passes the real folder via -Root.
$Root        = if ($Root) { $Root } else { Split-Path -Parent $MyInvocation.MyCommand.Path }
$LogFile     = Join-Path $Root '运行日志-Log.txt'
$DictFile    = Join-Path $Root '汉化词典-Dictionary.json'
$EngineFile  = Join-Path $Root '汉化引擎-Engine.js'
$ExeFile     = Join-Path $Root '启动器-Launcher.exe'
$OldExeFile  = Join-Path $Root '启动器-Launcher.old.exe'
$VersionFile = Join-Path $Root '版本-Version.txt'
$RepoSlug    = 'Jack1145693991/github-copilot-chinese-launcher'

# ---- 日志与输出 / Log and output --------------------------------------------
function Write-Log([string]$msg) {
    try {
        $line = '{0}  {1}' -f (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'), $msg
        Add-Content -LiteralPath $LogFile -Value $line -Encoding UTF8
    } catch { }
}

# 中文：启动器读取的一行结果，格式 KEY=VALUE。
# English: One result line the launcher parses, formatted as KEY=VALUE.
function Write-Out([string]$key, [string]$value) {
    Write-Output ('{0}={1}' -f $key, $value)
}

# ---- 查找 GitHub Copilot 安装位置 / Locate the app ---------------------------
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

# ---- 端口与调试通道 / Port and CDP helpers -----------------------------------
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

# 中文：找出本次运行中带调试端口的那个端口号；找不到返回 $null。
# English: Find the debug port used by the running app; return $null when absent.
function Find-CdpPort {
    for ($p = $BasePort; $p -le ($BasePort + 20); $p++) {
        if (Test-PortFree $p) { continue }
        try {
            $targets = Get-CdpTargets $p
            if ($targets -and @($targets | Where-Object { $_.type -eq 'page' }).Count -gt 0) { return $p }
        } catch { }
    }
    return $null
}

# 中文：向页面执行一段 JS（DevTools WebSocket 的 Runtime.evaluate）。
# English: Run JS inside the page through the DevTools WebSocket.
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

function Get-PageTargets([int]$port) {
    return @(Get-CdpTargets $port | Where-Object { $_.type -eq 'page' })
}

# ---- 词典与状态查询 / Dictionary and state -----------------------------------
function Get-DictScript {
    $json = Get-Content -LiteralPath $DictFile -Raw -Encoding UTF8 | ConvertFrom-Json
    $mini = $json | ConvertTo-Json -Depth 8 -Compress
    return "window.__ZH_DICT__ = $mini; 'dict-ready';"
}

# 中文：当前状态 noapp=应用没启动  zh=中文已开启  en=英文（中文未开启）。
# English: noapp = app not running, zh = Chinese on, en = Chinese off.
function Get-CurrentState {
    if (-not (Get-Process -Name 'github' -ErrorAction SilentlyContinue)) { return 'noapp' }
    $port = Find-CdpPort
    if (-not $port) { return 'en' }
    foreach ($t in (Get-PageTargets $port)) {
        try {
            $s = Invoke-JsOnPage $t.webSocketDebuggerUrl "(()=>{if(!window.__zhCN)return 'none';return (window.__zhCN.state?window.__zhCN.state():'zh')})()" 6
            if ($s -eq 'zh') { return 'zh' }
            if ($s -eq 'en') { return 'en' }
        } catch { }
    }
    return 'en'
}

# ---- 打开中文 / Enable Chinese ----------------------------------------------
# 中文：没有调试端口时必须重启一次应用才能接入；已有中文层就直接开启，不重复注入。
# English: Without a debug port the app must be restarted once; if the layer exists, just switch it on.
function Invoke-Enable {
    $app = Find-AppPath
    if (-not $app) { return 'noapp' }
    foreach ($f in @($DictFile, $EngineFile)) {
        if (-not (Test-Path -LiteralPath $f)) { Write-Log "缺少文件: $f"; return 'missing' }
    }

    $port = Find-CdpPort
    if ($port) {
        $targets = Get-PageTargets $port
    } else {
        if (Get-Process -Name 'github' -ErrorAction SilentlyContinue) {
            Write-Log '应用在运行但没有调试端口，重启一次应用'
            & taskkill.exe /IM github.exe /T /F 2>$null | Out-Null
            for ($i = 0; $i -lt 40; $i++) {
                if (-not (Get-Process -Name 'github' -ErrorAction SilentlyContinue)) { break }
                Start-Sleep -Milliseconds 250
            }
            Start-Sleep -Milliseconds 600
        }

        $p = $BasePort
        while (-not (Test-PortFree $p)) { $p++ }
        $env:WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS = "--remote-debugging-port=$p"
        Write-Log "启动应用，调试端口 $p"
        Start-Process -FilePath $app | Out-Null
        $port = $p

        $targets = @()
        for ($i = 0; $i -lt 70; $i++) {
            Start-Sleep -Milliseconds 700
            try {
                $targets = Get-PageTargets $port
                if ($targets.Count -gt 0) { break }
            } catch { }
        }
    }

    if (-not $targets -or $targets.Count -eq 0) {
        Write-Log '未能接入界面（应用已打开，但中文层没有挂上）'
        return 'noport'
    }

    $dictScript = Get-DictScript
    $engine = Get-Content -LiteralPath $EngineFile -Raw -Encoding UTF8
    $done = $false
    foreach ($t in $targets) {
        try {
            # 中文：页面里已有新版中文层就直接开启；没有或只有旧版图层就重新注入一次。
            # English: Switch the existing layer on; inject a fresh one when absent or outdated.
            $probe = Invoke-JsOnPage $t.webSocketDebuggerUrl "(()=>{if(!window.__zhCN)return 'none';if(window.__zhCN.enable)window.__zhCN.enable();if(window.__zhCN.state)return window.__zhCN.state();return 'unknown'})()" 8
            if ($probe -ne 'zh') {
                [void](Invoke-JsOnPage $t.webSocketDebuggerUrl $dictScript 20)
                $r = Invoke-JsOnPage $t.webSocketDebuggerUrl $engine 20
                Write-Log "注入成功（原状态 $probe）: $($t.url) -> $r"
            } else {
                Write-Log "已有中文层，直接开启: $($t.url)"
            }
            $done = $true
        } catch {
            Write-Log "注入失败: $($_.Exception.Message)"
        }
    }
    if ($done) { return 'zh' }
    return 'error'
}

# ---- 关闭中文 / Disable Chinese ---------------------------------------------
# 中文：把界面文案还原成英文，中文层留在页面里但不再生效，随时可以再打开。
# English: Restore English text; the layer stays in the page but inactive, ready to switch on again.
function Invoke-Disable {
    if (-not (Get-Process -Name 'github' -ErrorAction SilentlyContinue)) { return 'noapp' }
    $port = Find-CdpPort
    if (-not $port) { return 'en' }
    foreach ($t in (Get-PageTargets $port)) {
        try {
            [void](Invoke-JsOnPage $t.webSocketDebuggerUrl "(()=>{if(!window.__zhCN)return 'none';if(window.__zhCN.disable){window.__zhCN.disable();return 'en'}if(window.__zhCN.toggle){window.__zhCN.toggle();return 'en'}return 'none'})()" 8)
            Write-Log "已关闭中文: $($t.url)"
        } catch {
            Write-Log "关闭中文失败: $($_.Exception.Message)"
        }
    }
    return 'en'
}

# ---- 自动更新 / Auto update --------------------------------------------------
function Get-LocalVersion {
    try {
        if (Test-Path -LiteralPath $VersionFile) {
            $v = (Get-Content -LiteralPath $VersionFile -Raw -Encoding UTF8).Trim()
            if ($v) { return $v }
        }
    } catch { }
    return '0.0.0'
}

# 中文：运行中的 exe 无法被覆盖，但可以被改名；改名后放入新文件，下次打开就是新版。
# English: A running exe cannot be overwritten but can be renamed; the new file takes its place.
function Invoke-SelfUpdate {
    try {
        $headers = @{ 'User-Agent' = 'CopilotZhLauncher'; 'Accept' = 'application/vnd.github+json' }
        $rel = Invoke-RestMethod -Uri "https://api.github.com/repos/$RepoSlug/releases/latest" -Headers $headers -TimeoutSec 8
        if (-not $rel -or -not $rel.tag_name) { return 'none' }

        $remote = ($rel.tag_name -replace '^v', '').Trim()
        $local = Get-LocalVersion
        if ([version]$remote -le [version]$local) { Write-Log "版本已是最新: $local"; return 'latest' }

        $asset = @($rel.assets) | Where-Object { $_.name -like '*.exe' } | Select-Object -First 1
        if (-not $asset) { Write-Log '最新版本没有 exe 资产'; return 'noasset' }

        $tmp = Join-Path $env:TEMP ('copilot-zh-' + $remote + '.exe')
        Invoke-WebRequest -Uri $asset.browser_download_url -OutFile $tmp -Headers @{ 'User-Agent' = 'CopilotZhLauncher' } -TimeoutSec 90
        if ((Get-Item -LiteralPath $tmp).Length -lt 1024) { Write-Log '下载文件过小，放弃更新'; return 'small' }

        try { if (Test-Path -LiteralPath $OldExeFile) { Remove-Item -LiteralPath $OldExeFile -Force } } catch { }
        if (Test-Path -LiteralPath $ExeFile) { Move-Item -LiteralPath $ExeFile -Destination $OldExeFile -Force }
        Move-Item -LiteralPath $tmp -Destination $ExeFile -Force
        Set-Content -LiteralPath $VersionFile -Value $remote -Encoding UTF8
        Write-Log "启动器已更新: $local -> $remote（下次打开生效）"
        return 'updated'
    } catch {
        Write-Log "更新检查失败: $($_.Exception.Message)"
        return 'fail'
    }
}

# =============================================================================
#  主流程 / Main flow
# =============================================================================
Write-Log "===== 动作: $Action ====="

try {
    switch ($Action) {
        'status' {
            Write-Out 'STATE' (Get-CurrentState)
        }
        'on' {
            Write-Out 'STATE' (Invoke-Enable)
        }
        'off' {
            Write-Out 'STATE' (Invoke-Disable)
        }
        'toggle' {
            $current = Get-CurrentState
            Write-Log "当前状态: $current"
            if ($current -eq 'zh') { Write-Out 'STATE' (Invoke-Disable) }
            else { Write-Out 'STATE' (Invoke-Enable) }
        }
        'update' {
            Write-Out 'UPDATE' (Invoke-SelfUpdate)
        }
    }
    exit 0
} catch {
    Write-Log "异常: $($_.Exception.Message)"
    Write-Out 'STATE' 'error'
    Write-Out 'MSG' $_.Exception.Message
    exit 1
}

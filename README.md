# GitHub Copilot 中文版 / GitHub Copilot Chinese Edition

**中文**｜给 GitHub Copilot 桌面版（Windows）加一层中文界面。**不改官方文件、不破解、不注入驱动**；双击后只弹一个对话框，点按钮才开启或关闭中文。

**English**｜A thin Chinese UI layer for the GitHub Copilot desktop app on Windows. No official file is touched, no crack, no driver. Double-clicking only opens a small dialog; the button turns Chinese on or off.

> 需要 / Need: Windows 10/11 + 已安装的 GitHub Copilot 桌面版（1.8.x 测试通过 / tested on 1.8.x）

---

## 一、怎么用 / How to use

1. 打开 [Releases](../../releases)，下载最新的 **`GitHubCopilot-Chinese-Launcher.exe`**（或整包的 `...-portable.zip`）。
   GitHub 只保留英文资产名，**压缩包里的文件名才是中文+英文组合**。
   Download the newest **`GitHubCopilot-Chinese-Launcher.exe`** (or the portable zip).
   GitHub keeps ASCII asset names; **inside the zip the file names are Chinese + English**.

2. 把 exe 和 `.ps1` / `.js` / `.json` 放在**同一个文件夹**（zip 已排好）。
   Keep the exe with the `.ps1` / `.js` / `.json` files in **one folder**.

3. **双击 exe**：只出现一个对话框，这时什么都不会变。
   点「启动中文」→ 界面变中文（首次若 Copilot 正在运行会自动重启一次，聊天记录不会丢）。
   点「关闭中文」→ 界面立刻还原成英文。
   **Double-click the exe**: only a dialog shows up, nothing changes yet.
   Press "启动中文" to switch to Chinese (Copilot restarts once if it runs; chats are kept).
   Press "关闭中文" to restore English instantly.

在 Copilot 里按 `Ctrl + Alt + Z` 也能中/英切换 / `Ctrl + Alt + Z` inside Copilot also toggles the UI.

桌面快捷方式 / Desktop shortcut：运行 `创建快捷方式-Shortcut.bat`。

---

## 二、文件说明 / Files

| 文件 File | 作用 / What it does |
| --- | --- |
| `启动器-Launcher.exe` | 主入口，双击它，弹出开关对话框 / main entry, shows the switch dialog |
| `启动器-Launcher.ps1` | 实际动作：查状态、开关中文、自动更新 / the real work: status, on/off, self update |
| `汉化引擎-Engine.js` | 注入到界面的翻译引擎（只换文字，不动功能）/ in-page translation engine |
| `汉化词典-Dictionary.json` | 词条表：`英文: 中文`，可直接加行 / term table, add lines freely |
| `启动器源码-LauncherSource.cs` | exe 源码，可用 csc.exe 重新编译 / exe source |
| `双击启动-Run.bat` | exe 出问题时的备用启动 / fallback launcher |
| `创建快捷方式-Shortcut.bat/.ps1` | 生成桌面快捷方式 / make desktop shortcut |
| `使用说明-README.txt` | 给最终用户的最短说明 / short guide for end users |
| `版本-Version.txt` | 本地版本号，自动更新据此比较 / local version |

---

## 三、自动更新 / Auto update

**中文**：每次打开对话框会读本仓库的 `Releases/latest`。线上版本比本地新就下载新版 exe 替换本目录，下次打开即为新版。所以改了代码只要 Actions 构建出 release，用户端就自动跟上，不需要手动发版。

**English**: Every launch reads `Releases/latest`. When the online version is newer it downloads the exe over the local one, so the next launch already runs it. Push code → Actions builds a release → clients follow automatically.

版本号规则 / version rule：`1.1.<Actions 运行编号>`，只增不减 / only grows.

---

## 四、想加新词条 / Add translations

打开 `汉化词典-Dictionary.json`，在 `exact` 里加一行：

```json
"Some English text": "某个中文"
```

保存后点对话框上的按钮即可生效。没翻到的短句会记在 `window.__zhCN.missingList()`，方便补充。

Restart by pressing the button after editing. Untranslated short strings are listed in `window.__zhCN.missingList()`.

---

## 五、自己编译 exe / Build the exe

```bat
C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe /nologo /target:winexe /optimize ^
  /out:"启动器-Launcher.exe" /r:System.Windows.Forms.dll /codepage:65001 ^
  "启动器源码-LauncherSource.cs"
```

不需要安装 .NET SDK，Windows 自带的 csc.exe 就够（本仓库的 Actions 也这么编译）。
No SDK needed — the built-in csc.exe is enough, and CI builds the same way.

> 编辑 `.ps1` 时建议保存为 **UTF-8 with BOM**；即使没有 BOM，exe 也会复制成带 BOM 的临时文件再运行，中文不会乱码。
> Tip: the exe re-saves the script as UTF-8 with BOM, so CJK text never garbles.

---

## 六、原理与边界 / How it works and limits

- 给 WebView2 传 `WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS=--remote-debugging-port=…`，再用 CDP 的 `Runtime.evaluate` 注入翻译层。
  Pass a debugging port to WebView2, then inject the layer through CDP `Runtime.evaluate`.
- 只替换界面文案，**不读取、不上传**聊天内容与代码。
  Only UI strings are replaced; chats and code are never read or uploaded.
- 关闭中文时把原文还原，中文层留在页面里但不再生效，随时可以再打开。
  Switching off restores the original text; the layer stays but stays inactive.
- 应用升级后若个别位置变回英文，补词条即可；界面每 3 秒自愈一次。
  If an app update leaves a few strings in English, add terms; the layer self-heals every 3s.

---

## 七、许可 / License

MIT，见 [LICENSE](LICENSE)。本项目与 GitHub 官方无关，仅为界面语言辅助工具。
MIT — see [LICENSE](LICENSE). Not affiliated with GitHub; a UI-language helper only.

# GitHub Copilot 中文版 / Chinese Launcher / 중국어판

**中文**｜给 GitHub Copilot 桌面版（Windows）加一层中文界面，**不改官方文件、不破解、不注入驱动**，双击即用，随时一键切回英文。

**English**｜A thin Chinese UI layer for the GitHub Copilot desktop app (Windows). No official file is touched, no crack, no driver. Double-click to start, one hotkey to switch back to English.

**한국어**｜GitHub Copilot 데스크톱(Windows)에 중국어 UI 레이어만 얹습니다. 공식 파일 수정·크랙·드라이버 없음. 더블클릭으로 실행, 단축키로 영어 전환.

> 需要 / Need / 필요: Windows 10/11 + 已安装的 GitHub Copilot 桌面版（1.8.x 测试通过 / tested on 1.8.x）

---

## 一、怎么用 / How to use / 사용 방법

1. 打开 [Releases](../../releases)，下载最新的 **`GitHubCopilot-Chinese-Launcher.exe`**（或整包的 `...-portable.zip`）。
   GitHub 对下载文件名只保留英文，所以资产名是英文；**压缩包里的文件名才是三语组合**。
   Open [Releases](../../releases) and download the newest **`GitHubCopilot-Chinese-Launcher.exe`** (or the `...-portable.zip`).
   GitHub keeps ASCII-only asset names, so downloads are English; **inside the zip the names are trilingual**.
   [Releases](../../releases) 에서 최신 **`GitHubCopilot-Chinese-Launcher.exe`** (또는 전체 `...-portable.zip`) 를 받습니다.
   GitHub 은 다운로드 파일명을 영문으로만 유지하므로 자산명은 영문이고, **zip 내부 파일명이 3개 언어 조합**입니다.
2. 把 exe 和同目录的 `.ps1` / `.js` / `.json` 放在**同一个文件夹**（zip 已排好）。
   Keep the exe together with the `.ps1` / `.js` / `.json` files in **one folder**.
   exe 와 `.ps1` / `.js` / `.json` 을 **같은 폴더**에 둡니다.
3. **双击 exe**。首次运行若 Copilot 已在跑，会弹框问是否重启——点「是」，聊天记录不会丢。
   **Double-click the exe.** If Copilot is running you get a yes/no prompt — choose Yes; chats are kept.
   **exe 를 더블클릭**. Copilot 이 실행 중이면 재시작 여부를 묻습니다. "예"를 누르면 대화 기록은 유지됩니다.

启动后：界面中文、`Ctrl + Alt + Z` 一键在中文/英文之间切换。

After launch the UI is Chinese; press `Ctrl + Alt + Z` to toggle Chinese / English.

실행 후 UI 가 중국어가 되고, `Ctrl + Alt + Z` 로 중국어/영어를 전환합니다.

桌面快捷方式 / Desktop shortcut / 바탕 화면 바로가기：运行 `创建快捷方式-Shortcut-바로가기.bat`。

---

## 二、文件说明 / Files / 파일 목록

| 文件 File 파일 | 作用 / What it does / 역할 |
| --- | --- |
| `启动器-Launcher-실행기.exe` | 主入口，双击它 / main entry / 주 진입점 |
| `启动器-Launcher-실행기.ps1` | 启动逻辑：找应用、开调试端口、注入词典、自动更新 / launch logic and self-update / 실행 로직 |
| `汉化引擎-Engine-엔진.js` | 注入到界面的翻译引擎（只换文字，不动功能）/ in-page translation engine / 주입되는 번역 엔진 |
| `汉化词典-Dictionary-사전.json` | 词条表：`英文: 中文`，可直接加行 / term table / 단어 사전 |
| `启动器源码-LauncherSource-실행기소스.cs` | exe 源码，可用 csc.exe 重新编译 / exe source / exe 소스 |
| `双击启动-Run-실행.bat` | exe 出问题时的备用启动 / fallback launcher / 대체 실행 |
| `创建快捷方式-Shortcut-바로가기.bat/.ps1` | 生成桌面快捷方式 / make desktop shortcut / 바로가기 생성 |
| `使用说明-README-사용설명.txt` | 极简说明，随包分发给用户 / short readme for end users / 최소 설명 |
| `版本-Version-버전.txt` | 本地版本号，自动更新据此比较 / local version / 로컬 버전 |

---

## 三、自动更新 / Auto update / 자동 업데이트

**中文**：启动器每次运行会读取本仓库的 `Releases/latest`。线上版本比本地新时，就把新版 exe 覆盖到本目录并提示"已更新"。所以改了代码只要 Actions 构建出新 release，用户下次双击就自动升级——**不需要手动发新版**。

**English**: On every launch the launcher asks this repo's `Releases/latest`. If the online version is newer it downloads the exe over the local one and shows a toast. Push code → Actions builds a release → users upgrade on next double-click.

**한국어**: 실행할 때마다 `Releases/latest` 를 확인합니다. 온라인 버전이 더 새로우면 exe 를 내려받아 교체합니다. 코드를 푸시하면 Actions 가 릴리스를 만들고 사용자는 다음 더블클릭 때 자동 업그레이드됩니다.

版本号规则 / version rule / 버전 규칙：`1.0.<Actions 运行编号>`，只增不减 / only grows / 증가만 합니다.

---

## 四、想加新词条 / Add translations / 번역 추가

打开 `汉化词典-Dictionary-사전.json`，在 `exact` 里加一行：

```json
"Some English text": "某个中文"
```

保存后重新双击 exe 即可生效。没翻到的短句会记在 `window.__zhCN.missingList()`，方便补充（不影响使用）。

Restart the launcher after editing; nothing else is needed. 편집 후 실행기를 다시 열면 적용됩니다.

---

## 五、自己编译 exe / Build the exe / exe 직접 빌드

```bat
C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe /nologo /target:winexe /optimize ^
  /out:"启动器-Launcher-실행기.exe" /r:System.Windows.Forms.dll /codepage:65001 ^
  "启动器源码-LauncherSource-실행기소스.cs"
```

不需要安装 .NET SDK，Windows 自带的 csc.exe 就够（本仓库的 Actions 也这么编译）。

No SDK install needed — the built-in csc.exe is enough, and CI builds the same way. SDK 설치 필요 없음, CI 도 같은 방식입니다.

> 编辑 `.ps1` 时建议保存为 **UTF-8 with BOM**；即使没有 BOM，启动器 exe 也会把它复制成带 BOM 的临时文件再运行，中文不会乱码。
> Editing tip: the exe already re-saves the script as UTF-8 with BOM, so CJK text never garbles.
> 팁: exe 가 BOM 이 있는 임시 사본을 실행하므로 한글/중국어가 깨지지 않습니다.

---

## 六、原理与边界 / How it works & limits / 원리와 한계

- 给 WebView2 传 `WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS=--remote-debugging-port=…`，用 CDP 的 `Runtime.evaluate` 注入翻译层。
  Pass a debugging port to WebView2, then inject the layer through CDP `Runtime.evaluate`.
  WebView2 에 디버깅 포트를 넘기고 CDP `Runtime.evaluate` 로 레이어를 주입합니다.
- 只替换界面文案，**不读取、不上传**你的聊天内容与代码。
  Only UI strings are replaced; your chats and code are never read or uploaded.
  UI 문구만 바꾸며 대화와 코드는 읽거나 업로드하지 않습니다.
- 应用升级后若个别位置变回英文，补词条即可；界面每 3 秒自愈一次。
  If an app update leaves a few strings in English, add terms; the layer self-heals every 3s.
  앱 업데이트로 일부 문구가 영어로 돌아오면 사전에 추가하세요. 3 초마다 자동 복구됩니다.

---

## 七、许可 / License / 라이선스

MIT，见 [LICENSE](LICENSE)。本项目与 GitHub 官方无关，仅为界面语言辅助工具。

MIT — see [LICENSE](LICENSE). Not affiliated with GitHub; a UI-language helper only.

MIT — [LICENSE](LICENSE) 참고. GitHub 공식 프로젝트가 아닙니다.

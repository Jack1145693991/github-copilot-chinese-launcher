@echo off
chcp 65001 >nul
rem 中文：双击后在桌面创建/修复中文版快捷方式，运行完直接关闭窗口。
rem English: Double-click to create or repair the desktop shortcut, then the window closes.
rem 한국어: 더블클릭하면 바탕 화면 바로가기를 만들거나 복구하고 창이 닫힙니다.
rem 中文：用英文关键词 Shortcut 找脚本，避免批处理里的中文文件名乱码。
rem English: The ASCII keyword "Shortcut" locates the script, so CJK names never break.
rem 한국어: 영문 키워드 "Shortcut" 으로 스크립트를 찾아 한글/중국어 경로 문제를 피합니다.
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "$p = Get-ChildItem -LiteralPath '%~dp0' -Filter '*Shortcut*.ps1' | Select-Object -First 1; if ($p) { & $p.FullName }"
exit /b

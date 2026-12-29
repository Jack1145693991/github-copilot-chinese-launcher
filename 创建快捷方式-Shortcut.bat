@echo off
chcp 65001 >nul
rem 中文：双击后在桌面创建/修复中文版快捷方式，运行完直接关闭窗口。
rem English: Double-click to create or repair the desktop shortcut, then the window closes.
rem 中文：用英文关键词 Shortcut 找脚本，避免批处理里的中文文件名乱码。
rem English: The ASCII keyword "Shortcut" locates the script, so CJK names never break.
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "$p = Get-ChildItem -LiteralPath '%~dp0' -Filter '*Shortcut*.ps1' | Select-Object -First 1; if ($p) { & $p.FullName }"
exit /b

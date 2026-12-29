@echo off
chcp 65001 >nul
rem 中文：备用启动方式，直接调用同目录的启动器 exe，不需要任何环境。
rem English: Fallback launcher - it starts the launcher exe in the same folder.
rem 中文：用通配符取 exe，避免批处理里出现中文文件名导致乱码。
rem English: A wildcard avoids putting CJK file names inside the batch file.
for %%f in ("%~dp0*.exe") do start "" "%%~ff"
exit /b

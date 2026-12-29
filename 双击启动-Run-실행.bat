@echo off
chcp 65001 >nul
rem 中文：备用启动方式，直接调用同目录的启动器 exe，不需要任何环境。
rem English: Fallback launcher - it starts the launcher exe in the same folder.
rem 한국어: 대체 실행 방법으로, 같은 폴더의 실행기 exe 를 바로 시작합니다.
rem 中文：用通配符取 exe，避免批处理里出现中文/韩文文件名导致乱码。
rem English: A wildcard avoids putting CJK file names inside the batch file.
rem 한국어: 와일드카드로 exe 를 찾아 배치 파일 안의 한글/중국어 경로 문제를 피합니다.
for %%f in ("%~dp0*.exe") do start "" "%%~ff"
exit /b

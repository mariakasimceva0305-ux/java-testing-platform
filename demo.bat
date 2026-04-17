@echo off
setlocal EnableDelayedExpansion
title Java Testing Platform - demo
cd /d "%~dp0"

echo Project: %CD%
echo.

if not exist "mvnw.cmd" (
  echo ERROR: mvnw.cmd not found. Open this folder: 05-java-testing-platform
  goto fail
)

if exist "%~dp0tools\jdk-17\bin\java.exe" (
  for %%I in ("%~dp0tools\jdk-17") do set "JAVA_HOME=%%~fI"
  goto have_jdk
)

if defined JAVA_HOME (
  if exist "%JAVA_HOME%\bin\java.exe" goto have_jdk
)

set "JAVA_HOME="
for /d %%J in ("%ProgramFiles%\Microsoft\jdk-*") do if exist "%%J\bin\java.exe" set "JAVA_HOME=%%~fJ"
if "!JAVA_HOME!"=="" for /d %%J in ("%ProgramFiles%\Eclipse Adoptium\jdk-*") do if exist "%%J\bin\java.exe" set "JAVA_HOME=%%~fJ"
if "!JAVA_HOME!"=="" for /d %%J in ("%ProgramFiles%\Java\jdk-*") do if exist "%%J\bin\java.exe" set "JAVA_HOME=%%~fJ"
if "!JAVA_HOME!"=="" for /d %%J in ("%ProgramFiles%\Amazon Corretto\jdk*") do if exist "%%J\bin\java.exe" set "JAVA_HOME=%%~fJ"

if "!JAVA_HOME!"=="" (
  for /f "delims=" %%I in ('where java 2^>nul') do (
    set "_JP=%%~dpI"
    set "_JP=!_JP:~0,-1!"
    for %%K in ("!_JP!\..") do set "JAVA_HOME=%%~fK"
    goto afterwhere
  )
)
:afterwhere

if "!JAVA_HOME!"=="" (
  echo STEP: Downloading JDK 17 into tools\jdk-17 - first run, few minutes, need Internet...
  powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0install-portable-jdk.ps1"
  if errorlevel 1 (
    echo ERROR: JDK download failed. Check Internet and run demo.bat again.
    goto fail
  )
  if exist "%~dp0tools\jdk-17\bin\java.exe" (
    for %%I in ("%~dp0tools\jdk-17") do set "JAVA_HOME=%%~fI"
  )
)

:have_jdk
if "!JAVA_HOME!"=="" (
  if exist "%~dp0tools\jdk-17\bin\java.exe" (
    for %%I in ("%~dp0tools\jdk-17") do set "JAVA_HOME=%%~fI"
  )
)
if "!JAVA_HOME!"=="" (
  echo ERROR: No JDK. Run install-portable-jdk.ps1 or: winget install Microsoft.OpenJDK.17
  goto fail
)

if not exist "!JAVA_HOME!\bin\java.exe" (
  echo ERROR: Bad JAVA_HOME: !JAVA_HOME!
  goto fail
)

echo Using JDK: !JAVA_HOME!
"!JAVA_HOME!\bin\java.exe" -version 2>&1
echo.

echo === Starting demo: server window, then REST calls and Swagger ===
REM JDK path only via inherited JAVA_HOME (no -JavaHome: avoids cmd quoting bugs with spaces)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0record_demo_project_05.ps1"
if errorlevel 1 (
  echo.
  echo ERROR: PowerShell script failed. Read messages above.
  goto fail
)
endlocal
exit /b 0

:fail
echo.
pause
endlocal
exit /b 1

@echo off
setlocal EnableDelayedExpansion
title Java Testing Platform - server
cd /d "%~dp0"

if not exist mvnw.cmd (
  echo ERROR: mvnw.cmd not found.
  pause
  exit /b 1
)

if exist "%~dp0tools\jdk-17\bin\java.exe" (
  for %%I in ("%~dp0tools\jdk-17") do set "JAVA_HOME=%%~fI"
  goto run
)

if defined JAVA_HOME (
  if exist "%JAVA_HOME%\bin\java.exe" goto run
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
    goto run
  )
)

if "!JAVA_HOME!"=="" (
  echo ERROR: No JDK. Run demo.bat once ^(downloads tools\jdk-17^) or: winget install Microsoft.OpenJDK.17
  pause
  exit /b 1
)

:run
echo JAVA_HOME=!JAVA_HOME!
start "" "http://localhost:8081/swagger-ui/index.html"
REM package + fat JAR: spring-boot:run breaks on Windows when the project path contains non-ASCII (e.g. Cyrillic user profile)
call mvnw.cmd -q package -DskipTests
if errorlevel 1 (
  echo ERROR: Maven package failed.
  pause
  exit /b 1
)
"!JAVA_HOME!\bin\java.exe" -jar "%~dp0target\java-testing-platform-1.0.0.jar"
endlocal

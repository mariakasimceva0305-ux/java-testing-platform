# Downloads Eclipse Temurin JDK 17 zip into tools\jdk-17 (no admin).
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$tools = Join-Path $root "tools"
$target = Join-Path $tools "jdk-17"
$javaExe = Join-Path $target "bin\java.exe"

if (Test-Path -LiteralPath $javaExe) {
  Write-Host "JDK already present: $target"
  exit 0
}

New-Item -ItemType Directory -Force -Path $tools | Out-Null
$zip = Join-Path $tools "temurin17-jdk.zip"
$url = "https://api.adoptium.net/v3/binary/latest/17/ga/windows/x64/jdk/hotspot/normal/eclipse?project=jdk"

Write-Host "Downloading JDK 17 (~180 MB)..."
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
Invoke-WebRequest -Uri $url -OutFile $zip -UseBasicParsing

$extract = Join-Path $tools "jdk-extract-new"
if (Test-Path -LiteralPath $extract) { Remove-Item -LiteralPath $extract -Recurse -Force }
Expand-Archive -LiteralPath $zip -DestinationPath $extract -Force

$dir = Get-ChildItem -LiteralPath $extract -Directory | Select-Object -First 1
if (-not $dir) { throw "JDK archive missing root folder." }

if (Test-Path -LiteralPath $target) { Remove-Item -LiteralPath $target -Recurse -Force }
Move-Item -LiteralPath $dir.FullName -Destination $target

Remove-Item -LiteralPath $zip -Force -ErrorAction SilentlyContinue
Remove-Item -LiteralPath $extract -Recurse -Force -ErrorAction SilentlyContinue

& $javaExe -version
Write-Host "Done: $target"

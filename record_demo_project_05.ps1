# Demo: Java Testing Platform (port 8081). Server + REST + Swagger.
param(
  [string]$JavaHome = "",
  [switch]$SkipServerStart
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $root

function Normalize-JdkHome([string]$Raw) {
  if ([string]::IsNullOrWhiteSpace($Raw)) { return $null }
  $p = $Raw.Trim()
  for ($i = 0; $i -lt 3; $i++) {
    if ($p.Length -ge 2 -and $p.StartsWith('"') -and $p.EndsWith('"')) { $p = $p.Substring(1, $p.Length - 2).Trim(); continue }
    if ($p.Length -ge 2 -and $p.StartsWith("'") -and $p.EndsWith("'")) { $p = $p.Substring(1, $p.Length - 2).Trim(); continue }
    break
  }
  $p = $p.TrimEnd('\')
  try {
    return [System.IO.Path]::GetFullPath($p)
  } catch {
    return $p
  }
}

if ($JavaHome -and $JavaHome.Trim() -ne "") {
  $env:JAVA_HOME = Normalize-JdkHome $JavaHome
}

if (-not $env:JAVA_HOME) {
  $candidates = @(
    (Get-ChildItem -Path "${env:ProgramFiles}\Microsoft" -Filter "jdk-*" -Directory -ErrorAction SilentlyContinue | Sort-Object Name -Descending | Select-Object -First 1),
    (Get-ChildItem -Path "${env:ProgramFiles}\Eclipse Adoptium" -Filter "jdk-*" -Directory -ErrorAction SilentlyContinue | Sort-Object Name -Descending | Select-Object -First 1)
  ) | Where-Object { $_ }
  if ($candidates) {
    $env:JAVA_HOME = Normalize-JdkHome $candidates[0].FullName
    Write-Host "JAVA_HOME=$($env:JAVA_HOME)"
  }
}

$env:JAVA_HOME = Normalize-JdkHome $env:JAVA_HOME

if (-not $env:JAVA_HOME) {
  Write-Host "Need JDK 17. Install: winget install Microsoft.OpenJDK.17 or set JAVA_HOME."
  Read-Host "Press Enter to exit"
  exit 1
}

$javaExe = [System.IO.Path]::Combine($env:JAVA_HOME, "bin", "java.exe")
try {
  $javaExe = [System.IO.Path]::GetFullPath($javaExe)
} catch {
  Write-Host "Bad JAVA_HOME path: $($env:JAVA_HOME)"
  Read-Host "Press Enter to exit"
  exit 1
}

if (-not [System.IO.File]::Exists($javaExe)) {
  Write-Host "Missing java.exe: $javaExe"
  Read-Host "Press Enter to exit"
  exit 1
}

function Wait-Health {
  param([int]$MaxSec = 120)
  $deadline = (Get-Date).AddSeconds($MaxSec)
  while ((Get-Date) -lt $deadline) {
    try {
      $r = Invoke-RestMethod -Uri "http://127.0.0.1:8081/health" -TimeoutSec 3
      if ($r.status -eq "ok") { return }
    } catch { }
    Write-Host "Waiting for server (first run may download Maven)..."
    Start-Sleep -Seconds 3
  }
  throw "Server did not respond on /health within $MaxSec s."
}

if (-not $SkipServerStart) {
  $conns = Get-NetTCPConnection -LocalPort 8081 -State Listen -ErrorAction SilentlyContinue
  foreach ($c in $conns) {
    if ($c.OwningProcess) { Stop-Process -Id $c.OwningProcess -Force -ErrorAction SilentlyContinue }
  }
  Start-Sleep -Seconds 1

  $jh = $env:JAVA_HOME
  Write-Host "Server runs in a separate window - keep it open."
  Write-Host "If that window closes at once, run demo.bat again and read the error there."
  $cmdLine = "title Java Testing Platform - server && cd /d `"$root`" && set `"JAVA_HOME=$jh`" && `"$jh\bin\java.exe`" -version && call mvnw.cmd -q package -DskipTests && `"$jh\bin\java.exe`" -jar target\java-testing-platform-1.0.0.jar"
  Start-Process -FilePath "cmd.exe" -ArgumentList @("/k", $cmdLine)
}

Wait-Health
Write-Host "Server is up."

function Invoke-JsonPost {
  param([string]$Uri, [string]$JsonBody)
  # HttpWebRequest + explicit UTF-8 bytes (no temp files, no curl @path: avoids Cyrillic paths / Remove-Item bugs on OneDrive profiles)
  $bytes = [System.Text.Encoding]::UTF8.GetBytes($JsonBody)
  $wr = [System.Net.HttpWebRequest]::Create([Uri]$Uri)
  $wr.Method = "POST"
  $wr.ContentType = "application/json; charset=utf-8"
  $wr.Accept = "application/json"
  $wr.ContentLength = $bytes.Length
  $wr.UserAgent = "JavaTestingPlatformDemo/1"
  $stream = $wr.GetRequestStream()
  $stream.Write($bytes, 0, $bytes.Length)
  $stream.Close()
  try {
    $resp = $wr.GetResponse()
    $sr = New-Object System.IO.StreamReader($resp.GetResponseStream(), [System.Text.Encoding]::UTF8)
    $txt = $sr.ReadToEnd()
    $sr.Close()
    $resp.Close()
    if ([string]::IsNullOrWhiteSpace($txt)) { return $null }
    return ($txt | ConvertFrom-Json)
  } catch [System.Net.WebException] {
    $r = $_.Exception.Response
    if ($null -ne $r) {
      try {
        $es = New-Object System.IO.StreamReader($r.GetResponseStream(), [System.Text.Encoding]::UTF8)
        $body = $es.ReadToEnd()
        Write-Host "Server response ($([int]$r.StatusCode)): $body"
      } catch { }
    }
    throw
  }
}

Write-Host "`n--- GET /health ---"
Invoke-RestMethod "http://127.0.0.1:8081/health" | ConvertTo-Json

Write-Host "`n--- POST /api/v1/users ---"
$userJson = ([pscustomobject]@{ name = "Demo Student"; role = "student" } | ConvertTo-Json -Compress)
$user = Invoke-JsonPost -Uri "http://127.0.0.1:8081/api/v1/users" -JsonBody $userJson
$user | ConvertTo-Json

$uid = [int64]$user.id

Write-Host "`n--- POST /api/v1/tests ---"
$testObj = [pscustomobject]@{
  title       = "Demo quiz"
  description = "Single + text"
  createdBy   = $uid
  questions   = @(
    [pscustomobject]@{ type = "single_choice"; text = "2+2?"; points = 10; correctOption = "4"; correctOptionsCsv = $null; expectedAnswer = $null },
    [pscustomobject]@{ type = "text"; text = "Capital of France"; points = 10; correctOption = $null; correctOptionsCsv = $null; expectedAnswer = "Paris" }
  )
}
$testJson = $testObj | ConvertTo-Json -Depth 12 -Compress
$test = Invoke-JsonPost -Uri "http://127.0.0.1:8081/api/v1/tests" -JsonBody $testJson
$test | ConvertTo-Json -Depth 4

if (-not $test.questions -or @($test.questions).Count -lt 2) {
  throw "Test created but questions[] is empty. Stop server, run: mvnw.cmd package -DskipTests then demo.bat again."
}

$testId = [int64]$test.id
$q1 = [int64]$test.questions[0].id
$q2 = [int64]$test.questions[1].id

Write-Host "`n--- POST start attempt ---"
# Explicit JSON (no ConvertTo-Json) so body is always valid
$startJson = ('{{"studentId":{0}}}' -f $uid)
$startUri = ('http://127.0.0.1:8081/api/v1/tests/{0}/attempts/start' -f $testId)
Write-Host "POST $startUri body=$startJson"
$attempt = Invoke-JsonPost -Uri $startUri -JsonBody $startJson
$attempt | ConvertTo-Json

Write-Host "`n--- POST submit attempt ---"
$submitObj = [pscustomobject]@{
  answers = @(
    [pscustomobject]@{ questionId = $q1; selectedOptionIds = "4"; textAnswer = $null },
    [pscustomobject]@{ questionId = $q2; selectedOptionIds = $null; textAnswer = "paris" }
  )
}
$submitJson = $submitObj | ConvertTo-Json -Depth 12 -Compress
$aid = [int64]$attempt.id
$done = Invoke-JsonPost -Uri "http://127.0.0.1:8081/api/v1/attempts/$aid/submit" -JsonBody $submitJson
$done | ConvertTo-Json -Depth 4

Write-Host "`n--- GET analytics ---"
Invoke-RestMethod "http://127.0.0.1:8081/api/v1/tests/$testId/analytics" | ConvertTo-Json -Depth 5

Write-Host "`nOpening Swagger..."
Start-Process "http://127.0.0.1:8081/swagger-ui/index.html"
Write-Host "Keep the server window open while you use the API."
Read-Host "Press Enter to close this window"

# obsidian-wiki-kit 설치 (Windows, PowerShell 5.1 이상)
#
# 하는 일
#   1. 옵시디언 볼트(위키 폴더) 준비 — 없는 파일만 만든다. 이미 있는 노트는 건드리지 않는다
#   2. /wiki:ask · /wiki:capture · /wiki:lint · /wiki:digest 명령 설치
#   3. 훅 2개 연결 — 세션 시작 안내 + 요청마다 관련 위키 찾기 + 작업 끝에 저장 제안
#   4. 주간 헬스체크 예약 (작업 스케줄러)
#
# 사용법 (보통은 install-windows.cmd 를 더블클릭)
#   powershell -ExecutionPolicy Bypass -File install.ps1
#   powershell -ExecutionPolicy Bypass -File install.ps1 -Vault "$HOME\Obsidian\AI노트" -Day Monday -Hour 9 -Yes
param(
  [string]$Vault = '',
  [ValidateSet('Monday','Tuesday','Wednesday','Thursday','Friday','Saturday','Sunday')][string]$Day = 'Monday',
  [ValidateRange(0,23)][int]$Hour = 9,
  [switch]$Yes,
  [switch]$NoSchedule
)
$ErrorActionPreference = 'Stop'
$Utf8NoBom = New-Object System.Text.UTF8Encoding $false
[Console]::OutputEncoding = $Utf8NoBom

$KitSrc = Join-Path $PSScriptRoot 'kit'
$ClaudeDir = Join-Path $HOME '.claude'
$KitHome = Join-Path $ClaudeDir 'obsidian-wiki'
$CmdDir = Join-Path $ClaudeDir 'commands/wiki'
$Settings = Join-Path $ClaudeDir 'settings.json'
$TaskName = 'obsidian-wiki-kit-weekly-lint'
$Marker = 'obsidian-wiki-kit'
$Stamp = Get-Date -Format 'yyyyMMdd-HHmmss'

function Step([string]$m) { Write-Host "`n▶ $m" -ForegroundColor Cyan }
function Info([string]$m) { Write-Host "  $m" }
function Fail([string]$m) { Write-Host "`n✖ $m" -ForegroundColor Red; exit 1 }
function Ask([string]$q, [string]$def) {
  if ($Yes) { return $def }
  $a = Read-Host "$q [$def]"
  if ([string]::IsNullOrWhiteSpace($a)) { return $def } else { return $a.Trim() }
}
function Read-Utf8([string]$p) { return [IO.File]::ReadAllText($p, $Utf8NoBom) }
function Write-Utf8([string]$p, [string]$s) { [IO.File]::WriteAllText($p, $s, $Utf8NoBom) }
function Slash([string]$p) { return ($p -replace '\\', '/') }

if (-not (Test-Path $KitSrc)) { Fail 'kit 폴더를 찾지 못했습니다. 압축을 푼 폴더 안에서 실행하세요.' }

Write-Host '=============================================='
Write-Host ' obsidian-wiki-kit 설치 (Windows)'
Write-Host '=============================================='

# ── 0. Claude Code 확인 ───────────────────────────
Step 'Claude Code 확인'
$ClaudeBin = $null
$cmd = Get-Command claude -ErrorAction SilentlyContinue
if ($cmd) { $ClaudeBin = $cmd.Source }
foreach ($c in @("$HOME\.local\bin\claude.exe", "$env:APPDATA\npm\claude.cmd")) {
  if (-not $ClaudeBin -and (Test-Path $c)) { $ClaudeBin = $c }
}
if (-not $ClaudeBin) { Fail 'Claude Code(claude 명령)를 찾지 못했습니다. 먼저 설치하세요: https://code.claude.com/docs/ko/setup' }
Info "찾음: $ClaudeBin"

# ── 1. 볼트 준비 ─────────────────────────────────
Step '볼트(위키 폴더) 준비'
if (-not $Vault) { $Vault = Ask '위키로 쓸 옵시디언 볼트 경로' (Join-Path $HOME 'Obsidian/AI노트') }
$Vault = $Vault.TrimEnd('\', '/')
if ($Vault -match 'OneDrive') { Info '⚠ OneDrive 폴더 안입니다. 옵시디언 동기화와 함께 쓰면 파일이 꼬일 수 있으니 동기화는 하나만 쓰세요.' }
foreach ($d in @('wiki/digests', 'raw', 'output')) { New-Item -ItemType Directory -Force -Path (Join-Path $Vault $d) | Out-Null }
$Today = Get-Date -Format 'yyyy-MM-dd'
foreach ($f in Get-ChildItem (Join-Path $KitSrc 'vault-template') -Filter '*.md') {
  $dest = Join-Path $Vault $f.Name
  if (Test-Path -LiteralPath $dest) { Info "있음(그대로 둠): $($f.Name)" }
  else { Write-Utf8 $dest ((Read-Utf8 $f.FullName).Replace('{{TODAY}}', $Today)); Info "만듦: $($f.Name)" }
}

# ── 2. 슬래시 명령 설치 ──────────────────────────
Step '슬래시 명령 설치 (/wiki:ask · capture · lint · digest)'
New-Item -ItemType Directory -Force -Path $CmdDir, $KitHome | Out-Null
$Backup = Join-Path $KitHome "backup-$Stamp"
foreach ($f in Get-ChildItem (Join-Path $KitSrc 'commands/wiki') -Filter '*.md') {
  $dest = Join-Path $CmdDir $f.Name
  $name = $f.BaseName
  if ((Test-Path $dest) -and -not ((Read-Utf8 $dest).Contains($Marker))) {
    $a = Ask "기존 /wiki:$name 명령이 있습니다. 백업하고 바꿀까요? (y/n)" 'y'
    if ($a -notmatch '^(y|yes)$') { Info "건너뜀: $($f.Name)"; continue }
    New-Item -ItemType Directory -Force -Path $Backup | Out-Null
    Copy-Item $dest (Join-Path $Backup $f.Name)
    Info "백업: $Backup\$($f.Name)"
  }
  Write-Utf8 $dest ((Read-Utf8 $f.FullName).Replace('{{VAULT}}', (Slash $Vault)))
  Info "설치: /wiki:$name"
}

# ── 3. 훅 파일 + 설정 ────────────────────────────
Step '훅 연결 (세션 시작 안내 · 관련 위키 찾기 · 저장 제안)'
foreach ($d in @('hooks', 'scheduler', 'logs')) { New-Item -ItemType Directory -Force -Path (Join-Path $KitHome $d) | Out-Null }
Copy-Item (Join-Path $KitSrc 'hooks/*.ps1') (Join-Path $KitHome 'hooks') -Force
Copy-Item (Join-Path $KitSrc 'scheduler/weekly-lint.ps1') (Join-Path $KitHome 'scheduler') -Force
Write-Utf8 (Join-Path $KitHome 'config') "VAULT=$Vault`nCLAUDE_BIN=$ClaudeBin`n"
Info "설정 파일: $KitHome\config"

$settingsObj = New-Object PSObject
if (Test-Path $Settings) {
  Copy-Item $Settings (Join-Path $KitHome "settings.json.bak-$Stamp")
  Info 'settings.json 백업 완료'
  $raw = Read-Utf8 $Settings
  if ($raw.Trim()) {
    try { $settingsObj = $raw | ConvertFrom-Json } catch { Fail "settings.json 형식이 잘못돼 고칠 수 없습니다: $Settings" }
  }
}
function New-HookCmd([string]$script) {
  return 'powershell -NoProfile -ExecutionPolicy Bypass -File "' + (Slash (Join-Path $KitHome "hooks/$script")) + '"'
}
if (-not $settingsObj.PSObject.Properties['hooks']) { $settingsObj | Add-Member -NotePropertyName hooks -NotePropertyValue (New-Object PSObject) }
$targets = [ordered]@{ SessionStart = (New-HookCmd 'session-start.ps1'); UserPromptSubmit = (New-HookCmd 'prompt-submit.ps1') }
foreach ($ev in $targets.Keys) {
  $kept = @()
  if ($settingsObj.hooks.PSObject.Properties[$ev]) {
    $kept = @($settingsObj.hooks.$ev | Where-Object { -not (@($_.hooks) | Where-Object { "$($_.command)" -like '*obsidian-wiki/hooks*' }) })
  }
  $entry = [pscustomobject]@{ hooks = @([pscustomobject]@{ type = 'command'; command = $targets[$ev]; timeout = 15 }) }
  $kept += $entry
  if ($settingsObj.hooks.PSObject.Properties[$ev]) { $settingsObj.hooks.$ev = $kept }
  else { $settingsObj.hooks | Add-Member -NotePropertyName $ev -NotePropertyValue $kept }
}
Write-Utf8 $Settings (($settingsObj | ConvertTo-Json -Depth 32) + "`n")
Info 'settings.json 에 훅 2개 등록'

# ── 4. 주간 헬스체크 예약 ────────────────────────
if (-not $NoSchedule) {
  Step '주간 헬스체크 예약'
  $script = Join-Path $KitHome 'scheduler/weekly-lint.ps1'
  $action = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument ('-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "' + $script + '"')
  $trigger = New-ScheduledTaskTrigger -Weekly -DaysOfWeek $Day -At (Get-Date -Hour $Hour -Minute 0 -Second 0)
  $set = New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries
  try {
    Register-ScheduledTask -TaskName $TaskName -Action $action -Trigger $trigger -Settings $set -Description '옵시디언 위키 주간 헬스체크 (obsidian-wiki-kit)' -Force | Out-Null
    Info "매주 $Day ${Hour}시에 실행 (그 시간에 컴퓨터가 꺼져 있었으면 다음에 켤 때 실행)"
    Info "리포트 위치: $Vault\wiki\digests\lint-날짜.md"
  } catch {
    Info "⚠ 예약 등록 실패: $($_.Exception.Message)"
    Info '  헬스체크는 /wiki:lint 로 직접 돌릴 수 있습니다.'
  }
}

Write-Host ''
Write-Host '=============================================='
Write-Host ' ✅ 설치 완료' -ForegroundColor Green
Write-Host '=============================================='
Write-Host " 볼트:     $Vault"
Write-Host ' 명령:     /wiki:ask  /wiki:capture  /wiki:lint  /wiki:digest'
Write-Host ' 확인:     Claude Code를 새로 열고 /wiki:ask 를 입력해 보세요.'
Write-Host " 옵시디언: 앱에서 '폴더를 볼트로 열기' → 위 볼트 폴더 선택"
Write-Host " 지금 헬스체크 돌려 보기: powershell -ExecutionPolicy Bypass -File `"$KitHome\scheduler\weekly-lint.ps1`""
Write-Host ' 제거:     uninstall-windows.cmd  (볼트의 노트는 지우지 않습니다)'

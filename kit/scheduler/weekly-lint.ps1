# obsidian-wiki-kit — 주간 헬스체크 (Windows 작업 스케줄러가 매주 실행)
# /wiki:lint 와 같은 점검을 Claude Code 헤드리스 모드로 돌려 리포트를 볼트에 저장한다. 읽기 도구만 허용한다.
# 수동 실행: powershell -ExecutionPolicy Bypass -File "$HOME\.claude\obsidian-wiki\scheduler\weekly-lint.ps1"
. (Join-Path (Split-Path $PSScriptRoot -Parent) 'hooks/common.ps1')
$ErrorActionPreference = 'Continue'
$Vault = Get-KitConfig 'VAULT'
$ClaudeBin = Get-KitConfig 'CLAUDE_BIN'
if (-not $ClaudeBin -or -not (Test-Path -LiteralPath $ClaudeBin)) { $ClaudeBin = (Get-Command claude -ErrorAction SilentlyContinue).Source }
$LogDir = Join-Path $KitHome 'logs'
New-Item -ItemType Directory -Force -Path $LogDir | Out-Null
$Log = Join-Path $LogDir 'weekly-lint.log'
function Say([string]$m) { [IO.File]::AppendAllText($Log, ('[{0}] {1}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $m) + "`r`n", $Utf8NoBom) }

if (-not $Vault -or -not (Test-Path -LiteralPath (Join-Path $Vault 'index.md'))) { Say "볼트를 찾지 못함: $Vault"; exit 1 }
if (-not $ClaudeBin) { Say 'claude 명령을 찾지 못함'; exit 1 }

$Today = Get-Date -Format 'yyyy-MM-dd'
$ReportRel = "wiki/digests/lint-$Today.md"
$Report = Join-Path $Vault $ReportRel
New-Item -ItemType Directory -Force -Path (Join-Path $Vault 'wiki/digests') | Out-Null

# 명령 파일 본문(frontmatter 제외)을 그대로 프롬프트로 쓴다
$cmdLines = Read-Utf8Lines (Join-Path $HOME '.claude/commands/wiki/lint.md')
$dash = 0; $body = New-Object System.Collections.Generic.List[string]
foreach ($l in $cmdLines) { if ($dash -lt 2 -and $l -eq '---') { $dash++; continue }; if ($dash -ge 2) { $body.Add($l) } }
$Prompt = ($body -join "`n") + "`n`n(자동 주간 실행이다. 질문하지 말고 리포트 본문만 마크다운으로 출력한다. 마지막의 '고칠까요?' 문장도 그대로 둔다.)"

Say "헬스체크 시작 ($Vault)"
Set-Location -LiteralPath $Vault
# PowerShell 5.1은 따옴표가 든 긴 인자를 깨뜨리므로 프롬프트는 표준입력으로 넘긴다
# 오류 출력은 따로 모아 로그에 UTF-8로 남긴다 (PowerShell 5.1의 2>> 는 로그를 UTF-16으로 섞어 쓴다)
$Result = $Prompt | & $ClaudeBin -p --allowedTools Read Glob Grep --output-format text 2>&1
$rc = $LASTEXITCODE
foreach ($e in @($Result | Where-Object { $_ -is [System.Management.Automation.ErrorRecord] })) { Say ('stderr: ' + $e) }
$Text = (@($Result | Where-Object { $_ -isnot [System.Management.Automation.ErrorRecord] }) | Out-String).Trim()
if ($rc -ne 0 -or -not $Text) { Say "실패 (종료 코드 $rc)"; exit 1 }

$doc = @('---', "title: 주간 헬스체크 $Today", "created: $Today", "updated: $Today", 'domain: general', 'tags: [lint, weekly]', 'sources: ["자동 실행: obsidian-wiki-kit weekly-lint"]', '---', '', "# 주간 헬스체크 $Today", '', $Text) -join "`n"
[IO.File]::WriteAllText($Report, $doc + "`n", $Utf8NoBom)

$Summary = ($Text -split "`n" | Where-Object { $_ -match 'CRITICAL[^0-9]*[0-9]+' } | Select-Object -First 1)
if ($Summary) { $Summary = ($Summary -replace '[*#>`]', '').Trim() } else { $Summary = '요약 줄 없음' }
[IO.File]::WriteAllText((Join-Path $KitHome 'last-lint.txt'), "$Today · $Summary · 리포트: $Report`n", $Utf8NoBom)

$idx = Join-Path $Vault 'index-general.md'
if (-not ((Read-Utf8Lines $idx) -match "lint-$Today")) { [IO.File]::AppendAllText($idx, "- [[lint-$Today]] — 주간 자동 헬스체크 ($Summary)`n", $Utf8NoBom) }
[IO.File]::AppendAllText((Join-Path $Vault 'log.md'), "## [$Today] lint | 주간 자동 헬스체크 — $ReportRel`n", $Utf8NoBom)

try {
  Add-Type -AssemblyName System.Windows.Forms
  $n = New-Object System.Windows.Forms.NotifyIcon
  $n.Icon = [System.Drawing.SystemIcons]::Information
  $n.Visible = $true
  $n.ShowBalloonTip(8000, '옵시디언 위키 주간 헬스체크', $Summary, 'Info')
  Start-Sleep -Seconds 8
  $n.Dispose()
} catch {}
Say "완료: $Report"
exit 0

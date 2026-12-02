# obsidian-wiki-kit 제거 (Windows)
# 이 키트가 넣은 명령·훅·주간 예약만 뺀다. 볼트(노트)와 다른 설정은 지우지 않는다.
$ErrorActionPreference = 'Continue'
$Utf8NoBom = New-Object System.Text.UTF8Encoding $false
[Console]::OutputEncoding = $Utf8NoBom
$ClaudeDir = Join-Path $HOME '.claude'
$KitHome = Join-Path $ClaudeDir 'obsidian-wiki'
$CmdDir = Join-Path $ClaudeDir 'commands/wiki'
$Settings = Join-Path $ClaudeDir 'settings.json'

Write-Host '▶ 주간 예약 해제'
if (Get-Command Unregister-ScheduledTask -ErrorAction SilentlyContinue) {
  Unregister-ScheduledTask -TaskName 'obsidian-wiki-kit-weekly-lint' -Confirm:$false -ErrorAction SilentlyContinue
}

Write-Host '▶ 훅 해제'
if (Test-Path $Settings) {
  Copy-Item $Settings "$Settings.bak-owk-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
  try {
    $s = [IO.File]::ReadAllText($Settings, $Utf8NoBom) | ConvertFrom-Json
    if ($s.PSObject.Properties['hooks']) {
      foreach ($ev in @('SessionStart', 'UserPromptSubmit')) {
        if (-not $s.hooks.PSObject.Properties[$ev]) { continue }
        $kept = @($s.hooks.$ev | Where-Object { -not (@($_.hooks) | Where-Object { "$($_.command)" -like '*obsidian-wiki/hooks*' }) })
        if ($kept.Count -gt 0) { $s.hooks.$ev = $kept } else { $s.hooks.PSObject.Properties.Remove($ev) }
      }
      if (@($s.hooks.PSObject.Properties).Count -eq 0) { $s.PSObject.Properties.Remove('hooks') }
    }
    [IO.File]::WriteAllText($Settings, (($s | ConvertTo-Json -Depth 32) + "`n"), $Utf8NoBom)
  } catch { Write-Host '  settings.json 수정 실패 — 직접 obsidian-wiki/hooks 가 든 항목을 지우세요' }
}

Write-Host '▶ 명령 제거 (이 키트가 설치한 것만)'
foreach ($f in Get-ChildItem $CmdDir -Filter '*.md' -ErrorAction SilentlyContinue) {
  if ([IO.File]::ReadAllText($f.FullName, $Utf8NoBom).Contains('obsidian-wiki-kit')) { Remove-Item $f.FullName; Write-Host "  제거: /wiki:$($f.BaseName)" }
}
if ((Test-Path $CmdDir) -and -not (Get-ChildItem $CmdDir)) { Remove-Item $CmdDir }

Write-Host "▶ 키트 파일 제거 ($KitHome)"
$vault = $null
$conf = Join-Path $KitHome 'config'
if (Test-Path $conf) { $vault = ([IO.File]::ReadAllLines($conf, $Utf8NoBom) | Where-Object { $_ -like 'VAULT=*' } | Select-Object -First 1) -replace '^VAULT=', '' }
foreach ($p in @('hooks', 'scheduler', 'config', 'last-lint.txt')) { Remove-Item (Join-Path $KitHome $p) -Recurse -Force -ErrorAction SilentlyContinue }
Write-Host "  백업·로그는 남겨 두었습니다: $KitHome"
Write-Host ''
Write-Host "✅ 제거 완료. 볼트는 그대로 있습니다: $vault"

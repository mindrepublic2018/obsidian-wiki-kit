# obsidian-wiki-kit — Windows 훅 공통 함수 (PowerShell 5.1 이상)
$ErrorActionPreference = 'SilentlyContinue'
$Utf8NoBom = New-Object System.Text.UTF8Encoding $false
try { [Console]::OutputEncoding = $Utf8NoBom; [Console]::InputEncoding = $Utf8NoBom } catch {}
$OutputEncoding = $Utf8NoBom   # 외부 프로그램(claude)에 파이프로 넘기는 한글이 깨지지 않게
$KitHome = Join-Path $HOME '.claude/obsidian-wiki'

function Get-KitConfig([string]$Key) {
  $conf = Join-Path $KitHome 'config'
  if (-not (Test-Path $conf)) { return $null }
  foreach ($line in [IO.File]::ReadAllLines($conf, $Utf8NoBom)) {
    if ($line.StartsWith("$Key=")) { return $line.Substring($Key.Length + 1) }
  }
  return $null
}

function Read-Utf8Lines([string]$Path) {
  if (-not (Test-Path -LiteralPath $Path)) { return @() }
  return [IO.File]::ReadAllLines($Path, $Utf8NoBom)
}

function Limit-Text([string]$Text, [int]$Max) {
  if ($Text.Length -gt $Max) { return $Text.Substring(0, $Max) + '…' }
  return $Text
}

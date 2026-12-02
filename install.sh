#!/bin/bash
# obsidian-wiki-kit 설치 (macOS)
#
# 하는 일
#   1. 옵시디언 볼트(위키 폴더) 준비 — 없는 파일만 만든다. 이미 있는 노트는 건드리지 않는다
#   2. /wiki:ask · /wiki:capture · /wiki:lint · /wiki:digest 명령 설치
#   3. 훅 2개 연결 — 세션 시작 안내 + 요청마다 관련 위키 찾기 + 작업 끝에 저장 제안
#   4. 주간 헬스체크 예약 (launchd)
#
# 사용법
#   bash install.sh                                      # 묻는 대로 답하며 설치
#   bash install.sh --vault "$HOME/Documents/Obsidian/AI노트" --day mon --hour 9 --yes
#   옵션: --vault <경로> · --day mon|tue|wed|thu|fri|sat|sun · --hour 0-23 · --no-schedule · --yes
set -u

KIT_SRC="$(cd "$(dirname "$0")" && pwd)/kit"
CLAUDE_DIR="$HOME/.claude"
KIT_HOME="$CLAUDE_DIR/obsidian-wiki"
CMD_DIR="$CLAUDE_DIR/commands/wiki"
SETTINGS="$CLAUDE_DIR/settings.json"
PLIST="$HOME/Library/LaunchAgents/com.obsidian-wiki-kit.weekly-lint.plist"
LABEL="com.obsidian-wiki-kit.weekly-lint"
MARKER="obsidian-wiki-kit"

VAULT=""; DAY="mon"; HOUR="9"; ASSUME_YES=0; SCHEDULE=1
while [ $# -gt 0 ]; do
  case "$1" in
    --vault) VAULT="$2"; shift 2 ;;
    --day) DAY="$2"; shift 2 ;;
    --hour) HOUR="$2"; shift 2 ;;
    --yes|-y) ASSUME_YES=1; shift ;;
    --no-schedule) SCHEDULE=0; shift ;;
    -h|--help) sed -n '2,16p' "$0"; exit 0 ;;
    *) echo "알 수 없는 옵션: $1"; exit 1 ;;
  esac
done

info() { printf '  %s\n' "$*"; }
step() { printf '\n▶ %s\n' "$*"; }
fail() { printf '\n✖ %s\n' "$*" >&2; exit 1; }
ask() { # $1 질문 $2 기본값 → REPLY
  if [ "$ASSUME_YES" = 1 ] || [ ! -r /dev/tty ]; then REPLY="$2"; return; fi
  printf '%s [%s]: ' "$1" "$2"; read -r REPLY < /dev/tty; REPLY="${REPLY:-$2}"
}

[ -d "$KIT_SRC" ] || fail "kit 폴더를 찾지 못했습니다. install.sh 를 압축을 푼 폴더 안에서 실행하세요."
[ "$(uname)" = "Darwin" ] || fail "이 스크립트는 macOS용입니다. 윈도우는 install.ps1 을 쓰세요."

echo "=============================================="
echo " obsidian-wiki-kit 설치 (macOS)"
echo "=============================================="

# ── 0. Claude Code 확인 ───────────────────────────
step "Claude Code 확인"
CLAUDE_BIN="$(command -v claude 2>/dev/null || true)"
for c in "$HOME/.local/bin/claude" "$HOME/.claude/local/claude" "/opt/homebrew/bin/claude" "/usr/local/bin/claude"; do
  [ -z "$CLAUDE_BIN" ] && [ -x "$c" ] && CLAUDE_BIN="$c"
done
if [ -z "$CLAUDE_BIN" ]; then
  fail "Claude Code(claude 명령)를 찾지 못했습니다. 먼저 설치하세요: https://code.claude.com/docs/ko/setup"
fi
info "찾음: $CLAUDE_BIN"

# ── 1. 볼트 준비 ─────────────────────────────────
step "볼트(위키 폴더) 준비"
if [ -z "$VAULT" ]; then
  ask "위키로 쓸 옵시디언 볼트 경로" "$HOME/Documents/Obsidian/AI노트"
  VAULT="$REPLY"
fi
VAULT="${VAULT/#\~/$HOME}"
VAULT="${VAULT%/}"
mkdir -p "$VAULT/wiki/digests" "$VAULT/raw" "$VAULT/output" || fail "볼트 폴더를 만들 수 없습니다: $VAULT"
TODAY="$(date +%F)"
for f in "$KIT_SRC"/vault-template/*.md; do
  name="$(basename "$f")"
  if [ -e "$VAULT/$name" ]; then
    info "있음(그대로 둠): $name"
  else
    content="$(cat "$f")"
    printf '%s\n' "${content//\{\{TODAY\}\}/$TODAY}" > "$VAULT/$name"
    info "만듦: $name"
  fi
done
[ -f "$VAULT/index.md" ] || fail "index.md 가 없습니다: $VAULT"

# ── 2. 슬래시 명령 설치 ──────────────────────────
step "슬래시 명령 설치 (/wiki:ask · capture · lint · digest)"
mkdir -p "$CMD_DIR" "$KIT_HOME"
BACKUP="$KIT_HOME/backup-$(date +%Y%m%d-%H%M%S)"
for f in "$KIT_SRC"/commands/wiki/*.md; do
  name="$(basename "$f")"
  dest="$CMD_DIR/$name"
  if [ -e "$dest" ] && ! grep -q "$MARKER" "$dest"; then
    ask "기존 /wiki:${name%.md} 명령이 있습니다. 백업하고 바꿀까요? (y/n)" "y"
    case "$REPLY" in y|Y|yes) ;; *) info "건너뜀: $name"; continue ;; esac
    mkdir -p "$BACKUP" && cp "$dest" "$BACKUP/$name" && info "백업: $BACKUP/$name"
  fi
  content="$(cat "$f")"
  printf '%s\n' "${content//\{\{VAULT\}\}/$VAULT}" > "$dest"
  info "설치: /wiki:${name%.md}"
done

# ── 3. 훅 파일 + 설정 ────────────────────────────
step "훅 연결 (세션 시작 안내 · 관련 위키 찾기 · 저장 제안)"
mkdir -p "$KIT_HOME/hooks" "$KIT_HOME/scheduler" "$KIT_HOME/logs"
cp "$KIT_SRC"/hooks/*.sh "$KIT_HOME/hooks/"
cp "$KIT_SRC"/scheduler/weekly-lint.sh "$KIT_HOME/scheduler/"
chmod +x "$KIT_HOME"/hooks/*.sh "$KIT_HOME"/scheduler/*.sh
cat > "$KIT_HOME/config" <<EOF
VAULT=$VAULT
CLAUDE_BIN=$CLAUDE_BIN
EOF
info "설정 파일: $KIT_HOME/config"

if [ -f "$SETTINGS" ]; then
  cp "$SETTINGS" "$KIT_HOME/settings.json.bak-$(date +%Y%m%d-%H%M%S)"
  info "settings.json 백업 완료"
fi
SETTINGS="$SETTINGS" \
SESSION_CMD="bash \"$KIT_HOME/hooks/session-start.sh\"" \
PROMPT_CMD="bash \"$KIT_HOME/hooks/prompt-submit.sh\"" \
MODE="install" \
osascript -l JavaScript "$KIT_SRC/settings-merge.js" >/dev/null || fail "settings.json 을 고치지 못했습니다. 백업은 $KIT_HOME 에 있습니다."
info "settings.json 에 훅 2개 등록"

# ── 4. 주간 헬스체크 예약 ────────────────────────
if [ "$SCHEDULE" = 1 ]; then
  step "주간 헬스체크 예약"
  case "$DAY" in
    sun) WD=0 ;; mon) WD=1 ;; tue) WD=2 ;; wed) WD=3 ;; thu) WD=4 ;; fri) WD=5 ;; sat) WD=6 ;;
    *) fail "--day 값은 mon~sun 중 하나여야 합니다: $DAY" ;;
  esac
  case "$HOUR" in ''|*[!0-9]*) fail "--hour 는 0~23 숫자여야 합니다: $HOUR" ;; esac
  [ "$HOUR" -le 23 ] || fail "--hour 는 0~23 숫자여야 합니다: $HOUR"
  LPATH="$(dirname "$CLAUDE_BIN"):/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
  mkdir -p "$(dirname "$PLIST")"
  t="$(cat "$KIT_SRC/scheduler/launchd.plist.template")"
  t="${t//\{\{KIT_HOME\}\}/$KIT_HOME}"; t="${t//\{\{WEEKDAY\}\}/$WD}"; t="${t//\{\{HOUR\}\}/$HOUR}"
  t="${t//\{\{PATH\}\}/$LPATH}"; t="${t//\{\{HOME\}\}/$HOME}"
  printf '%s\n' "$t" > "$PLIST"
  plutil -lint "$PLIST" >/dev/null || fail "예약 파일 형식 오류: $PLIST"
  launchctl bootout "gui/$(id -u)/$LABEL" >/dev/null 2>&1 || true
  launchctl bootstrap "gui/$(id -u)" "$PLIST" || fail "예약 등록 실패: $PLIST"
  info "매주 $DAY ${HOUR}시에 실행 (맥이 잠자기 중이었으면 깨어날 때 실행)"
  info "리포트 위치: $VAULT/wiki/digests/lint-날짜.md"
fi

echo
echo "=============================================="
echo " ✅ 설치 완료"
echo "=============================================="
echo " 볼트:     $VAULT"
echo " 명령:     /wiki:ask  /wiki:capture  /wiki:lint  /wiki:digest"
echo " 확인:     Claude Code를 새로 열고 /wiki:ask 를 입력해 보세요."
echo " 옵시디언: 앱에서 '폴더를 볼트로 열기' → 위 볼트 폴더 선택"
echo " 지금 헬스체크 돌려 보기: bash \"$KIT_HOME/scheduler/weekly-lint.sh\""
echo " 제거:     bash uninstall.sh  (볼트의 노트는 지우지 않습니다)"

#!/bin/bash
# obsidian-wiki-kit — 주간 헬스체크 (macOS launchd가 매주 실행)
# /wiki:lint 와 같은 점검을 Claude Code 헤드리스 모드로 돌려 리포트를 볼트에 저장한다. 읽기 도구만 허용한다.
# 수동 실행: bash ~/.claude/obsidian-wiki/scheduler/weekly-lint.sh
KIT_HOME="${OBSIDIAN_WIKI_HOME:-$HOME/.claude/obsidian-wiki}"      # 테스트용으로 바꿀 수 있다
CMD_DIR="${OBSIDIAN_WIKI_CMD_DIR:-$HOME/.claude/commands/wiki}"
CONF="$KIT_HOME/config"
VAULT=$(sed -n 's/^VAULT=//p' "$CONF" 2>/dev/null | head -1)
CLAUDE_BIN=$(sed -n 's/^CLAUDE_BIN=//p' "$CONF" 2>/dev/null | head -1)
[ -x "$CLAUDE_BIN" ] || CLAUDE_BIN=$(command -v claude)
LOG="$KIT_HOME/logs/weekly-lint.log"
mkdir -p "$KIT_HOME/logs"
say() { echo "[$(date '+%F %T')] $*" >> "$LOG"; }

if [ -z "$VAULT" ] || [ ! -f "$VAULT/index.md" ]; then say "볼트를 찾지 못함: $VAULT"; exit 1; fi
if [ -z "$CLAUDE_BIN" ]; then say "claude 명령을 찾지 못함"; exit 1; fi

TODAY=$(date +%F)
REPORT_REL="wiki/digests/lint-$TODAY.md"
REPORT="$VAULT/$REPORT_REL"
mkdir -p "$VAULT/wiki/digests"

# 명령 파일 본문(frontmatter 제외)을 그대로 프롬프트로 쓴다
PROMPT=$(awk 'BEGIN{f=0} /^---$/ && f<2 {f++; next} f>=2' "$CMD_DIR/lint.md")
PROMPT="$PROMPT

(자동 주간 실행이다. 질문하지 말고 리포트 본문만 마크다운으로 출력한다. 마지막의 '고칠까요?' 문장도 그대로 둔다.)"

say "헬스체크 시작 ($VAULT)"
cd "$VAULT" || exit 1
BODY=$("$CLAUDE_BIN" -p "$PROMPT" --allowedTools "Read" "Glob" "Grep" --output-format text < /dev/null 2>>"$LOG")
rc=$?
if [ $rc -ne 0 ] || [ -z "$BODY" ]; then say "실패 (종료 코드 $rc)"; exit 1; fi

{
  echo "---"
  echo "title: 주간 헬스체크 $TODAY"
  echo "created: $TODAY"
  echo "updated: $TODAY"
  echo "domain: general"
  echo "tags: [lint, weekly]"
  echo "sources: [\"자동 실행: obsidian-wiki-kit weekly-lint\"]"
  echo "---"
  echo
  echo "# 주간 헬스체크 $TODAY"
  echo
  echo "$BODY"
} > "$REPORT"

SUMMARY=$(printf '%s\n' "$BODY" | grep -m1 -E 'CRITICAL[^0-9]*[0-9]+' | sed -E 's/[*#>`]//g; s/^ +//')
printf '%s\n' "$TODAY · ${SUMMARY:-요약 줄 없음} · 리포트: $REPORT" > "$KIT_HOME/last-lint.txt"

# 목차·로그에 기록
if ! grep -q "lint-$TODAY" "$VAULT/index-general.md" 2>/dev/null; then
  printf -- '- [[lint-%s]] — 주간 자동 헬스체크 %s\n' "$TODAY" "${SUMMARY:+($SUMMARY)}" >> "$VAULT/index-general.md"
fi
printf '## [%s] lint | 주간 자동 헬스체크 — %s\n' "$TODAY" "$REPORT_REL" >> "$VAULT/log.md"

# 알림 문구는 AppleScript 코드에 끼워 넣지 않고 인자(argv)로 넘긴다 (리포트 내용이 코드로 실행되지 않게)
command -v osascript >/dev/null 2>&1 && osascript \
  -e 'on run argv' -e 'display notification (item 1 of argv) with title "옵시디언 위키 주간 헬스체크"' -e 'end run' \
  -- "${SUMMARY:-리포트 저장됨}" >/dev/null 2>&1
say "완료: $REPORT"
exit 0

#!/bin/bash
# obsidian-wiki-kit 제거 (macOS)
# 이 키트가 넣은 명령·훅·주간 예약만 뺀다. 볼트(노트)와 다른 설정은 지우지 않는다.
set -u
KIT_SRC="$(cd "$(dirname "$0")" && pwd)/kit"
CLAUDE_DIR="$HOME/.claude"
KIT_HOME="$CLAUDE_DIR/obsidian-wiki"
CMD_DIR="$CLAUDE_DIR/commands/wiki"
SETTINGS="$CLAUDE_DIR/settings.json"
PLIST="$HOME/Library/LaunchAgents/com.obsidian-wiki-kit.weekly-lint.plist"
LABEL="com.obsidian-wiki-kit.weekly-lint"

echo "▶ 주간 예약 해제"
launchctl bootout "gui/$(id -u)/$LABEL" >/dev/null 2>&1 || true
rm -f "$PLIST"

echo "▶ 훅 해제"
if [ -f "$SETTINGS" ]; then
  cp "$SETTINGS" "$SETTINGS.bak-owk-$(date +%Y%m%d-%H%M%S)"
  SETTINGS="$SETTINGS" MODE="uninstall" osascript -l JavaScript "$KIT_SRC/settings-merge.js" >/dev/null \
    || echo "  settings.json 수정 실패 — 직접 obsidian-wiki/hooks 가 든 항목을 지우세요"
fi

echo "▶ 명령 제거 (이 키트가 설치한 것만)"
for f in "$CMD_DIR"/*.md; do
  [ -f "$f" ] && grep -q "obsidian-wiki-kit" "$f" && rm -f "$f" && echo "  제거: /wiki:$(basename "$f" .md)"
done
rmdir "$CMD_DIR" 2>/dev/null || true

echo "▶ 키트 파일 제거 ($KIT_HOME)"
VAULT=$(sed -n 's/^VAULT=//p' "$KIT_HOME/config" 2>/dev/null | head -1)
rm -rf "$KIT_HOME/hooks" "$KIT_HOME/scheduler" "$KIT_HOME/config" "$KIT_HOME/last-lint.txt"
echo "  백업·로그는 남겨 두었습니다: $KIT_HOME"

echo
echo "✅ 제거 완료. 볼트는 그대로 있습니다: ${VAULT:-(설정 없음)}"

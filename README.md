# obsidian-wiki-kit

Claude Code와 옵시디언을 묶어서, **AI가 일하기 전에 내 위키부터 보고 일이 끝나면 위키에 저장할지 묻게** 만드는 설치 키트입니다. 맥과 윈도우에서 똑같이 동작합니다.

## 설치하면 생기는 것

| 기능 | 어떻게 동작하나 |
|---|---|
| 1. 일하기 전에 위키 먼저 보기 | Claude Code를 켜면 위키 현황과 작업 규칙이 자동으로 들어갑니다. 요청을 보낼 때마다 위키 목차에서 관련 페이지를 찾아 Claude에게 먼저 보여 줍니다 |
| 2. 슬래시 명령 (직접 실행) | `/wiki:ask` 묻기 · `/wiki:capture` 저장 · `/wiki:lint` 헬스체크 · `/wiki:digest` 기간 요약 |
| 3. 주간 헬스체크 자동 실행 | 매주 정해진 시간에 위키를 점검해 `wiki/digests/lint-날짜.md`로 저장하고 알림을 띄웁니다. 다음에 Claude Code를 켜면 결과를 알려 주고 "고칠까요?"라고 묻습니다 |
| 4. 끝나면 저장 제안 | 작업이 끝났을 때 다시 쓸 만한 내용이 나왔으면 Claude가 답 마지막에 **"이 내용을 옵시디언에 저장할까요? (/wiki:capture)"**라고 묻습니다. 승인해야만 저장합니다 |

## 준비물

- Claude Code 설치·로그인 완료 ([설치 안내](https://code.claude.com/docs/ko/setup))
- 옵시디언 앱 (무료, [obsidian.md](https://obsidian.md))

## 설치

**내려받기:** [Releases](https://github.com/mindrepublic2018/obsidian-wiki-kit/releases/latest)에서 `obsidian-wiki-kit.zip`을 받거나, 이 페이지 위의 초록색 **Code → Download ZIP**을 누릅니다.

### 맥
1. 내려받은 zip의 압축을 풉니다.
2. 터미널에서 그 폴더로 이동해 실행합니다.
   ```bash
   cd ~/Downloads/obsidian-wiki-kit   # 압축을 푼 폴더
   bash install.sh
   ```
   git을 쓴다면: `git clone https://github.com/mindrepublic2018/obsidian-wiki-kit.git && cd obsidian-wiki-kit && bash install.sh`
3. 위키로 쓸 볼트 경로를 묻습니다. 그냥 엔터를 치면 `문서/Obsidian/AI노트`에 만듭니다.

### 윈도우
1. 내려받은 zip의 압축을 풉니다.
2. `install-windows.cmd`를 더블클릭합니다.
3. 위키로 쓸 볼트 경로를 묻습니다. 그냥 엔터를 치면 `C:\Users\<내 이름>\Obsidian\AI노트`에 만듭니다.
   (OneDrive가 켜진 `문서` 폴더는 동기화가 꼬일 수 있어서 기본값에서 뺐습니다)

### 설치가 끝나면
1. 옵시디언에서 **폴더를 볼트로 열기** → 위에서 정한 볼트 폴더를 고릅니다.
2. Claude Code를 **새로 열고** `/wiki:ask`를 입력해 봅니다. 명령이 보이면 성공입니다.
3. 헬스체크를 지금 한 번 돌려 보려면 설치 마지막 화면에 나온 명령을 실행합니다.

## 옵션

맥:
```bash
bash install.sh --vault "$HOME/Documents/Obsidian/AI노트" --day mon --hour 9 --yes
bash install.sh --no-schedule      # 주간 헬스체크 없이 설치
```

윈도우 (PowerShell):
```powershell
powershell -ExecutionPolicy Bypass -File install.ps1 -Vault "$HOME\Obsidian\AI노트" -Day Monday -Hour 9 -Yes
powershell -ExecutionPolicy Bypass -File install.ps1 -NoSchedule
```

볼트 경로나 헬스체크 시간을 바꾸려면 옵션을 바꿔 다시 설치하면 됩니다. 이미 있는 노트는 건드리지 않습니다.

## 설치 위치

| 무엇 | 위치 |
|---|---|
| 슬래시 명령 | `~/.claude/commands/wiki/` |
| 훅·주간 실행 스크립트·설정 | `~/.claude/obsidian-wiki/` |
| 훅 등록 | `~/.claude/settings.json` (설치 전에 자동 백업) |
| 주간 예약 | 맥: `~/Library/LaunchAgents/com.obsidian-wiki-kit.weekly-lint.plist` · 윈도우: 작업 스케줄러 `obsidian-wiki-kit-weekly-lint` |
| 헬스체크 로그 | `~/.claude/obsidian-wiki/logs/weekly-lint.log` |

## 볼트 구조

```
AI노트/
├── AGENTS.md          ← AI가 따르는 운영 규칙 (사람이 고쳐도 됨)
├── index.md           ← 허브: 도메인별 목차로 가는 입구
├── index-ai.md        ← AI 도구·자동화 지식 목차
├── index-work.md      ← 업무·사업 지식 목차
├── index-general.md   ← 그 밖의 것 + 헬스체크 리포트 목록
├── log.md             ← 작업 기록
├── wiki/              ← 지식 페이지 (개념 하나당 하나)
│   └── digests/       ← 주간 헬스체크·다이제스트
├── raw/               ← 원본 자료 (고치지 않음)
└── output/            ← 보고서·제안서 같은 결과물
```

도메인을 늘리려면 `index-<이름>.md`를 다른 목차와 같은 모양으로 만들고 `index.md` 표에 한 줄 추가하면 됩니다.

## 잠시 끄기 · 제거

- 잠시 끄기: 환경 변수 `SKIP_OBSIDIAN_WIKI=1`을 설정하면 훅이 아무것도 하지 않습니다.
- 제거: 맥은 `bash uninstall.sh`, 윈도우는 `uninstall-windows.cmd`를 실행합니다. 이 키트가 넣은 명령·훅·예약만 빼고, **볼트의 노트는 지우지 않습니다.**

## 자주 묻는 것

**이미 쓰고 있는 볼트에 설치해도 되나요?**
됩니다. 없는 파일(`AGENTS.md`, `index.md` 등)만 새로 만들고, 있는 파일은 그대로 둡니다. 다만 관련 페이지 찾기는 `index-*.md` 목차에 `- [[페이지]] — 설명` 형식으로 적힌 줄을 찾기 때문에, 처음엔 `/wiki:capture`로 몇 개 저장해 두어야 효과가 납니다.

**주간 헬스체크가 위키를 고치나요?**
안 고칩니다. 읽기 도구만 허용해서 점검하고 리포트만 씁니다. 고치는 건 다음 세션에서 "고칠까요?"에 답했을 때만 합니다.

**컴퓨터가 꺼져 있으면 헬스체크는요?**
맥은 잠자기 중이었으면 깨어날 때 실행합니다(완전히 꺼져 있었으면 그 주는 건너뜀). 윈도우는 다음에 켤 때 실행합니다.

**헬스체크에 비용이 드나요?**
Claude Code 로그인 계정으로 한 번 실행하는 것과 같습니다. 구독 사용량이나 API 사용량에서 차감됩니다.

**이미 `/wiki:*` 명령이 있으면요?**
설치할 때 묻고, 바꾸기 전에 `~/.claude/obsidian-wiki/backup-날짜/`에 백업합니다.

## 참고

- 방식 출처: Andrej Karpathy, [LLM Wiki](https://gist.github.com/karpathy/442a6bf555914893e9891c11519de94f)
- 비슷한 공개 프로젝트: [claude-obsidian](https://github.com/AgriciDaniel/claude-obsidian) (영어, 기능 더 많음), [obsidian-wiki](https://github.com/ar9av/obsidian-wiki). 이 키트는 한국어 사용자·초보자용으로 기능을 4가지로 줄이고 주간 자동 점검을 넣은 버전입니다.

## 라이선스

MIT

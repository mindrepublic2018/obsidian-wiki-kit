---
description: 옵시디언 위키 헬스체크 — 끊긴 링크·고아 페이지·frontmatter·목차 불일치 (읽기만)
allowed-tools: ["Read", "Glob", "Grep"]
---
<!-- obsidian-wiki-kit -->

# /wiki:lint — 위키 헬스체크

볼트 경로(VAULT): `{{VAULT}}`

## 절차 (읽기만 한다 — 고치는 건 승인 후)
`VAULT/wiki/`, `VAULT/index.md`, `VAULT/index-*.md`, `VAULT/log.md`, `VAULT/AGENTS.md`를 보고 아래를 점검한다.

1. **끊긴 링크** — `[[X]]` 중 볼트에 `X.md`가 없는 것. 코드블록·백틱 안의 `[[…]]`, `[[AGENTS]]`·`[[index]]`·`[[index-*]]`·`[[log]]`는 제외한다.
2. **고아 페이지** — 어떤 페이지에서도 링크되지 않고 목차(`index-*.md`)에도 없는 `wiki/` 페이지. (`wiki/digests/`는 제외)
3. **frontmatter** — title·created·updated·domain·tags·sources 중 빠진 것, domain이 허브 도메인 표에 없는 값.
4. **목차 불일치** — `wiki/`에 있는데 목차에 없는 페이지와 그 반대, 페이지 domain과 다른 목차에 적힌 항목, 허브 편수가 목차의 실제 `- [[` 줄 수와 다른 것, `###` 칸 밖에 놓인 항목.
5. **편도 링크** — A→B 링크는 있는데 B→A가 없는 것 (개수 + 예시 5개).
6. **저연결 페이지** — 다른 위키 페이지로 가는 링크가 5개 미만인 페이지.
7. **오래된 페이지** — `updated:`가 180일 넘게 지난 페이지, 같은 개념에 서로 다른 사실이 적힌 곳.
8. **과대 페이지** — 800줄 넘는 페이지.
9. **출처 없음** — `sources:`가 비어 있는 페이지.

## 출력
심각도별로 묶어 보고한다. 각 항목에 파일 경로를 적는다.
- **CRITICAL**: 끊긴 링크 · frontmatter 누락 · 출처 없음
- **WARN**: 고아 · 목차 불일치 · 편도 링크 · 저연결 · 과대 페이지
- **INFO**: 오래된 페이지 · 서로 다른 사실

맨 위에 한 줄 요약(`CRITICAL n · WARN n · INFO n`)을 쓴다.
**자동으로 고치지 않는다** — 마지막에 "이 항목들을 고칠까요?"로 끝낸다.

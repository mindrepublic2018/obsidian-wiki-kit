---
description: 옵시디언 위키 기간 요약 — 새로 쌓인 것·남은 것·다음 저장 후보
allowed-tools: ["Read", "Glob", "Grep", "Write", "Edit"]
---
<!-- obsidian-wiki-kit -->

# /wiki:digest — 기간 요약

볼트 경로(VAULT): `{{VAULT}}`

## 입력
`$ARGUMENTS` — 기간(`주`, `월`, `2026-06` 등). 비었으면 최근 1주.

## 절차
1. `VAULT/log.md`에서 그 기간의 capture·lint 기록을 추린다.
2. 그 기간에 만들어지거나 고쳐진 `VAULT/wiki/` 페이지를 frontmatter `updated:`로 찾는다.
3. 도메인별로 **새로 쌓인 것 / 아직 남은 것 / 다음에 저장할 후보**를 한국어로 정리한다.
4. 결과를 `VAULT/wiki/digests/digest-YYYY-MM-DD.md`로 저장한다 (frontmatter: title, created, updated, domain: general, tags: [digest], sources: [log.md]).
5. `VAULT/index-general.md`의 `### 다이제스트·점검 리포트` 칸에 `- [[digest-YYYY-MM-DD]] — 한 줄`을 넣고, `VAULT/log.md` 끝에 `## [YYYY-MM-DD] digest | <기간>`을 덧붙인다.

## 출력
요약 본문을 대화에 보여 주고 저장 경로를 알린다.

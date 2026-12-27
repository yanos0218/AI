# claude-config 진행 보드 (PROGRESS)

> "지금 어디까지 됐고, 다음에 뭘 할지"를 이 문서 하나로 추적함. kolo_pwa `docs/PROGRESS.md`와 같은 역할.
>
> **역할 분리**
>
> - 이 문서 = **자산 단계의 뜻 + 보류·기각**. 할 일·완료 이력은 Issues
> - [HANDOFF.md](HANDOFF.md) = **새 세션이 처음 읽는 입구** (목적, 지금 상태, 문서 지도, 핵심 원칙)
> - [decisions.md](decisions.md) = **굳어진 결정 사항** (주제별)
> - [README.md](../README.md) = **무엇이 왜 이렇게 만들어졌는지** (구조, 설치, 검토표)
> - git log = 완료된 변경 이력
>
> **업데이트 규칙**: 단계 정의나 보류·기각이 바뀔 때만 고침. 새 할 일은 `gh issue create --label task`로. 기기별 설치 버전은 적지 않음([Issue #375](https://github.com/yanos0218/AI/issues/375)).
>
> **크기 규칙 ([Issue #49](https://github.com/yanos0218/AI/issues/49), 2026-09-08; 범위 조정 [Issue #11](https://github.com/yanos0218/AI/issues/11) 2026-09-12)**: 이 파일은 **§0 자산 단계 정의와 §5 보류·기각**만 담음. 할 일·발견한 문제·완료 이력은 전부 GitHub Issue로 관리함(라벨 `task`/`bug`, open/closed로 진행 상태 구분).

---

## 0. 자산 단계

모든 자산(지침·스킬·훅·설정)은 아래 네 단계 중 하나에 있음. 단계는 **앞으로만** 감. 뒤로 가야 하면(기본에서 문제 발견) 기본 영역은 그대로 두고 수정안을 `drafts/`에 만들어 다시 검증함.

| 단계 | 뜻 | 있는 곳 |
| --- | --- | --- |
| 계획 | 하기로 했지만 파일이 없음 | GitHub Issue(`task` 라벨)만 |
| 초안 | 파일은 있지만 시험 전 | `drafts/` |
| 검증 | 시험 진행 중, 결과는 해당 이슈 댓글에 | `drafts/` |
| 기본 | 시험 통과 + 사용자 반영 요청 → 승격 커밋 | `base/` |

"기본"이 되면 끝이 아니라 **배포**와 **관리**([Issue #42](https://github.com/yanos0218/AI/issues/42) 정기 점검 대상)가 따라옴. 자산의 단계는 파일이 있는 폴더로, 시험·승격 이력과 남은 확인은 이슈로 봄. 설치 버전은 각 기기의 `~/.claude/.claude-config-version`이 원본이고 낡으면 세션 시작 때 알림.

## 1. 완료

완료 이력은 GitHub Issues에 있음(closed, `task`/`bug` 라벨).

- 조회: `gh issue list --state closed --label task`
- 46건은 2026-09-12에 이관, 그 뒤로는 이슈가 닫히는 시점이 곧 완료 시점임

## 2. 할 일 — 개발·설정

할 일은 GitHub Issues로 관리함([Issue #11](https://github.com/yanos0218/AI/issues/11), 2026-09-12). `gh issue list --state open --label task`로 확인. 작업 중 발견한 문제는 `bug` 라벨.

## 3. 할 일 — 배포·운영·비개발

§2와 같은 곳(Issues)에서 관리함.

## 4. 결정 사항 (다시 묻지 말 것)

[decisions.md](decisions.md)가 원본. 여기서는 중복하지 않음.

## 5. 보류·기각

- 에이전트 팀, 샌드박스(Windows 미지원), LSP 플러그인
  - [review-vs-official.md](review-vs-official.md) 검토표 "보류" 참고
- Code Review(관리형 PR 자동 리뷰)
  - Team/Enterprise 전용. 개인은 로컬 `/code-review`로 대체
- Claude Code GitHub Actions(`@claude` 멘션)
  - `gh pr list`가 이 저장소에서 0건, PR 위에서 도는 기능이라 지금 켜도 쓸 자리가 없음.
  - PR 습관이 생기기 전엔 재검토 안 함([Issue #61](https://github.com/yanos0218/AI/issues/61), 2026-09-13)
- 설계 도우미 에이전트 `architect`([Issue #153](https://github.com/yanos0218/AI/issues/153), [Issue #145](https://github.com/yanos0218/AI/issues/145), 2026-10-21 기각)
  - 새 세션 시험(2026-09-29, 메인 Sonnet)에서 메인 토큰 절약 없음(194k 대 190k), 비용 약 2배
  - 하나로 이어진 작업은 메인 모델 단독이 유리하다는 공식 비용 문서와 위임 1회 평균 약 370만 토큰이라는 30일 실측이 근거
  - 재시험(메인 Opus, 큰 설계)은 Opus 세션 2회 이상이 필요해 한도 부담이 크고 결론을 바꿀 가능성이 낮아 하지 않음
  - 설계 틀은 전역 지침 §8, 빠진 항목 훑기는 §2에 이미 반영됨

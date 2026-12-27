# 인수인계 — claude-config

새 세션·새 기기에서 이 파일 하나로 이어서 작업하기 위한 문서. 갱신은 세션 끝에 한 번.

## 목적 (변하지 않음)

Claude를 개인용으로 원활하고 효율적으로 쓰기 위한 설정 원본 저장소. 개발자가 아닌 사용자가 여러 스택의 프로젝트를 오가며 Claude에게 (1) 매번 같은 배경을 다시 설명하지 않고, (2) 멋대로 진행하거나 너무 자주 묻지 않게 하고, (3) 검증 없이 "됐다"는 말을 못 하게 하고, (4) 결론만 짧게 듣도록 만듦. 저장소별 규칙은 각 저장소에 두고 여기서는 **참조만** 함.

## 지금 (2026-12-26) · 마지막 월 점검 2026-12-26(닫힌 [#363](https://github.com/yanos0218/AI/issues/363))

- 최신 릴리즈는 v0.19.0(2026-12-26), 이후 변경은 [CHANGELOG.md](../CHANGELOG.md) `[Unreleased]`. 기기별 설치 버전은 [PROGRESS.md §0](PROGRESS.md#0-자산-현황--단계와-배포-상태)이 원본.
- 화면·기기 미검증 모음 이슈는 2026-12-26에 모두 닫음(닫힌 [#290](https://github.com/yanos0218/AI/issues/290)·닫힌 [#293](https://github.com/yanos0218/AI/issues/293), 한계는 각 마지막 댓글). 이 PC의 WSL2 `claudetest`(2.1.332 고정)로 대화형 시험 가능(닫힌 [#361](https://github.com/yanos0218/AI/issues/361)).
- **auto 모드는 `.env`가 읽히고 훅 없이는 `git commit`·삭제도 안 막힘**. [#347](https://github.com/yanos0218/AI/issues/347) 훅은 2026-12-26 기본 영역 승격함, 확인 창 빈도를 지켜봄.
- 훅 초안 [#355](https://github.com/yanos0218/AI/issues/355) 훅은 `.claude/settings.local.json`에 임시 등록 중(승격 전 지움), [#366](https://github.com/yanos0218/AI/issues/366) 훅은 저장소 전용 반영함, [#356](https://github.com/yanos0218/AI/issues/356)은 기본 영역 승격함(2026-12-26). [#354](https://github.com/yanos0218/AI/issues/354)는 2026-12-27 `self-audit`까지 마침, 새 후보 이슈 : [#371](https://github.com/yanos0218/AI/issues/371) , [#372](https://github.com/yanos0218/AI/issues/372) , [#373](https://github.com/yanos0218/AI/issues/373) , [#374](https://github.com/yanos0218/AI/issues/374) . 전역 지침 문구 후보 [#371](https://github.com/yanos0218/AI/issues/371)·[#372](https://github.com/yanos0218/AI/issues/372) 건은 2026-12-27 기본 영역에 반영함, 준수 여부는 다음 감사에서 확인.
- 다음 세션 첫 행동은 `gh issue list --state open`으로 확인, 새 달 첫 세션이면 월 점검 제안([monthly-check.md](monthly-check.md)).

## 문서 지도 (작업 종류 → 읽을 문서)

| 작업 | 읽을 문서 |
| --- | --- |
| 기본 영역(`base/`) 수정·승격 | [decisions.md](decisions.md) "영역·승격·릴리즈", [drafts/README.md](../drafts/README.md) |
| 훅·검사 만들기·고치기 | [operating-flow.md](operating-flow.md) "훅이 도는 시점", [testing.md](testing.md), [decisions.md](decisions.md) "강제 수단" |
| 스킬 만들기 | [skill-development.md](skill-development.md) |
| 이슈 작성·조사 기록 | [issue-format.md](issue-format.md), [research.md](research.md) |
| 릴리즈 컷·버전 | [versioning.md](versioning.md), `dev-release` 스킬 |
| 기기 설치·갱신·웹 | [install.md](install.md), [PROGRESS.md §0](PROGRESS.md#0-자산-현황--단계와-배포-상태) |
| 모델·effort, 기기 간 반응 차이, 운영체제별 차이 | [models.md](models.md), [os-differences.md](os-differences.md), `tools/fingerprint.sh` |
| 검사·시험 방법 | [testing.md](testing.md), [Sandbox](../tests/sandbox/README.md) |
| 월 점검 | [monthly-check.md](monthly-check.md) |
| GitHub 사용·다른 저장소 표준 | [github.md](github.md), [repo-standard.md](repo-standard.md) |
| 전체 구조·설정 이력·외부 도구 | [operating-flow.md](operating-flow.md), [config-lifecycle.md](config-lifecycle.md), [tool-catalog.md](tool-catalog.md) |

## 핵심 원칙 (전체 결정은 [decisions.md](decisions.md), 기각은 [PROGRESS.md §5](PROGRESS.md#5-보류기각))

- 기본 영역은 사용자가 반영을 요청할 때만 수정, 승격과 릴리즈 컷은 별개.
- 강제가 필요한 규칙은 문장이 아니라 훅·CI로, 같은 지적이 2회 이상이면 기계 검사로.
- 다른 저장소의 일은 이 저장소에 두지 않음, 조사 기록은 Issue `research` 라벨.
- `.md`는 음슴체·목록 줄바꿈 규칙, 저장 때 훅이 검사함.

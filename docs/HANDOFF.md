# 인수인계 — claude-config

새 세션·새 기기에서 이 파일 하나로 이어서 작업하기 위한 문서(저장소 `CLAUDE.md`가 자동으로 불러옴). 갱신은 세션 끝에 한 번.

## 목적 (변하지 않음)

Claude를 개인용으로 원활하고 효율적으로 쓰기 위한 설정 원본 저장소. 개발자가 아닌 사용자가 여러 스택의 프로젝트를 오가며 Claude에게 (1) 매번 같은 배경을 다시 설명하지 않고, (2) 멋대로 진행하거나 너무 자주 묻지 않게 하고, (3) 검증 없이 "됐다"는 말을 못 하게 하고, (4) 결론만 짧게 듣도록 만듦. 저장소별 규칙은 각 저장소에 두고 여기서는 **참조만** 함.

## 지금 (2026-12-25) · 마지막 월 점검 2026-11-28([#281](https://github.com/yanos0218/AI/issues/281))

- 최신 릴리즈는 v0.18.8(2026-12-22), 이후 변경은 [CHANGELOG.md](../CHANGELOG.md) `[Unreleased]`. 기기별 설치 버전은 [PROGRESS.md §0](PROGRESS.md#0-자산-현황--단계와-배포-상태)이 원본.
- 남은 미검증은 Windows [#290](https://github.com/yanos0218/AI/issues/290)·Linux·WSL [#292](https://github.com/yanos0218/AI/issues/292)·사용자 화면 [#293](https://github.com/yanos0218/AI/issues/293)의 본문 표. 이 PC의 WSL2 `AlmaLinux-8` 계정 `claudetest`(2.1.332 고정)로 대화형 시험 가능, [#361](https://github.com/yanos0218/AI/issues/361).
- 기본 모델 Sonnet 5.6 반영·push 끝, [#357](https://github.com/yanos0218/AI/issues/357)은 Windows·WSL2 확인 끝, 나머지는 Backlog.
- **auto 모드는 `.env`가 읽히고 훅 없이는 `git commit`·삭제도 안 막힘**. [#347](https://github.com/yanos0218/AI/issues/347) 훅 초안은 `cat .en*`·`grep -r` 우회까지 보강(시험 51건·CI 통과), 승격은 사용자 요청 때.
- 대기: [#354](https://github.com/yanos0218/AI/issues/354)는 새 세션 3회째 시험 뒤 닫음. 훅 초안 [#355](https://github.com/yanos0218/AI/issues/355)(승격 보류)·[#356](https://github.com/yanos0218/AI/issues/356)은 `.claude/settings.local.json`에 임시 등록 중(#355 항목은 이 PC도, 시험 뒤 지움). `live-status` 자동 종료는 Mac·Linux가 `config-update` 필요. 그 밖 초안은 PROGRESS §0, [#222](https://github.com/yanos0218/AI/issues/222), 보류 [#216](https://github.com/yanos0218/AI/issues/216)·[#5](https://github.com/yanos0218/AI/issues/5)·#7·#8.
- 다음 세션 첫 행동은 `gh issue list --state open`으로 확인(최신 댓글이 더 정확), 새 달 첫 세션이면 월 점검 제안([monthly-check.md](monthly-check.md)).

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

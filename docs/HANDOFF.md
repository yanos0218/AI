# 인수인계 — claude-config

새 세션·새 기기에서 이 파일 하나로 이어서 작업하기 위한 문서(저장소 `CLAUDE.md`가 자동으로 불러옴). 관련 `.md`를 다시 조사하지 않도록 아래 "문서 지도"가 읽을 곳을 알려줌. 갱신은 세션 끝에 한 번.

## 목적 (변하지 않음)

Claude를 개인용으로 원활하고 효율적으로 쓰기 위한 설정 원본 저장소. 개발자가 아닌 사용자가 여러 스택의 프로젝트를 오가며 Claude에게 (1) 매번 같은 배경을 다시 설명하지 않고, (2) 멋대로 진행하거나 너무 자주 묻지 않게 하고, (3) 검증 없이 "됐다"는 말을 못 하게 하고, (4) 결론만 짧게 듣도록 만듦. 저장소별 규칙은 각 저장소에 두고 여기서는 **참조만** 함.

## 지금 (2026-12-19) · 마지막 월 점검 2026-11-28([#281](https://github.com/yanos0218/AI/issues/281), 12월분 앞당김, 7·8번은 생략)

- 최신 릴리즈는 v0.18.6(2026-11-30), 이후 변경은 [CHANGELOG.md](../CHANGELOG.md) `[Unreleased]`에 쌓임. 기기별 설치 버전과 갱신 상태는 [PROGRESS.md §0](PROGRESS.md#0-자산-현황--단계와-배포-상태)이 원본(여기엔 적지 않음).
- 남은 미검증은 Windows [#290](https://github.com/yanos0218/AI/issues/290)·Linux·WSL [#292](https://github.com/yanos0218/AI/issues/292)·사용자 화면 [#293](https://github.com/yanos0218/AI/issues/293)의 본문 표. 사용자 mod 차단은 Mac mini와 Windows 개발 PC에 적용, 다른 기기는 [install.md](install.md) "사용자 mod 차단"을 따름.
- 웹(Claude.ai)은 `bash tools/pack.sh`가 만드는 합본 `dist/claude-md-web.md`(조사 규칙 요약·전역 지침·분리 파일 부록)를 Project instructions에 붙여 씀. 새 주제 4건 시험에서 조사 규칙이 적용됨(요약이 원인인지는 못 가름, 근거는 PROGRESS §0 웹 행의 이슈).
- 대기: 검증 대기 [#317](https://github.com/yanos0218/AI/issues/317)·[#318](https://github.com/yanos0218/AI/issues/318), 기본 영역 버그 [#322](https://github.com/yanos0218/AI/issues/322)~[#324](https://github.com/yanos0218/AI/issues/324)·제안 [#325](https://github.com/yanos0218/AI/issues/325), 효과 확인 [#222](https://github.com/yanos0218/AI/issues/222), 후보·보류 [#216](https://github.com/yanos0218/AI/issues/216)·[#5](https://github.com/yanos0218/AI/issues/5)·#7·#8.
- 다음 세션 첫 행동은 `gh issue list --state open`으로 최신 상태 확인(이 요약보다 이슈 최신 댓글이 정확), 새 달 첫 세션이면 월 점검 제안([monthly-check.md](monthly-check.md)).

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
| 검사·시험 방법 | [testing.md](testing.md) |
| 월 점검 | [monthly-check.md](monthly-check.md) |
| GitHub 사용·다른 저장소 표준 | [github.md](github.md), [repo-standard.md](repo-standard.md) |
| 전체 구조·설정 이력·외부 도구 | [operating-flow.md](operating-flow.md), [config-lifecycle.md](config-lifecycle.md), [tool-catalog.md](tool-catalog.md) |

## 핵심 원칙 (전체 결정은 [decisions.md](decisions.md), 기각은 [PROGRESS.md §5](PROGRESS.md#5-보류기각))

- 기본 영역은 사용자가 반영을 요청할 때만 수정, 승격과 릴리즈 컷은 별개.
- 강제가 필요한 규칙은 문장이 아니라 훅·CI로, 같은 지적이 2회 이상이면 기계 검사로.
- 다른 저장소의 일은 이 저장소에 두지 않음, 조사 기록은 Issue `research` 라벨.
- `.md`는 음슴체·목록 줄바꿈 규칙, 저장 때 훅이 검사함.

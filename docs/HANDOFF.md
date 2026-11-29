# 인수인계 — claude-config

새 세션·새 기기에서 이 파일 하나로 이어서 작업하기 위한 문서(저장소 `CLAUDE.md`가 자동으로 불러옴). 관련 `.md`를 다시 조사하지 않도록 아래 "문서 지도"가 읽을 곳을 알려줌. 갱신은 세션 끝에 한 번.

## 목적 (변하지 않음)

Claude를 개인용으로 원활하고 효율적으로 쓰기 위한 설정 원본 저장소. 개발자가 아닌 사용자가 여러 스택의 프로젝트를 오가며 Claude에게 (1) 매번 같은 배경을 다시 설명하지 않고, (2) 멋대로 진행하거나 너무 자주 묻지 않게 하고, (3) 검증 없이 "됐다"는 말을 못 하게 하고, (4) 결론만 짧게 듣도록 만듦. 저장소별 규칙은 각 저장소에 두고 여기서는 **참조만** 함.

## 지금 (2026-11-29) · 마지막 월 점검 2026-11-28([#281](https://github.com/yanos0218/AI/issues/281), 12월분 앞당김, 7·8번은 생략)

- 최신 릴리즈는 v0.18.5(2026-11-07, 훅 수정 `git-guardrails` 옵션·인자·낱말 경계 판정 [#268](https://github.com/yanos0218/AI/issues/268)·[#269](https://github.com/yanos0218/AI/issues/269)·[#277](https://github.com/yanos0218/AI/issues/277)과 형식 검사 훅 [#270](https://github.com/yanos0218/AI/issues/270), 모두 닫음), 컷 이력은 [CHANGELOG.md](../CHANGELOG.md)와 GitHub Release, 컷 이후 변경은 `[Unreleased]`에 쌓임. 기기별 설치 버전은 [PROGRESS.md §0](PROGRESS.md#0-자산-현황--단계와-배포-상태)이 원본(여기엔 적지 않음).
- 2026-11-28 완료 내용은 닫힌 [#281](https://github.com/yanos0218/AI/issues/281) 댓글과 [CHANGELOG.md](../CHANGELOG.md) 참고. 사용자 mod의 `git-guardrails` 확인 우회는 이 Mac의 관리 설정으로 막음([#286](https://github.com/yanos0218/AI/issues/286)), 다른 기기는 [install.md](install.md) "사용자 mod 차단"을 따로 적용. Mac 미검증 확인은 닫힌 [#294](https://github.com/yanos0218/AI/issues/294) 댓글 참고, 남은 미검증은 Windows [#290](https://github.com/yanos0218/AI/issues/290)·Linux·WSL [#292](https://github.com/yanos0218/AI/issues/292)·사용자 화면 [#293](https://github.com/yanos0218/AI/issues/293)(2026-11-29 Windows·Mac VS Code 확인, 남은 항목은 본문 참고). PDF 변환은 2026-11-29 한글 2단 순서·표 질문 직접 읽기·읽기 차단 환경 출력 폴더까지 수정·설치함([#299](https://github.com/yanos0218/AI/issues/299) 닫음), [#298](https://github.com/yanos0218/AI/issues/298)은 좌우 줄 섞임을 한계로 두고 닫음, 스캔본 오판 [#300](https://github.com/yanos0218/AI/issues/300)도 같은 날 수정·설치해 닫음. Windows(2026-11-29 설치)에서 PDF 변환·판정·출력 폴더는 통과, 표 값 질문은 poppler가 없어 실패해 같은 날 수정·설치함([#302](https://github.com/yanos0218/AI/issues/302), Windows 남은 확인은 [#290](https://github.com/yanos0218/AI/issues/290)), 같은 날 훅의 `python` 별칭 선택 문제도 수정·설치함([#303](https://github.com/yanos0218/AI/issues/303)). 깨끗한 Windows에서 설치 중 차단([#258](https://github.com/yanos0218/AI/issues/258))·낡음 알림·`config-update` 터미널 안내를 2026-11-29 확인했고, Python이 없을 때 형식 검사가 알림 없이 빠지던 문제([#305](https://github.com/yanos0218/AI/issues/305))는 `main`에 반영함(설치는 기기별 갱신 필요). 설치 1단계의 권한 규칙 누락([#304](https://github.com/yanos0218/AI/issues/304))도 `main`에서 수정함(임시 폴더 시험). 문서 낡음 훅의 `cd` 뒤 경고 누락([#291](https://github.com/yanos0218/AI/issues/291))은 이 Mac에서 수정·설치함. Linux(RHEL 계열)는 2026-11-29 설치를 갱신하고 Python 3.6 시험과 일부 미검증을 확인함([#292](https://github.com/yanos0218/AI/issues/292) 댓글). 확인 중 찾은 한글 경로 검사 누락([#306](https://github.com/yanos0218/AI/issues/306))과 root 홈 설정 미기록([#307](https://github.com/yanos0218/AI/issues/307))은 수정해 Linux에 설치함, 다른 기기는 갱신 필요. Windows 개발 PC는 2026-11-29 `config-update`로 갱신해 [#305](https://github.com/yanos0218/AI/issues/305)~[#307](https://github.com/yanos0218/AI/issues/307)까지 반영함(새 대화형 세션 동작은 미검증). 읽기 차단·거부 규칙의 `manual` 모드 시험은 닫힌 [#288](https://github.com/yanos0218/AI/issues/288)·[#296](https://github.com/yanos0218/AI/issues/296) 댓글 참고.
- 대기: 웹(Claude.ai) 시험은 사용자 몫([#243](https://github.com/yanos0218/AI/issues/243) 최신 댓글에 절차), 효과 확인 [#223](https://github.com/yanos0218/AI/issues/223)·[#222](https://github.com/yanos0218/AI/issues/222)(사전 검토 문구는 2026-11-28 반영, 재요청 재측정 대기), 후보·보류 [#216](https://github.com/yanos0218/AI/issues/216)·[#5](https://github.com/yanos0218/AI/issues/5)·#7·#8.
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

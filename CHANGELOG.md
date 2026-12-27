# Changelog

형식은 [Keep a Changelog](https://keepachangelog.com/ko/1.1.0/), 버전은 [docs/versioning.md](docs/versioning.md).
**최근 3개 릴리즈 + `[Unreleased]`만 남기고 이전 이력은 지운다**

- 릴리즈마다 [GitHub Releases](https://github.com/yanos0218/AI/releases)에 같은 내용이 있어 중복 관리를 피함(예: `gh release view v0.5.0`)

## [Unreleased]

### Added

- 이 저장소 전용 훅 `.claude/hooks/comment-heading.sh`(PreToolUse)와 시험 `tests/test-comment-heading.sh`. `gh issue comment` 본문이 `- 결과`처럼 목록 항목을 소제목으로 둘 이상 쓰면 거절하고 `###` 제목으로 안내함([Issue #366](https://github.com/yanos0218/AI/issues/366))
- `tools/reco-scan.py`. 이 기기의 대화 기록에서 "다음 추천" 문단이 이슈 댓글을 읽지 않았거나 낡은 채 쓰였는지 저장소별 건수로 출력하며 대화 내용은 출력하지 않음([Issue #373](https://github.com/yanos0218/AI/issues/373))

### Changed

- 등록하지 않았던 "쉬운 설명" 지침 주입 훅 초안과 시험을 삭제함. 같은 취지가 전역 지침에 있음([Issue #376](https://github.com/yanos0218/AI/issues/376))
- 진행 보드의 자산별 단계·배포 표와 표면별 설치 버전 표를 삭제함. 단계는 파일이 있는 폴더, 남은 확인은 이슈, 설치 버전은 각 기기의 버전 파일로 보고 웹 업로드 버전만 `docs/install.md`에 적음. 표를 대조하던 저장소 훅 `progress-stale-check.sh`와 `check-install.sh`의 기록 줄, `install.sh`의 기록 안내도 없앰([Issue #375](https://github.com/yanos0218/AI/issues/375), 남은 항목은 [Issue #376](https://github.com/yanos0218/AI/issues/376))
- `config-update` 스킬의 결과 보고에서 없어진 "기록" 줄 전달 문장을 지움([Issue #375](https://github.com/yanos0218/AI/issues/375))
- 전역 지침 검증 절에 도구로 확인할 수 있는 항목은 미검증으로 보고하기 전에 확인하고, 남기면 이유를 적게 함([Issue #371](https://github.com/yanos0218/AI/issues/371))
- 전역 지침 코드 절에 승인 뒤 착수하거나 이슈를 만들기 전에 새로 확인한 문제·파생 문제를 짧게 먼저 적고, 달라진 것이 없으면 한 줄로 그렇게 쓰게 함([Issue #372](https://github.com/yanos0218/AI/issues/372))
- 월 점검의 대화 기록 검토 항목에서 `tools/eng-scan.py`로 월별 영어 우세 비율을 재고, 오탐을 빼고도 3% 이상이면 훅 검토 이슈를 열게 함([Issue #374](https://github.com/yanos0218/AI/issues/374))
- 월 점검의 대화 기록 검토 항목에서 `tools/reco-scan.py`로 댓글을 읽지 않은 "다음 추천"을 세고, 실제 위반이 있으면 `Stop` 훅 초안을 제안하게 함([Issue #373](https://github.com/yanos0218/AI/issues/373))

## [0.19.0] - 2026-12-26

### Added

- `tools/ci-test.sh`와 시험 `tests/test-ci-test.sh`. CI에서 시험마다 걸린 시간을 출력하고 60초를 넘기면 실행 중인 프로세스 목록을 남김. `lint.yml`의 모든 단계에 제한 시간(3분, 설치 병합 4분)을 두고, 단계 제한이 먼저 걸리도록 시험 job 제한을 10분(macOS `all`은 15분)으로 맞춤([Issue #365](https://github.com/yanos0218/AI/issues/365))
- 이슈 부모 연결 안내 훅 초안 `drafts/hooks/parent-hint.sh`(PostToolUse)와 시험 `tests/test-parent-hint.sh`. `gh issue create`에 `--parent`가 없고 본문에 다른 이슈 번호 참조가 있으면 sub-issue 연결 명령을 안내하며 막지는 않음. `--label`·`-l` 값에 `research`가 있으면 안내하지 않음(조사 이슈는 자기가 낳은 이슈나 다른 저장소 번호를 인용해 오탐이 많음, 이슈 343건 재생에서 발동 81건→64건, 직접 판정한 정밀도 31%→39%). 번호 참조와 `--parent`·`--label`은 `gh issue create` 명령 하나(괄호 밖 `;`·`|`·`&`·줄바꿈까지)만 보며, 같은 줄의 다른 명령이나 따옴표 속 글의 번호는 세지 않음. `--body-file`의 경로를 같은 명령에서 정한 변수나 환경 변수로 적어도 풀어서 본문을 읽고, 파이썬은 실제로 실행되는 것을 고름. PowerShell 도구로 만든 이슈도 같이 보며, 변수·here-string·백틱 줄 잇기·`$url = gh`·`& gh` 꼴을 읽음 ([Issue #355](https://github.com/yanos0218/AI/issues/355))
- `tools/fingerprint.sh`에 `5.6 별칭 요구 버전` 줄과 `tools/check-install.sh`에 같은 이름의 구역을 추가함. 터미널 CLI와 VS Code 확장 중 낮은 쪽이 2.1.354 미만이면 `/model opus`가 Opus 5.5로 풀린다고 안내하며 설정 어긋남(DIFF)으로 세지는 않음. `tests/test-install-merge.sh`에 5.6 설치 확인과 이 줄의 시험을 추가함([Issue #357](https://github.com/yanos0218/AI/issues/357))
- 비밀 파일 읽기 확인 훅 `base/hooks/secret-read-check.sh`(PreToolUse, 2026-12-26 승격). 거부 규칙이 못 보는 읽기(`python3 -c` 같은 인라인 코드, `cat .en*` 같은 글롭, `.env`가 있는 폴더의 `grep -r`, PowerShell의 `Get-Content`)를 확인 창으로 물음. 설정 예시의 거부 규칙에 모든 폴더의 `.env`·`.env.local`·`.env.development`·`.env.production`·`.env.test`·`.env.staging` 읽기를 더함(`.env.example`은 읽힘). 스크립트 파일 안의 읽기와 이름을 조립한 읽기는 못 봄([Issue #347](https://github.com/yanos0218/AI/issues/347))
- 추천 전 댓글 확인 지침 주입 훅 `base/hooks/reco-hint.sh`(UserPromptSubmit, 2026-12-26 승격, 마지막 댓글을 끝까지 읽으라는 문장 포함)와 시험 `tests/test-reco-hint.sh`. "추천해줘" 요청이면 후보 이슈의 최신 댓글을 읽은 뒤에만 추천하라는 지침을 붙이며 막지는 않음([Issue #356](https://github.com/yanos0218/AI/issues/356))

### Changed

- `tools/eng-scan.py`가 10MB를 넘는 대화 기록도 읽음. 큰 기록을 건너뛰어 측정에서 빠지던 것을 고침(2026-12-26 이 PC에서 4개가 빠져 텍스트 블록이 215개로 세졌고, 모두 읽으면 671개, [Issue #363](https://github.com/yanos0218/AI/issues/363))
- `tools/check-install.sh`가 파일마다 띄우던 `basename`·`diff`와 확장 목록 줄마다 띄우던 `tr`·`grep`을 bash 내장 기능과 `cmp`로 바꿈. 출력과 종료 코드는 같고, Windows PC에서 점검 1회가 6.4초에서 3.8초로 줆([Issue #368](https://github.com/yanos0218/AI/issues/368))
- `tests/test-install-merge.sh`의 로캘 3종 반복은 Linux에서만 돌리고 그 밖의 OS는 한 로캘만 돌림. 수정 전 실패가 Linux에서만 나던 시험이며 CI 시간을 줄이기 위함([Issue #369](https://github.com/yanos0218/AI/issues/369))
- `docs/issue-format.md` 공통에 진행·시험 결과 댓글의 구조 규칙을 추가함. 소제목이 둘 이상이면 `### 환경`·`### 시험 방법`·`### 결과`·`### 한계`처럼 `###` 제목으로 나누고, `## 남은 미검증`·`## 대표 환경 확인`은 `##`를 유지함
- 이슈 닫기 규칙에 "대표 환경" 기준을 더함(`docs/issue-format.md`, `docs/decisions.md`). 다른 기기 확인은 같은 OS 계열·주 버전, 같은 런타임·Claude Code 버전, 대표 환경은 최신 설치본으로 확인(실기기의 낡은 설치본은 배포 상태라 무관), 화면 의존 항목은 대표 환경의 실제 화면 확인, 실기기와의 차이 기록을 모두 만족하면 확인한 것으로 보고 댓글에 기준별 대조표를 적은 뒤 남은 미검증을 `없음`으로 적어 닫을 수 있음(`검증 제외`는 확인할 방법이 없는 항목에만 씀). 사용자 화면 확인은 대상이 아니며 닫기 훅 코드는 바꾸지 않고 시험 한 건만 더함([#336](https://github.com/yanos0218/AI/issues/336)).
- 비밀 파일 읽기 확인 훅 초안(`drafts/hooks/secret-read-check.sh`, 이 버전에서 승격하기 전 단계)이 `cat .en*`처럼 이름을 글롭으로 흐려 적은 읽기 명령도 확인 대상으로 삼음. WSL2 시험에서 훅과 `Read(//**/.env)` 규칙을 켜도 이 명령이 통과해 셸 입구 조건과 판정을 넓혔고, 시험을 18건에서 34건으로 늘림([#347](https://github.com/yanos0218/AI/issues/347)). 이어서 이름이 없는 재귀 읽기(`grep -r`, `rg --hidden`)도 지나는 폴더를 실제로 걸어 `.env` 계열 파일이나 `secrets/` 폴더가 있을 때만 확인하게 하고(`--exclude`로 뺀 경우 통과), 시험을 51건으로 늘리고 모든 시험의 작업 폴더를 비밀 파일 없는 임시 폴더로 고정함. PowerShell 도구의 읽기(`Get-Content`, `Select-String`, `-Recurse` 파이프 등)도 확인 대상으로 더해 시험을 85건으로 늘림. 새 세션 시험에서 거부 규칙만으로는 `Get-Content .en*`가 `.env`를 읽었고 훅을 켜면 막힘.
- `live-status` 스킬을 초안에서 기본 영역으로 승격함. 화면 요청이 10분(`LIVE_IDLE_MIN`, 0이면 끔) 없으면 서버가 스스로 꺼지고 사용량 화면을 보고 있어도 유지되며, 화면이 없는 환경(SSH, DISPLAY 없는 Linux)에서는 `start`가 켜지 않고 `claude agents`를 안내함(`LIVE_FORCE=1`로 강제). 새 세션 발동 시험 3상황 통과, `tests/test-live-idle.sh`가 `base/`를 시험함([Issue #335](https://github.com/yanos0218/AI/issues/335))
- 파이썬 부재 안내 훅 초안(`drafts/hooks/python-check.sh`, 배포되지 않음)을 둘 고침. `winget`이 없는 Windows PC에서는 `winget` 명령 대신 python.org 설치 프로그램 내려받기 안내를 하고, 세션 시작 안내에 설치를 권한 뒤 사용자의 답을 받을 때까지 도구 호출을 하지 말라는 문장을 더함(2026-12-20 Windows Sandbox 확인에서 나온 두 항목, [Issue #339](https://github.com/yanos0218/AI/issues/339))
- `tests/test-skill.sh`·`tests/test-agent.sh`의 기본 시험 모델을 `claude-sonnet-5`에서 `claude-sonnet-5-6`으로, `docs/models.md`의 장시간 무인 실행 모델을 Fable 5.1에서 5.2로 고침([Issue #358](https://github.com/yanos0218/AI/issues/358))
- 기본 모델을 Sonnet 5.5에서 Sonnet 5.6으로 올림(`base/settings.example.json`의 `model`, 전체 ID 고정). `modelSettings`의 5.5 항목은 구버전 보호로 유지하고 별칭 환경변수는 고정하지 않음. `docs/models.md`에 판단 모델(Opus)을 올리는 때와 CLI 버전별 올리는 법, `/model`이 기본값을 저장한다는 정정을 추가함. 2.1.353 대화형에서 `/model opus`가 별칭 환경변수 없이는 Opus 5.5로 동작하는 것을 확인함(상속된 `ANTHROPIC_DEFAULT_OPUS_MODEL`이 있으면 거절됨)([Issue #357](https://github.com/yanos0218/AI/issues/357))
- CI의 macOS `all` 시험 job 제한 시간을 5분에서 10분으로 늘림. 합친 job이 3분 19초, 4분 10초, 5분 초과(취소)로 러너마다 달라 5분 제한에 닿았기 때문이며 ubuntu·windows는 5분 그대로임([Issue #352](https://github.com/yanos0218/AI/issues/352))
- 전역 지침(`base/claude-md/CLAUDE.md`)에 반복 지적 3건을 반영함. §8 설계 칸에 "적용 환경", 사전 검토에 "보류·기각 권하기 전 대안 확인", §2 큰 작업 보고 끝에 "다음 추천 1순위 한 줄(최신 댓글 확인 뒤)". 새 세션 시험 2회 뒤 대안 확인은 코드 읽기 확인도 결과로 인정하고 실행 못 한 부분은 미검증으로 표시하도록 보완([Issue #354](https://github.com/yanos0218/AI/issues/354))
- CI의 macOS 시험 job 둘(`install`, `hooks`)을 `all` 한 job으로 합침. 러너 미배정으로 15분 뒤 취소되는 일이 2026-12-22부터 반복되어 배정을 기다리는 job 수를 줄이려는 것임. 단계 조건은 그대로이고 Windows·Ubuntu는 두 묶음 그대로임
- CI의 macOS 러너 라벨을 `macos-latest`(arm64)에서 `macos-26-intel`로 바꿈. 원인은 GitHub의 macOS arm64 러너 용량 제약(어노테이션 "Due to capacity constraints…")이며, 같은 시각 비교 시험에서 arm64 둘은 15분 뒤 취소되고 Intel은 7초 만에 배정됨([Issue #352](https://github.com/yanos0218/AI/issues/352))

### Fixed

- 형식 검사 훅 `format-guard.sh`가 본문 파일 위치를 환경 변수(`$LOCALAPPDATA/…`)나 `cd` 뒤 상대 경로로 적으면 읽지 못해 검사 전체를 건너뛰던 문제를 고침. 모르는 폴더로 `cd`한 뒤에는 작업 폴더의 같은 이름 파일을 읽지 않음. 이 PC의 과거 게시·커밋 명령 404개를 다시 판정해 새로 걸린 3개가 모두 실제로 붙여 쓴 번호임을 확인함. 시험 `tests/test-format-guard.sh`에 12건 추가([Issue #370](https://github.com/yanos0218/AI/issues/370))
- 대량 조회 기록 훅 `bulk-read-log`가 `--jq`·`-q`로 번호·제목·댓글 개수만 뽑는 짧은 이슈 조회(`--limit 100` 이상, `--json ...comments`)까지 기록해 세션 시작 알림이 반복되던 오탐을 줄임. `--jq` 식이 `body`나 댓글 전체를 내면 계속 기록하고, 식은 따옴표 안이라 가린 사본이 아닌 원문에서 보며, `gh api ... --jq`는 기준 그대로임. 시험 `tests/test-hooks-py.sh`에 8건 추가([Issue #353](https://github.com/yanos0218/AI/issues/353))
- 저장소 전용 훅 `.claude/hooks/handoff-stale-check.sh`가 "닫음"·"닫았"이 든 줄의 이슈 번호를 통째로 점검에서 빼, 한 줄에 열린 이슈 번호가 섞이면 닫혀도 알리지 못하던 것을 고침. 이제 낱말만으로는 줄을 빼지 않고 `닫힌 [#N]` 표기만 번호를 뺌. 알림 문구에 표기 안내를 더하고 시험 `tests/test-handoff-stale-check.sh`에 3건 추가(옛 훅에서 3건 실패 확인)([Issue #362](https://github.com/yanos0218/AI/issues/362))

## [0.18.8] - 2026-12-22

### Fixed

- 형식 검사 훅 `md-format-check.sh`가 Edit·MultiEdit로 펜스 코드 블록 안의 한 줄만 고칠 때 그 줄을 코드 블록 밖으로 보고 음슴체·목록 줄바꿈 위반으로 막던 문제를 고침. 저장된 파일에서 조각 위치를 찾아 코드 블록 안에서 시작하는지 판정하고, 조각이 여러 곳이면 한 곳이라도 안이면 막지 않으며, 못 찾으면 기존 동작임. 시험 `tests/test-format-guard.sh`에 7건 추가([Issue #349](https://github.com/yanos0218/AI/issues/349))
- `tools/check-cram.sh <파일>`이 호출한 폴더 기준 상대 경로를 저장소 루트 기준으로 잘못 읽어 아무것도 검사하지 않고 통과하던 문제를 고침. 못 읽는 파일은 종료 코드 2로 끝남. `--add-exception`도 같음. 시험 `tests/test-check-cram.sh`를 CI에 추가([Issue #350](https://github.com/yanos0218/AI/issues/350))

## [0.18.7] - 2026-12-20

### Added

- 깨끗한 Windows 확인용 Sandbox 설정 파일과 순서표
  - [tests/sandbox/](tests/sandbox/README.md), Python 확인 훅 초안을 등록하는 시험용 스크립트 포함([#290](https://github.com/yanos0218/AI/issues/290))
- 초안(배포되지 않음). 파이썬이 없으면 설치를 권하고, 설치 없이 진행할지 첫 명령·파일 수정 앞에서 확인하는 훅([Issue #339](https://github.com/yanos0218/AI/issues/339))
- 상태줄에 5시간·7일 한도 사용률을 표시함. 70% 노랑, 85% 빨강과 `/usage` 확인 표시([Issue #336](https://github.com/yanos0218/AI/issues/336))
- 초안(배포되지 않음). 실시간 현황 서버 자동 종료와 화면 없는 환경 안내([Issue #335](https://github.com/yanos0218/AI/issues/335))
- `repo-setup` 스킬에 10번 항목 "라이선스"를 추가함. 공개 저장소만 판정하고 종류는 사용자가 고름([Issue #333](https://github.com/yanos0218/AI/issues/333))
- 초안(배포되지 않음). `python3 -c` 처럼 코드를 직접 넘겨 비밀 파일을 읽는 명령에 확인 창을 띄우는 훅([Issue #347](https://github.com/yanos0218/AI/issues/347))
- 저장소 전용 훅 `subissue-check`. 남은 작업에 이슈 번호가 없는 이슈 댓글을 거절함([Issue #332](https://github.com/yanos0218/AI/issues/332))
- 완료로 닫힌 이슈에 미검증이 남으면 다시 여는 `close-verify.yml`, 태그 push로 Release를 만드는 `release.yml`, `lint.yml` 주 1회 예약 실행([Issue #317](https://github.com/yanos0218/AI/issues/317), [Issue #318](https://github.com/yanos0218/AI/issues/318))
- 훅 3개 시험 `tests/test-repo-hooks.sh`([Issue #319](https://github.com/yanos0218/AI/issues/319))
- `tools/pack.sh`가 웹 Project instructions용 합본 `dist/claude-md-web.md`를 만듦. 전역 지침 뒤에 `claude-md-details/` 내용을 부록으로 붙이고 본문의 `~/.claude/...` 안내를 부록 안내로 바꿈. 시험 `tests/test-pack-web.sh`를 CI에 추가([Issue #243](https://github.com/yanos0218/AI/issues/243))

### Changed

- Windows 설치기가 직접 설치하는 동안 대기 안내와 경과 시간을 표시함
  - 다른 설치가 진행 중이면 Python 설치를 시작하지 않고, 실패하면 원인이나 로그 위치를 알려 줌([#344](https://github.com/yanos0218/AI/issues/344))
- `config-update`·`dev-release`·`pdf-extract` 스킬과 `researcher` 에이전트에서 이 저장소의 이슈 링크·날짜를 빼고 근거는 `docs/decisions.md`로 옮김([Issue #325](https://github.com/yanos0218/AI/issues/325))
- `docs/`와 루트 `.md`만 바뀐 push·PR은 CI의 설치·훅 시험을 건너뜀([Issue #325](https://github.com/yanos0218/AI/issues/325))
- CI의 시험 작업을 두 묶음으로 나눠 동시에 실행함([Issue #325](https://github.com/yanos0218/AI/issues/325))
- 위험 명령 문구가 실행되지 않는 본문(`python3`에 넘기는 heredoc, 문서 저장)에만 있으면 삭제 확인 훅이 확인 창 대신 거절하고 전용 도구를 쓰라고 안내함. 2차 판별은 `guard_text.py`가 맡고 실패하면 확인 창으로 남음. 전역 지침에 파일 편집·검색은 전용 도구를 쓰라는 줄을 추가([Issue #325](https://github.com/yanos0218/AI/issues/325))
- 전역 지침의 "세션 시작 때 문서를 순서대로 읽기"를 필요할 때 읽기로 바꿈([Issue #325](https://github.com/yanos0218/AI/issues/325))
- 삭제 확인 훅이 `git branch -f`·`-M`·`-C`·`--force`도 확인함([Issue #325](https://github.com/yanos0218/AI/issues/325))
- `.md` 저장 검사의 음슴체·번호 인접 대상을 배포 규칙에 맞춰 릴리즈 노트로 좁힘. 모든 `.md`를 계속 검사하려면 `~/.claude/eumseum-all`(기기) 또는 `.claude/eumseum-all`(저장소) 빈 파일을 둠([Issue #326](https://github.com/yanos0218/AI/issues/326))
- 세션 시작 때의 저장소 표준 제안은 GitHub 원격이 있는 저장소에서만 함([Issue #326](https://github.com/yanos0218/AI/issues/326))
- 기본 영역 반영 과정의 정의를 보강(대상 폴더 목록, 자산 종류별 승격 시험, 등급 대상)([Issue #327](https://github.com/yanos0218/AI/issues/327))
- 이 저장소의 이슈는 남은 미검증이 `없음`일 때만 닫음. `후속`·`한계`로 닫는 것을 없애고, 확인할 방법이 없는 항목만 `검증 제외`로 사용자 승인([Issue #317](https://github.com/yanos0218/AI/issues/317))
- 설치 문서에 Windows의 사용자 mod 차단 적용·되돌리기 절차와 시험 결과(VS Code 새 대화 포함)를 추가([Issue #290](https://github.com/yanos0218/AI/issues/290))
- 웹용 합본 `dist/claude-md-web.md`의 첫 제목 뒤에 조사 규칙 요약(스타 수·소규모 표시, 확인 표시, 찾아본 범위)을 앞세움. 웹이 부록 끝의 규칙을 놓치는 일이 반복돼서이며 효과는 웹 재시험 전까지 미검증([Issue #310](https://github.com/yanos0218/AI/issues/310))

### Fixed

- 삭제 확인 훅이, 저장 경로를 따옴표로 감싼 문서 저장(`cat > "note.txt"`)에 위험 문구만 있을 때도 확인 창 대신 거절하고 전용 도구를 안내함([Issue #343](https://github.com/yanos0218/AI/issues/343))
- 파이썬과 `jq`가 둘 다 없으면 세션 시작 알림(설정 낡음, 저장소 표준, 점검)이 모두 꺼지던 문제를 고침([Issue #340](https://github.com/yanos0218/AI/issues/340))
- 삭제 확인 훅이, 따옴표 안에서 줄을 바꾼 인자 뒤의 위험 옵션(`-X DELETE`, `--hard`, `-rf` 등)도 확인함. 전에는 확인 창 없이 통과함. 파이썬이 없거나 실패하는 PC에서는 줄바꿈을 무시하고 판정해 확인 창을 띄움([Issue #338](https://github.com/yanos0218/AI/issues/338))
- 커밋 검사가 아직 `git add` 전인 새 `.md`의 형식 위반을 놓치던 문제를 고침([Issue #337](https://github.com/yanos0218/AI/issues/337))
- 커밋 검사 훅(이 저장소 전용)의 본체를 파이썬으로 옮겨, 검사 출력에 역슬래시·탭이 있으면 차단 응답이 깨지던 문제를 고침([Issue #334](https://github.com/yanos0218/AI/issues/334))
- 삭제 확인 창의 "스크립트 안에서 발견" 표시가 원인이 명령 자체일 때도 붙던 문제를 고침([Issue #329](https://github.com/yanos0218/AI/issues/329))
- 삭제 확인 훅이 다른 줄의 옵션을 합쳐 읽어 `rm -f` 다음 줄의 `read -r`을 `rm -rf`로 판정하던 문제를 고침. 이어 쓴 줄은 한 명령으로 판정함([Issue #325](https://github.com/yanos0218/AI/issues/325))
- `verifier-guard`가 `/bin/rm`·`xargs rm`·`find -delete`·`bash -c` 안의 삭제 등도 차단함([Issue #323](https://github.com/yanos0218/AI/issues/323))
- 형식 검사가 `git commit -am` 같은 묶은 옵션의 메시지도 봄([Issue #324](https://github.com/yanos0218/AI/issues/324))
- 컴팩션 스냅샷이 테스트 결과의 끝부분을 남기고, 한글 폴더 이름끼리 파일이 겹치지 않음([Issue #322](https://github.com/yanos0218/AI/issues/322))
- `git-guardrails.sh`가 `rm -fr`·`rm -r -f`·`find -delete`·`git checkout .`·`git restore`·`git switch -f`·`git stash drop`·`gh release delete`·`gh pr merge`·`gh api -X DELETE`와 따옴표·옵션·`cd` 뒤의 스크립트 실행도 확인함([Issue #320](https://github.com/yanos0218/AI/issues/320))
- `install.sh`가 고친 hooks·agents·rules·claude-md-details를 덮기 전에 `backups/`에 보관함([Issue #321](https://github.com/yanos0218/AI/issues/321))
- `check-doc-sync.py`가 `.py`·`.ps1` 도구도 검사함([Issue #319](https://github.com/yanos0218/AI/issues/319))
- `pdf-extract` 스킬이 PDF를 내려받을 때 변환 결과와 같은 폴더에 받게 함. `pdf-extract-out`에 원본만 받으면 `.gitignore`가 생기지 않아 커밋될 수 있었음([Issue #315](https://github.com/yanos0218/AI/issues/315))
- 이 저장소의 `close-check.sh`가 클라우드 세션의 댓글 끝 서명 줄을 "남은 미검증" 목록 위반으로 판정해 닫기를 막던 문제를 고침([Issue #314](https://github.com/yanos0218/AI/issues/314))
- `tools/eng-scan.py`가 `LC_ALL=C` 등 한글을 지원하지 않는 출력 설정에서 `UnicodeEncodeError`로 끝나던 문제를 고침([Issue #292](https://github.com/yanos0218/AI/issues/292))

## [0.18.6] - 2026-11-30

### Added

- 이 저장소 전용 훅 `close-check.sh`로 이슈를 닫기 전 마지막 댓글의 남은 미검증 절을 확인([Issue #282](https://github.com/yanos0218/AI/issues/282))
- 설치 문서에 사용자 mod가 확인 창을 우회하지 않도록 관리 설정으로 막는 절차를 추가([Issue #286](https://github.com/yanos0218/AI/issues/286))

### Changed

- `docs/HANDOFF.md`의 "지금" 절을 현재 상태와 링크만 남기고, `tools/check-docs.sh`에 이 파일의 바이트 상한(4,500) 검사를 추가([Issue #308](https://github.com/yanos0218/AI/issues/308))
- 이 저장소의 `close-check.sh`가 "한계" 항목이 있는 이슈를 닫을 때 사유를 보여 주는 확인 창을 띄우고, 남은 미검증의 처리 기준을 [docs/issue-format.md](docs/issue-format.md)에 표로 정리([Issue #282](https://github.com/yanos0218/AI/issues/282))
- 전역 지침의 설계 칸 "사전 검토"를 실제 명령으로 확인한 결과로 쓰고 확인 못 한 것은 미확인으로 표시하게 함([Issue #222](https://github.com/yanos0218/AI/issues/222))
- mod 차단 확인 절차에 시험용 mod 조건과 VS Code 확인 결과를 추가([Issue #286](https://github.com/yanos0218/AI/issues/286))
- 이 저장소의 `.gitignore`에 `.env`와 `.env.*`를 추가([Issue #290](https://github.com/yanos0218/AI/issues/290))
- 읽기 차단과 비밀 파일 거부의 Windows `auto`·`manual` 모드 시험 결과, 이전 읽기 차단 시험의 판정 한계를 문서에 반영([Issue #290](https://github.com/yanos0218/AI/issues/290))
- 읽기 차단 우회와 다른 저장소의 `config-update` 동작을 2.1.332에서 재시험한 결과를 문서에 반영([Issue #228](https://github.com/yanos0218/AI/issues/228), [Issue #210](https://github.com/yanos0218/AI/issues/210))
- 버전 규칙에 `tests/`만 바뀐 변경은 버전을 올리지 않는다고 명시([Issue #279](https://github.com/yanos0218/AI/issues/279))
- CI에 파이썬 본체 훅·형식 검사 훅·세션 시작 훅 시험을 추가([Issue #279](https://github.com/yanos0218/AI/issues/279))
- 시험 스크립트 17개와 시험 데이터를 `tools/`에서 `tests/`로 옮김([Issue #278](https://github.com/yanos0218/AI/issues/278))
  - 실행 명령이 `bash tests/test-*.sh`로 바뀜
  - CI의 `shellcheck`·`vermin` 대상, 문서 동기화 검사, 파이썬 선택 시험의 범위에 `tests/`를 추가함

### Fixed

- Linux에서 `LC_ALL`이 `C`·`POSIX`·없는 로캘이면 한글 경로의 형식 검사와 문서 낡음 알림이 빠지던 문제 수정([Issue #306](https://github.com/yanos0218/AI/issues/306))
  - `format-guard`·`md-format-check`·`doc-drift-check`가 Linux에서 `LC_ALL`이 지정돼 있으면 `C.UTF-8`로 바꿔 파이썬을 부름
  - `tools/install.sh`·`tools/check-install.sh`와 이 저장소의 `close-check.sh`도 같은 방식으로 한글 경로를 처리함
- 설정 병합 결과를 쓰다가 실패하면 `settings.json`이 0바이트가 되던 문제 수정([Issue #306](https://github.com/yanos0218/AI/issues/306))
  - `settings_merge.py`가 임시 파일에 다 쓴 뒤 바꿔치기하며, 심볼릭 링크와 파일 권한은 유지함
- `config-changelog` 훅이 `/root/.claude/` 설정의 절대 경로 변경을 기록하지 않던 문제 수정([Issue #307](https://github.com/yanos0218/AI/issues/307))
- Windows에서 `python`이 실행되지 않는 스토어 별칭이면 훅이 그것을 골라 형식 검사가 빠지고 `verifier` 차단이 과해지던 문제 수정([Issue #303](https://github.com/yanos0218/AI/issues/303))
  - 파이썬을 쓰는 훅 10개가 `WindowsApps` 경로의 후보는 실행해 확인하고, 안 되면 `python3`로 넘어감
- 실행되는 Python이 하나도 없으면 형식 검사 훅이 알림 없이 빠지던 문제 수정([Issue #305](https://github.com/yanos0218/AI/issues/305))
  - `format-guard`·`md-format-check`가 작업은 막지 않고 검사를 건너뛴 사실을 Claude와 사용자에게 알림
- Windows 설치기 1단계가 기존 `settings.json`에 권한 규칙을 넣지 않던 문제 수정([Issue #304](https://github.com/yanos0218/AI/issues/304))
  - 원본을 백업한 뒤 훅과 상태줄을 뺀 값을 병합함. 모델·effort·응답 언어도 저장소 값으로 맞춰짐
  - 병합하지 못하면 권한 규칙이 적용되지 않았다고 알림
- poppler가 없는 기기에서 `pdf-extract`의 표 값 질문이 답 없이 끝나던 문제 수정([Issue #302](https://github.com/yanos0218/AI/issues/302))
  - 표 값 질문에도 스킬이 불리게 하고, 원본을 `pages` 없이 읽게 함
- `pdf-extract`가 일부 쪽만 깨진 PDF를 경고 없이 `OK`로 판정하던 문제 수정([Issue #297](https://github.com/yanos0218/AI/issues/297))
  - 쪽별 깨짐 비율을 검사해 `garbled_pages=`로 알리고, 그 쪽만 모은 PDF를 `garbled_pdf=`에 만들어 직접 읽게 함
- `pdf-extract`가 2단 PDF의 본문을 뒤섞던 문제 수정([Issue #298](https://github.com/yanos0218/AI/issues/298))
  - 2단 문서는 MarkItDown 대신 pdfminer로 변환하고 `engine=`·`two_column=`으로 알림
  - 2단 여부는 문서 전체의 글줄을 합쳐 판정함(쪽별 판정은 그림·표가 한 단을 차지하는 실제 한글 논문을 놓침)
  - pdfminer 변환본은 표의 칸이 풀려 있어, 표를 원본으로 확인하라는 안내 줄을 출력함
  - 글 덩어리 묶음 간격(`line_margin`)을 1.0으로 넓혀 한글 2단 논문의 문장 순서를 개선함, 좌우 줄이 섞이는 곳은 남음
  - 표의 값을 묻는 질문은 변환하지 않고 PDF를 직접 읽게 함
- `pdf-extract`가 글자 있는 PDF를 스캔본으로 판정하던 문제 수정([Issue #300](https://github.com/yanos0218/AI/issues/300))
  - 글자가 적게 보일 때만 그림 요소 안까지 다시 읽고, 그런 문서는 pdfminer로 변환함
  - 작업 폴더에 만드는 `pdf-extract-out`에 `.gitignore`를 넣어 실수로 커밋되지 않게 함
- 읽기 차단 설정에서 `pdf-extract`의 실행 명령이 거부돼 설치돼 있어도 미설치로 판단하던 문제 수정([Issue #299](https://github.com/yanos0218/AI/issues/299))
  - 스크립트가 출력 인코딩을 직접 정해 `PYTHONIOENCODING=` 접두어를 없앰
  - 명령이 거부되면 미설치로 판단하거나 다른 Python으로 넘어가지 않고 사유를 알리게 함
  - 스크래치패드가 없으면 작업 폴더 안 `pdf-extract-out`에 저장해, 작업 폴더 밖 임시 폴더를 골라 멈추던 것을 막음
- `dev-workflow` 참고 문서의 README 분리 기준을 120줄로 통일([Issue #295](https://github.com/yanos0218/AI/issues/295))
- 문서 낡음 알림 훅이 `cd <저장소> && git commit` 꼴의 커밋에서 경고를 내지 않던 문제 수정([Issue #291](https://github.com/yanos0218/AI/issues/291))
- `close-check.sh`가 한 글자 낱말로 시작하는 "한계" 이유를 거부하던 문제 수정([Issue #289](https://github.com/yanos0218/AI/issues/289))
- `tests/test-session-start-check.sh`가 릴리즈 태그가 붙은 커밋에서 2건 실패하던 문제 수정([Issue #279](https://github.com/yanos0218/AI/issues/279))

# 검증 — 무엇을 바꾸면 무엇을 돌리나

이 저장소에서 바꾼 것을 확인하는 명령과 규칙. 저장소 [CLAUDE.md](../CLAUDE.md) "검증" 절에서 분리함(2026-09-29, [Issue #166](https://github.com/yanos0218/AI/issues/166)).

## 바꾼 것별 검사

| 바꾼 것 | 돌릴 것 | 비고 |
| --- | --- | --- |
| `.md` 문서 | `npx markdownlint-cli2 "**/*.md"`<br>`bash tools/check-docs.sh`<br>`python3 tools/check-doc-sync.py`<br>`PYTHONPATH=base/hooks python3 base/hooks/format_check.py scan md <파일...>` | CI와 같이 모든 `.md`, 제외 폴더는 `.markdownlint-cli2.jsonc`. 줄 길이(MD013)는 무시<br>검사한 수는 `Linting: N files`, 마지막 줄 `0 issues in 0 files`는 "문제 있는 파일 0개"라는 뜻<br>줄 수 상한과 HANDOFF 바이트 상한은 [CLAUDE.md](../CLAUDE.md) "문서 규칙"<br>`check-docs.sh` 마지막의 "검사한 줄 수 상한 파일: N개"가 0이면 실패(2026-10-26, [Issue #224](https://github.com/yanos0218/AI/issues/224))<br>`scan md`는 저장 훅과 같은 판정으로 목록 줄바꿈·번호 인접·문장형 종결을 검사함, 대상은 `docs/`·README·CHANGELOG·`drafts/`, `check-docs.sh`가 끝에 같이 돌리고 CI도 이 스크립트를 부름(대상 목록의 유일한 정의, 검사한 수는 "형식 검사 대상 .md N개", 0개면 실패, [Issue #261](https://github.com/yanos0218/AI/issues/261)·[Issue #274](https://github.com/yanos0218/AI/issues/274)) |
| 셸 스크립트 | `npx shellcheck -S warning <파일>` | CI 대상은 [.github/workflows/lint.yml](../.github/workflows/lint.yml)(2026-10-26 기준 40개)<br>모든 스크립트를 `${var}`·`[[ ]]` 스타일로 씀<br>`--enable=all`이 더 잡는 것은 전부 스타일이라 쓰지 않음(2026-09-13 확인) |
| 파이썬 | `python3 -m py_compile <파일>` | Rocky Linux 8 기본 파이썬이 3.6.8이라 훅·도구는 3.6에서도 돌게 씀, 3.7 이상 전용 기능 금지는 아래 "세 OS에서 도는 스크립트 쓰기" |
| 훅 | 아래 "훅 시험" 표에서 바꾼 훅의 시험 | 세 운영체제 CI가 돌림 |
| 스킬 | [tests/test-skill.sh](../tests/test-skill.sh)<br>[tests/test-live-status.sh](../tests/test-live-status.sh)<br>[tests/test-pdf2md.sh](../tests/test-pdf2md.sh) | 새 세션 발동 시험, 방법은 [skill-development.md](skill-development.md) "시험 방법"<br>보고·안내 문장만 바뀐 수정은 문안 검토([drafts/README.md](../drafts/README.md) 승격 조건 1, [Issue #181](https://github.com/yanos0218/AI/issues/181))<br>실시간 현황 스킬은 가짜 목록·가짜 실행 파일로 상태 추적·HTTP·개인정보를 확인하고 화면 모양은 사용자가 직접 봄(세 운영체제 CI)<br>PDF 변환 판정 함수는 가짜 입력으로 확인(세 운영체제 CI), 실제 변환은 CI에 MarkItDown이 없어 `pdf2md.py`를 바꾼 뒤 가상환경에서 2단·1단·표·깨진 표본을 직접 돌림([Issue #297](https://github.com/yanos0218/AI/issues/297), [Issue #298](https://github.com/yanos0218/AI/issues/298)) |
| 에이전트 | [tests/test-agent.sh](../tests/test-agent.sh) | 위임 대상·도구 호출·훅 차단 |
| 전역 지침 | 문안 위험도별 기준([drafts/README.md](../drafts/README.md) 승격 조건 1) | 막는·승인 흐름 문안은 반영 전 1회로 실제로 틀리는지 먼저 본 뒤 반영 후 2회<br>사고 근거 알림성 문안은 문안 검토, 준수는 월 점검 self-audit |
| 설치본 | `bash tools/check-install.sh` | `~/.claude`가 `base/`와 같은지 |
| Windows 설치기(Mac) | [tests/test-install-ps1.sh](../tests/test-install-ps1.sh) | 임시 폴더와 HEAD zip으로 `install.ps1`을 돌려 문법, bash 없을 때 1단계(훅·상태줄 제외, BOM 없음), 기존 `settings.json` 병합, 가짜 `winget` 실패 뒤 직접 내려받기로 넘어감, 가짜 `python3` 별칭이 앞서도 병합 성공, 가짜 Git Bash로 2단계 병합, 버전 태그 기록을 확인([Issue #247](https://github.com/yanos0218/AI/issues/247), [Issue #250](https://github.com/yanos0218/AI/issues/250))<br>`pwsh`(PowerShell 7)로 도는 시험이라 Windows PowerShell 5.1과 실제 `winget`·설치 파일 실행은 보증하지 않음, `pwsh`가 없으면 미검증으로 종료<br>CI `install-test`의 macOS 작업이 돌림([Issue #304](https://github.com/yanos0218/AI/issues/304))<br>Windows에서는 설치 동의 구간이 실제 설치를 시도할 수 있어 돌리지 않음 |
| 깨끗한 Windows(사람이 직접) | [tests/sandbox/README.md](../tests/sandbox/README.md) | Windows Sandbox에서 실제 설치 흐름과 Python 없는 PC를 확인([Issue #290](https://github.com/yanos0218/AI/issues/290))<br>CI와 흉내 시험이 못 만드는 조건만 다룸 |
| Windows 설치기(CI) | [tests/test-install-ps1.ps1](../tests/test-install-ps1.ps1) | CI `windows-latest`의 Windows PowerShell 5.1로 `install.ps1`을 `iex`로 실행해, bash를 숨긴 1단계(파일·BOM 없음·훅 제외)와 러너의 실제 Git·Python으로 2단계(훅 병합·버전 태그)를 상태로 판정([Issue #249](https://github.com/yanos0218/AI/issues/249))<br>다른 설치 감지, 설치 파일 종료 코드(0·1618), 30초 경과 표시를 가짜 설치 파일로 확인([Issue #344](https://github.com/yanos0218/AI/issues/344))<br>1단계의 기존 `settings.json` 병합(사용자 값 보존·백업·재실행 무변경·깨진 파일 무변경)과 `settings_merge.py` 결과와의 일치도 확인, 병합 규칙을 바꾸면 `install.ps1`과 `settings_merge.py`를 함께 고침([Issue #304](https://github.com/yanos0218/AI/issues/304))<br>파일은 ASCII만 씀(5.1이 BOM 없는 UTF-8을 ANSI로 읽음), `winget`·직접 내려받기 설치는 러너에서 흉내 낼 수 없어 범위 밖(실제 PC로만 확인), 로컬 `pwsh`에서는 시나리오 A만 돎 |
| 설치 병합 | [tests/test-install-merge.sh](../tests/test-install-merge.sh) | 임시 폴더에 사용자 allow·훅·고친 스킬을 넣고 `install.sh`를 돌려 보존·백업·재실행 동일·`--dry-run` 무변경·오래된 백업 자동 정리(종류별 3개)를 확인([Issue #194](https://github.com/yanos0218/AI/issues/194))<br>기본 모델 5.6 고정·5.5 `modelSettings` 유지·`fingerprint.sh`의 `5.6 별칭 요구 버전` 줄(가짜 `claude`·가짜 확장 폴더로 충족·미달·경계값·비교 못 함)도 확인([Issue #357](https://github.com/yanos0218/AI/issues/357))<br>실제 `~/.claude`는 건드리지 않음<br>CI [lint.yml](../.github/workflows/lint.yml)의 `install-test` 잡이 Ubuntu·macOS·Windows(Git Bash) 세 러너에서 돌림, 공개 저장소라 분 무료([Issue #197](https://github.com/yanos0218/AI/issues/197)) |
| 웹용 지침 합본 | [tests/test-pack-web.sh](../tests/test-pack-web.sh) | 저장소 사본에서 `pack.sh`를 돌려 `dist/claude-md-web.md`를 확인: 본문 안내 2곳이 부록으로 바뀜, `~/.claude/claude-md-details` 문구 0건, 분리 파일 규칙이 부록에 있음, 조사 규칙 요약이 첫 제목 뒤 1절 앞에 있고 핵심 낱말(소규모·미확인·찾아본)이 `research.md`와 맞음, 줄 수 일치, 원본 불변, 치환 대상이 0곳·2곳이거나 한 줄에 둘이어도 실패(출현 횟수로 셈), 첫 줄이 제목이 아니면 실패(세 운영체제 CI)([Issue #243](https://github.com/yanos0218/AI/issues/243))<br>웹이 합본을 읽고 규칙을 따르는지는 사용자가 웹 새 대화에서 직접 시험 |
| CI 결과 확인 | `bash tools/ci-wait.sh [저장소경로]`<br>[tests/test-ci-wait.sh](../tests/test-ci-wait.sh) | 푸시한 커밋(HEAD)의 push·pull_request 실행을 `gh run watch`로 기다린 뒤 마지막 줄에 통과·실패·미검증을 한 줄로 보고. 종료 코드 0 통과, 1 실패, 2 실행 0건(미검증)<br>실행이 success면 안의 skipped job은 정상, 실행 단위 skipped·cancelled는 통과로 세지 않음<br>시험은 가짜 `gh`라 `--jq` 식은 못 보므로 바꾼 뒤엔 통과한 커밋에 직접 한 번 돌려 실행·job 개수를 읽음. 이슈 이벤트로 도는 워크플로(이슈 형식 검사)는 세지 않음([Issue #229](https://github.com/yanos0218/AI/issues/229))<br>실행이 끝나기 전에는 `gh run view --log`가 로그를 주지 않음. 끝난 job의 시험 출력은 `gh api --allow-escape-sequences repos/<소유자>/<저장소>/actions/jobs/<job ID>/logs`로 받음(job ID는 `gh run view <실행ID> --json jobs`, 2026-11-04 [Issue #249](https://github.com/yanos0218/AI/issues/249)에서 5.1 시험 결과를 읽을 때 확인함) |
| 훅 알림·경고 | `claude -p`로 사본 저장소에서 비대화 세션 | 방법은 아래 "훅 알림·경고 시험"([Issue #199](https://github.com/yanos0218/AI/issues/199))<br>한도를 쓰므로 실행 전 사용자 확인 |
| 기기 간 차이 | [tools/fingerprint.sh](../tools/fingerprint.sh) | 반응이 달라 보일 때 먼저 각 기기의 `설치본 = 최신` 줄을 확인하고([Issue #203](https://github.com/yanos0218/AI/issues/203)) `--common` 출력을 기기끼리 `diff --strip-trailing-cr`, 비어 있으면 일치. Windows는 PowerShell이 아니라 Git Bash에서 실행(PowerShell의 `bash`는 WSL, [os-differences.md](os-differences.md))([Issue #186](https://github.com/yanos0218/AI/issues/186), [Issue #197](https://github.com/yanos0218/AI/issues/197))<br>세 러너 CI가 한글 출력·표지 동작을 시험함<br>사례 기록 양식은 [issue-format.md](issue-format.md) "반응 차이 사례"<br>자동 실행하지 않음 |
| 모델 비교 | [tools/measure-model.sh](../tools/measure-model.sh) | 같은 작업을 모델별로 돌려 구독 한도 소모(5시간·주간 %p)와 정답률 비교([Issue #178](https://github.com/yanos0218/AI/issues/178))<br>시험 문서는 [tests/test-fixtures/model-compare/](../tests/test-fixtures/model-compare/)(위반 5개를 일부러 심어 markdownlint 제외)<br>한도를 쓰므로 실행 전 사용자 확인 |

- CI의 시험 작업은 `install`·`hooks` 두 묶음으로 나눠 동시에 돎([Issue #325](https://github.com/yanos0218/AI/issues/325))
  - [lint.yml](../.github/workflows/lint.yml)에 시험 단계를 더할 때 `if: matrix.group != '<다른 묶음>'`을 붙임, 빠뜨리면 두 묶음에서 모두 돎
  - 시험 단계는 `timeout-minutes`를 두고 `bash tools/ci-test.sh tests/<시험>.sh` 형태로 적음, 걸린 시간이 출력되고 60초마다 프로세스 목록이 남음([Issue #365](https://github.com/yanos0218/AI/issues/365))
  - 한쪽이 눈에 띄게 길어지면 단계를 옮겨 맞춤
  - macOS도 두 묶음으로 나눠 돌림(2026-12-26, [Issue #367](https://github.com/yanos0218/AI/issues/367))
    - 한 job으로 합쳤던 2026-12-23~26에는 237~483초가 걸려 CI 전체가 이 job을 기다림
    - 러너 배정 대기가 다시 길어지면 합치는 쪽을 다시 봄([Issue #352](https://github.com/yanos0218/AI/issues/352))
    - 시간 초과로 취소되면 어노테이션이 "exceeded the maximum execution time"이라 용량 부족 취소와 구분됨
  - macOS 러너 라벨은 `macos-26-intel`(Intel)을 씀([Issue #352](https://github.com/yanos0218/AI/issues/352))
    - `macos-latest`·`macos-15`(arm64)는 GitHub의 용량 제약으로 15분 대기 뒤 취소되는 일이 반복됨
    - 같은 시각 비교 시험에서 arm64 둘은 취소, Intel은 7초 만에 배정됨(2026-12-23)
    - 사용자 기기(Apple Silicon)와 하드웨어가 다르고 Intel 러너는 2027년 가을 이후 지원 종료 예정이라 그때 다시 정함
- `docs/`와 저장소 루트의 `.md`만 바뀐 push·PR은 설치·훅 시험을 건너뜀
  - 판정은 [tools/ci-scope.sh](../tools/ci-scope.sh), 시험은 [tests/test-ci-scope.sh](../tests/test-ci-scope.sh)
  - push는 마지막으로 성공한 push 실행과 비교하고, 판단할 수 없으면 실행함, 주 1회 예약 실행은 항상 전부 돎
  - 시험이 문서 내용에 기대게 되면 이 조건을 다시 봄
- 스킬 발동 시험은 같은 세션 안에서 스킬을 직접 부르는 것으로 대신하지 않음
  - 세션이 "했다"고 말한 것과 실제 파일 변경을 대조함.
- 검사가 실제로 몇 개를 봤는지 확인함
  - 0줄로 세거나 파일을 건너뛰고 "통과"로 끝난 일이 2026-09-28~29에 세 번 있었음([Issue #151](https://github.com/yanos0218/AI/issues/151)·[Issue #161](https://github.com/yanos0218/AI/issues/161)).

## 훅 시험

훅이 언제 돌고 무엇을 하는지는 [operating-flow.md](operating-flow.md#훅이-도는-시점). 여기는 시험이 확인하는 것만 적음.

| 시험 | 확인하는 것 |
| --- | --- |
| [tests/test-hooks-py.sh](../tests/test-hooks-py.sh) | 파이썬 본체 훅 판정 사례, 파이썬 없음·깨진 입력 때 막는 훅은 막고 기록 훅은 통과하는지, 한글 기록 |
| [tests/test-session-start-check.sh](../tests/test-session-start-check.sh) | 설정 낡음 판정(원격 앞섬·문서만 바뀐 커밋·옛 버전 파일 형식·fetch 주기·패키지 설치의 최신 릴리즈 태그 비교, CI는 전체 이력과 태그 필요) |
| [tests/test-format-guard.sh](../tests/test-format-guard.sh) | 형식 검사의 명령 형태별(커밋·이슈·PowerShell·heredoc) 게시 전 판정과 `.md` 저장 후 판정 |
| [tests/test-handoff-stale-check.sh](../tests/test-handoff-stale-check.sh) | HANDOFF 낡음 알림(닫힌 이슈 참조 알림, 닫혔다고 밝힌 표기 제외), 가짜 `gh`로 12건 |
| [tests/test-git-guardrails.sh](../tests/test-git-guardrails.sh) | git-guardrails 오류 안전망·`onFailure` 등록·옵션이 낀 git 명령·인자가 낀 위험 명령·낱말 경계(`digit push` 통과, 여러 줄 명령 판정) 시험(다른 훅 파일은 `GG_HOOK=<경로>`로 시험) |
| [tests/test-notify.sh](../tests/test-notify.sh) | 알림 훅 초안 분기·임계·주입 방지 |
| [tests/test-doc-drift.sh](../tests/test-doc-drift.sh) | 문서 낡음 알림 훅, 임시 git 저장소 사례 48건. 실제 커밋 재생은 `git diff --binary -M <부모> <커밋>`을 부모 상태에 `git apply --index`로 얹고 훅을 돌려 경고 건수와 시간을 셈(오탐 측정, 승격 전 다른 저장소에서도 반복) |
| [tests/test-reco-hint.sh](../tests/test-reco-hint.sh) | 추천 전 댓글 확인 지침 주입 훅 |
| [tests/test-parent-hint.sh](../tests/test-parent-hint.sh) | 이슈 부모 연결 안내 훅 초안 |
| [tests/test-close-check.sh](../tests/test-close-check.sh) | 이슈 닫기 검사 훅, 가짜 `gh`로 통과·차단·확인 사례, `검증 제외` 항목의 확인 사유와 닫힌 뒤 검사 포함 |
| [tests/test-repo-hooks.sh](../tests/test-repo-hooks.sh) | 커밋 전 검사·세션 끝 안내·`gh` 간격 훅, 임시 저장소 시험 |
| [tests/test-subissue-check.sh](../tests/test-subissue-check.sh) | 남은 작업 이슈 번호 검사 훅 |
| [tests/test-comment-heading.sh](../tests/test-comment-heading.sh) | 댓글 소제목 검사 훅 |
| [tests/test-python-check.sh](../tests/test-python-check.sh) | 파이썬 부재 안내·확인 훅 초안 |
| [tests/test-secret-read-check.sh](../tests/test-secret-read-check.sh) | 비밀 파일 읽기 확인 훅 |
| [tests/test-statusline.sh](../tests/test-statusline.sh) | 상태줄 한도 사용률 |
| [tests/test-live-idle.sh](../tests/test-live-idle.sh) | 실시간 현황 자동 종료·화면 없는 환경 안내 |
| [tests/test-python-pick.sh](../tests/test-python-pick.sh) | 도구·스킬 스크립트의 파이썬 선택, 이름만 보고 `python3`를 고르는 줄이 없는지와 가짜 스토어 별칭이 앞서도 도구가 도는지([Issue #255](https://github.com/yanos0218/AI/issues/255)) |
| [tests/test-check-cram.sh](../tests/test-check-cram.sh) | 목록 줄바꿈 규칙 검사(`check-cram.sh`·`check-cram.py`) |
| [tests/test-ci-test.sh](../tests/test-ci-test.sh) | CI에서 시험을 감싸 걸린 시간을 출력하는 `ci-test.sh` |

## 훅 알림·경고 시험

SessionStart 알림이나 PreToolUse 경고가 Claude에게 실제로 도착하는지는 스크립트 단독 실행으로 알 수 없음. 사용자가 새 세션을 여러 번 여는 대신 아래로 시험함([Issue #192](https://github.com/yanos0218/AI/issues/192), 2026-10-21).

- 시험 전제
  - 훅 설정은 세션 시작 때 고정되므로 같은 세션 안에서 설정을 바꿔 시험하지 않음.
  - 훅은 명령 실행 전에 돌므로 같은 줄에서 훅 파일을 고치면 훅은 고치기 전 상태로 돎(2026-10-21, 이 때문에 "훅 미실행"으로 오진함).
  - `git add x && git commit`처럼 한 줄이면 훅이 돌 때 add 전이라 스테이징 목록이 비어 있음. 검사 대상은 add 전 상태로 판단해야 함.
- SessionStart 알림 시험
  - 저장소를 임시 폴더에 clone하고 알림이 날 상태를 일부러 만듦(예: HANDOFF "지금" 절에 닫힌 이슈 번호). `gh`가 쓰이는 훅은 사본의 origin을 실제 저장소 주소로 바꿈. 사본에서 커밋·push하지 않음.
  - 사본 폴더에서 `claude -p --model sonnet --max-turns 1 "세션 시작할 때 훅이 준 알림이 있었으면 그대로 옮겨 써줘. 없으면 없다고만 해줘. 도구는 쓰지 마."`를 실행하고 답변에 알림 원문이 있는지 봄.
  - `claude`가 PATH에 없으면 VS Code 확장의 `~/.vscode/extensions/anthropic.claude-code-*/resources/native-binary/claude`를 씀.
- `claude -p` 호출 주의
  - `--allowedTools`는 뒤에 오는 값을 모두 도구 이름으로 읽어 프롬프트를 삼킴(`Error: Input must be provided either through stdin or as a prompt argument`).
  - 프롬프트는 표준입력으로 넘기거나 `--allowedTools=Bash`처럼 `=`로 붙임([Issue #211](https://github.com/yanos0218/AI/issues/211), 2026-10-25).
- PreToolUse 경고 시험
  - 변경을 먼저 `git add`로 스테이징한 뒤 대상 명령을 따로 실행해 경고가 결과에 붙는지 봄. 훅 스크립트는 사본에서 JSON 입력을 파이프로 넣어 출력과 종료 코드도 봄.
- `settings.json` 권한 규칙 편집
  - 자동 모드 분류기가 Claude의 `.claude/settings.json` 권한 규칙 편집을 막고, 승인했다고 말해도 풀리지 않음(2026-10-27, [Issue #230](https://github.com/yanos0218/AI/issues/230)).
  - 사용자가 직접 입력하고 Claude는 넣을 위치와 내용만 제시함.
- 권한 모드를 지정하는 수동 시험
  - 모드 바꾸는 법과 화면에서 현재 표시를 확인하라는 말을 함께 적고, 시험 뒤 세션 기록의 `permissionMode`로 모드를 확인함
  - 2026-12-26 [Issue #347](https://github.com/yanos0218/AI/issues/347) 시험에서 "Auto로 둔다"만 적어 새 대화가 `default` 모드인 채 다시 시험함.
- 확인 창이 떴는지 여부
  - Claude는 화면에 뜬 확인 창을 볼 수 없어 사용자 관찰만 근거임.
  - "못 본 것 같다" 같은 기억에 기댄 결과는 이슈에 약한 근거와 표본 수를 함께 적음(2026-10-27, [Issue #228](https://github.com/yanos0218/AI/issues/228)).
- 시험이 맞게 열렸는지 확인함
  - 새 세션이 시험 폴더에서 열렸는지는 `~/.claude/projects/` 아래에 그 폴더 이름의 기록 폴더가 있는지로 봄(2026-10-21, 원래 저장소에서 열려 시험이 무효였던 사례).
  - 답변에 전역 훅 알림만 있고 저장소 훅 알림이 없으면 훅 실패가 아니라 폴더를 잘못 연 것인지 먼저 의심함.

## `/model` 대화형 시험

`/model <이름>`과 선택기의 enter는 `~/.claude/settings.json`의 기본 모델을 바꿈([models.md](models.md)). 시험이 사용자 설정을 남기지 않게 아래 순서를 지킴.

- 시험 전에 `~/.claude/settings.json`을 스크래치패드에 백업함
- 별칭 환경 변수는 `env -u ANTHROPIC_DEFAULT_OPUS_MODEL -u ANTHROPIC_DEFAULT_SONNET_MODEL`로 뺌
- 끝나면 백업을 되돌리고 `cmp`로 원본과 같은지 확인함

## 세 OS에서 도는 스크립트 쓰기

Windows(Git Bash, bash 5, gawk)에서만 시험하면 Mac(bash 3.2, BSD 도구)에서 조용히 틀림. 2026-09-28~29에 같은 부류 버그 6건([Issue #151](https://github.com/yanos0218/AI/issues/151)·[Issue #154](https://github.com/yanos0218/AI/issues/154)·[Issue #162](https://github.com/yanos0218/AI/issues/162) 등).

- bash 4 이상 전용 문법을 쓰지 않음
  - `mapfile`·`readarray`·`declare -A`·`${var,,}` 금지.
  - `set -u`에서 빈 배열은 `${a[@]+"${a[@]}"}`로 펼침.
- GNU 전용 옵션을 쓰지 않음
  - `sed -i`(인자 없이), `stat -c`, `date -d`, `readlink -f`, `grep -P` 금지.
  - `awk -v`에 여러 줄 값을 넘기지 않음(BSD awk 오류). 환경변수로 넘기고 `ENVIRON`으로 읽음.
- 파이썬은 이름을 고정하지 않음
  - Mac은 `python` 없이 `python3`만 있음. 훅은 `python` → `python3` 순으로 보고 경로에 `WindowsApps`가 있으면 `-c ''` 실행이 성공할 때만 고름([Issue #303](https://github.com/yanos0218/AI/issues/303), Windows는 `python3`가 실행하면 "Python"만 찍고 종료 코드 49로 실패하는 스토어 별칭, 훅 4개가 어겨 알림·상태줄이 조용히 꺼진 사례 [Issue #253](https://github.com/yanos0218/AI/issues/253)), 도구와 스킬 스크립트는 `python3`·`python` 중 `-c 'import sys'`가 실제로 성공하는 것을 고름([tools/install.sh](../tools/install.sh)의 `PY=` 줄과 같은 방식, 이름 순서만 믿는 `command -v python3 || command -v python`은 금지, [Issue #255](https://github.com/yanos0218/AI/issues/255)). [tests/test-python-pick.sh](../tests/test-python-pick.sh)가 그 줄이 다시 생기는지와 가짜 스토어 별칭이 앞서도 도구가 도는지를 확인함.
  - 형식 검사 훅(`format-guard`·`md-format-check`)은 고를 파이썬이 없으면 막지 않고 `additionalContext`·`systemMessage`로 건너뜀을 알림([Issue #305](https://github.com/yanos0218/AI/issues/305)), 같은 시험이 확인함.
- 파이썬 3.7 이상 전용 기능을 쓰지 않음
  - Rocky Linux 8 기본 3.6.8에서 `sys.stdout.reconfigure`, `datetime.fromisoformat`, `subprocess.run(capture_output=)`, `dataclasses`, `from __future__ import annotations`가 없음([Issue #202](https://github.com/yanos0218/AI/issues/202)).
  - 출력 인코딩은 `reconfigure`가 없으면 `io.TextIOWrapper`로 감쌈([tools/settings_merge.py](../tools/settings_merge.py) `utf8_stdio`), 훅 셸 입구는 `PYTHONIOENCODING=utf-8`을 지정함.
  - CI 러너는 모두 3.7 이상이라 3.6 실행은 CI가 못 잡음. 대신 lint 작업이 `vermin --target=3.6-`로 훅·도구(`base/hooks`·`tools`·`tests`·`drafts/hooks`·`.claude/hooks`)의 3.7 이상 전용 기능을 정적으로 막음([Issue #219](https://github.com/yanos0218/AI/issues/219) 2026-10-26, 스킬 스크립트는 3.6 건너뜀 처리라 제외). 파이썬 관련 변경 뒤에는 RHEL 8 계열 기기에서 `tests/test-install-merge.sh`와 `tests/test-hooks-py.sh`를 직접 돌림.
  - `tests/test-hooks-py.sh`의 입력 도우미는 `python3 -c`에 한글을 실어 3.6에서 `LC_ALL=C`로는 실행되지 않음(명령줄 해석 실패, 훅 결함 아님), `LC_ALL=C.UTF-8`로 돌림.
  - 예외는 `usage-dashboard`의 `fromisoformat`, Linux 제외 대상이라 그대로 둠.
  - [tests/test-live-status.sh](../tests/test-live-status.sh)의 캐시 만료 판정 구간은 3.6에서 "건너뜀"으로 표시하고 나머지는 그대로 시험함([Issue #213](https://github.com/yanos0218/AI/issues/213)).
- 빈 글롭은 `shopt -s nullglob`으로 건너뜀
  - 폴더가 비면 글롭이 문자 그대로 넘어감.
- 임시 경로를 네이티브 프로그램에 직접 넘기지 않음
  - Windows Git Bash의 `/tmp/...`는 네이티브 파이썬·node가 못 찾음(2026-10-25, 실시간 현황 시험에서 `FileNotFoundError`, [Issue #213](https://github.com/yanos0218/AI/issues/213)).
  - 파일 입출력은 셸 리다이렉트로 하고, node처럼 경로를 인자로 받는 것에는 `cygpath -m`을 거침.
- 서버를 띄우는 파이썬은 이름 조회에 기대지 않음
  - 표준 `HTTPServer`는 바인드 때 `getfqdn`(역방향 DNS 조회)을 불러, DNS가 없는 macOS 러너에서 서버가 뜨기 전에 멈춤(같은 날, 파이썬 3.15).
  - 127.0.0.1 전용 서버는 `socketserver.TCPServer.server_bind`만 쓰고, 시험은 `socket.getfqdn`을 예외로 바꿔 놓고 열어 봄.
- 새 시험 스크립트는 푸시 전에 CI 환경 차이를 먼저 의심함
  - 처음 CI에 올라가는 시험은 로컬 Mac에서 통과해도 Windows 경로·DNS·최신 파이썬에서 실패할 수 있음.
  - 시작 실패는 서버 로그·프로세스·포트를 시험 출력에 남겨 한 번에 원인을 보게 함.

## 설치는 커밋 뒤에

- `base/`를 바꾼 뒤 `bash tools/install.sh`는 커밋한 다음에 돌림
  - 설치 스크립트는 커밋된 `base/` 트리 해시를 버전 표시 파일 3행에 기록함.
  - 커밋 전에 설치하면 다음 세션에 거짓 "설정이 낡았습니다" 알림이 뜸(2026-09-29, [Issue #150](https://github.com/yanos0218/AI/issues/150) 반영 중 발견).
- 설치 뒤에는 `bash tools/check-install.sh`로 대조함.
- Windows에서 설치·시험이 유난히 느리면(`install.sh` 3분 이상) 보안 프로그램의 파일시스템 필터 드라이버를 먼저 의심함
  - `fltmc filters`로 서드파티 필터를 확인하고, `/usr/bin/true` 50회 반복 시간(정상 약 8초)으로 재 봄.
  - 2026-10-24 AhnLab Safe Transaction 중지로 28초가 8초가 됨(Defender 예외는 무효, [Issue #206](https://github.com/yanos0218/AI/issues/206)).

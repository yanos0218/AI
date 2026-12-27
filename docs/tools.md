# 자동화·검사 도구

`tools/`, `tests/`, `.claude/`, `.github/`의 파일별 설명. [README](../README.md)에서 분리함([Issue #378](https://github.com/yanos0218/AI/issues/378)). 시험이 확인하는 것은 [testing.md](testing.md), 훅이 도는 시점은 [operating-flow.md](operating-flow.md#훅이-도는-시점).

| 경로 | 무엇 |
| --- | --- |
| [tools/bootstrap.sh](../tools/bootstrap.sh) | 신규 기기용 단일 명령 설치<br>저장소를 `~/claude-config`에 clone(있으면 pull) 후 `install.sh` 자동 실행 |
| [tools/install.ps1](../tools/install.ps1) | Windows 첫 설치<br>bash·git·python 없이 PowerShell 한 줄로 시작, 갖춰지면 `install.sh`로 훅까지 병합<br>시험 [.sh](../tests/test-install-ps1.sh)·[.ps1](../tests/test-install-ps1.ps1) |
| [tests/sandbox/](../tests/sandbox/README.md) | 깨끗한 Windows 확인용 Sandbox 설정 파일과 순서표<br>설치 흐름과 Python 없는 PC를 사람이 직접 돌려 봄 |
| [tools/install.sh](../tools/install.sh) | `base/` → `~/.claude` 설치 (멱등, settings 병합, `--dry-run`). 기기 3대 공통 |
| [tests/test-skill.sh](../tests/test-skill.sh) | 스킬 발동 시험<br>시나리오 저장소에 넣고 새 세션으로 실행, 발동·비용 추출 (기본 Sonnet) |
| [tests/test-agent.sh](../tests/test-agent.sh) | 에이전트 발동 시험<br>같은 폴더 에이전트 전부를 `--agents`로 넘겨 새 세션으로 실행, 위임 대상·에이전트 안 도구 호출·훅 차단·토큰 추출 |
| [tools/pack.sh](../tools/pack.sh) | ①의 스킬을 웹 업로드용 zip으로 (zip 없으면 python 폴백)<br>웹 Project instructions용 합본 `dist/claude-md-web.md`도 만듦(조사 규칙 요약 + 전역 지침 + 분리 파일 부록)<br>시험 [tests/test-pack-web.sh](../tests/test-pack-web.sh) |
| [tools/check-docs.sh](../tools/check-docs.sh) | 문서 줄 수 상한과 필수 파일 검사 (CI와 로컬 공용)<br>[tools/check-doc-sync.py](../tools/check-doc-sync.py)를 불러 문서 갱신 누락(존재·깨진 참조·개수)도 검사 |
| [tools/check-doc-sync.py](../tools/check-doc-sync.py) | 문서 갱신 누락 검사<br>도구·훅·스킬·에이전트·문서가 README·operating-flow에 있는지, 문서 속 경로가 실제로 있는지, 개수 표기가 맞는지 |
| [tools/check-install.sh](../tools/check-install.sh) | 설치본 `~/.claude`가 `base/`와 같은지, 프로젝트마다 쌓인 권한·설정 이력은 무엇인지 보고 |
| [tools/ci-wait.sh](../tools/ci-wait.sh)<br>[tests/test-ci-wait.sh](../tests/test-ci-wait.sh) | 푸시한 커밋의 CI를 끝까지 기다려 통과 여부를 한 줄로 보고<br>push·pull_request 실행만 세고 0건은 미검증(종료 코드 2), 시험은 가짜 `gh`로 판정 규칙 확인 |
| [tools/ci-test.sh](../tools/ci-test.sh)<br>[tests/test-ci-test.sh](../tests/test-ci-test.sh) | CI에서 시험을 감싸 걸린 시간을 출력<br>60초마다 실행 중인 프로세스 목록을 남김 |
| [tools/ci-scope.sh](../tools/ci-scope.sh)<br>[tests/test-ci-scope.sh](../tests/test-ci-scope.sh) | CI에서 설치·훅 시험이 필요한지 바뀐 파일로 판정<br>`docs/`와 루트 `.md`만 바뀌면 생략 |
| [tools/settings_merge.py](../tools/settings_merge.py) | `install.sh`·`check-install.sh`가 쓰는 settings.json 병합·대조 규칙<br>사용자 값 보존, 변경 시 백업 |
| [tests/test-install-merge.sh](../tests/test-install-merge.sh) | 설치 병합 시험<br>임시 폴더에서 사용자 allow·훅·고친 스킬이 보존되고 백업되는지, 재실행·`--dry-run` 결과 확인 |
| [tools/measure-model.sh](../tools/measure-model.sh) | 모델별 구독 한도 소모 측정<br>같은 읽기 전용 작업을 모델마다 돌려 5시간·주간 한도 사용률과 정답률 비교, 한도를 쓰므로 실행 전 확인 |
| [tools/eng-scan.py](../tools/eng-scan.py) | 대화 기록에서 영어로 쓴 설명 비율 측정([docs/models.md](models.md)) |
| [tools/reco-scan.py](../tools/reco-scan.py) | 대화 기록의 "다음 추천" 문단이 이슈 댓글을 읽고 쓴 것인지 셈([Issue #373](https://github.com/yanos0218/AI/issues/373)) |
| [tools/measure-model.py](../tools/measure-model.py) | `measure-model.sh`가 부르는 측정 결과 집계 |
| [tests/test-repo-hooks.sh](../tests/test-repo-hooks.sh)<br>[tests/test-hooks-py.sh](../tests/test-hooks-py.sh)<br>[tests/test-python-pick.sh](../tests/test-python-pick.sh)<br>[tests/test-pdf2md.sh](../tests/test-pdf2md.sh)<br>[tests/test-session-start-check.sh](../tests/test-session-start-check.sh)<br>[tests/test-format-guard.sh](../tests/test-format-guard.sh)<br>[tests/test-handoff-stale-check.sh](../tests/test-handoff-stale-check.sh)<br>[tests/test-git-guardrails.sh](../tests/test-git-guardrails.sh)<br>[tests/test-notify.sh](../tests/test-notify.sh)<br>[tests/test-live-status.sh](../tests/test-live-status.sh)<br>[tests/test-doc-drift.sh](../tests/test-doc-drift.sh)<br>[tests/test-reco-hint.sh](../tests/test-reco-hint.sh)<br>[tests/test-parent-hint.sh](../tests/test-parent-hint.sh)<br>[tests/test-close-check.sh](../tests/test-close-check.sh)<br>[tests/test-subissue-check.sh](../tests/test-subissue-check.sh)<br>[tests/test-live-idle.sh](../tests/test-live-idle.sh)<br>[tests/test-statusline.sh](../tests/test-statusline.sh)<br>[tests/test-python-check.sh](../tests/test-python-check.sh)<br>[tests/test-secret-read-check.sh](../tests/test-secret-read-check.sh)<br>[tests/test-comment-heading.sh](../tests/test-comment-heading.sh) | 훅·스크립트 시험<br>시험별로 확인하는 것은 [docs/testing.md](testing.md#훅-시험) |
| [tools/fingerprint.sh](../tools/fingerprint.sh) | 기기 지문<br>반응에 영향을 주는 값(설치 버전·설치본 최신 여부·모델·effort·CLI·확장·5.6 별칭 요구 버전 충족 여부·memory 수 등)을 줄마다 [공통](같아야 함)·[기기별](달라도 정상)로 표시해 출력<br>`--common`으로 [공통] 줄만 뽑아 기기끼리 `diff` |
| [tools/check-cram.sh](../tools/check-cram.sh)·[base/hooks/check-cram.py](../base/hooks/check-cram.py) | 목록 줄바꿈 규칙(콜론·em-dash 크램) 검사<br>한 단어 필드명 + 서술문 아닌 값은 필드 나열로 보고 통과<br>`--staged`로 커밋 전 자동 검사, `--add-exception`으로 오탐 예외 등록<br>파일 모드는 호출 폴더 기준 상대 경로를 읽고 못 읽는 파일은 종료 코드 2, 시험 [tests/test-check-cram.sh](../tests/test-check-cram.sh)(Issue #350) |
| [.claude/hooks/](../.claude/hooks/) | 저장소 전용 훅<br>`baseline-guard.sh`, `close-check.sh`, `subissue-check.sh`, `comment-heading.sh`, `pre-commit-check.sh`, `handoff-stale-check.sh`, `session-end-check.sh`<br>언제 돌고 무엇을 하는지는 [docs/operating-flow.md](operating-flow.md#훅이-도는-시점) |
| [.github/workflows/lint.yml](../.github/workflows/lint.yml) | push마다(그리고 주 1회) markdownlint·shellcheck·문서 상한 검사와 세 운영체제 시험 |
| [.github/workflows/issue-format-check.yml](../.github/workflows/issue-format-check.yml) | 이슈 본문·댓글이 올라오면 라벨별 필수 헤딩과 목록 줄바꿈 규칙을 검사해 위반을 댓글과 라벨로 알림 |
| [.github/workflows/close-verify.yml](../.github/workflows/close-verify.yml) | 완료로 닫힌 이슈에 미검증이 남아 있으면 다시 엶 |
| [.github/workflows/release.yml](../.github/workflows/release.yml) | 태그 push 시 [.github/release-notes/](../.github/release-notes/) 노트로 Release 생성 |
| [.github/dependabot.yml](../.github/dependabot.yml) | 워크플로가 쓰는 액션 버전 업데이트 |

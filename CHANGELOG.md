# Changelog

형식은 [Keep a Changelog](https://keepachangelog.com/ko/1.1.0/), 버전은 [docs/versioning.md](docs/versioning.md).
**최근 3개 릴리즈 + `[Unreleased]`만 남기고 이전 이력은 지운다**

- 릴리즈마다 [GitHub Releases](https://github.com/yanos0218/AI/releases)에 같은 내용이 있어 중복 관리를 피함(예: `gh release view v0.5.0`)

## [Unreleased]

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

## [0.18.5] - 2026-11-07

### Fixed

- `git-guardrails` 훅이 다른 낱말의 일부인 `git`·`push`에도 확인(ask)을 띄우던 오탐 수정([Issue #277](https://github.com/yanos0218/AI/issues/277))
  - `digit push`, `legit reset --hard`, `my_git push`처럼 `git` 앞에 영숫자·`_`가 붙은 낱말과 `push-to-checkout`, `pushall`처럼 `push`로 시작하는 다른 낱말은 통과
  - 줄바꿈·탭은 JSON에서 `\n`·`\r`·`\t`로 들어오므로 그 바로 뒤의 `git`(여러 줄 명령의 둘째 줄)은 계속 판정함
  - 따옴표·heredoc 본문은 판정에서 빼지 않음(`bash -c '...'`·`bash <<EOF`로 실행되는 명령을 놓치기 때문), 본문 속 문구 오탐은 문서 규칙으로 줄임
  - `tools/test-git-guardrails.sh`에 ask 14건·통과 8건 추가(여러 줄 명령 회귀 시험 포함)
- [docs/issue-format.md](docs/issue-format.md)에 이슈·댓글 본문은 Write 도구로 파일을 만들어 `--body-file`로 올린다는 규칙 추가([Issue #277](https://github.com/yanos0218/AI/issues/277))
  - 명령 본문(heredoc)에 위험 명령 예시 문장이 들어 있으면 훅이 실제 실행으로 오인해 질문을 띄움
- `tools/test-format-guard.sh`가 Windows(Git Bash)에서 본문 파일 시험 6건을 항상 실패하던 문제 수정([Issue #275](https://github.com/yanos0218/AI/issues/275))
  - 시험의 임시 폴더 `/tmp/...`는 Git Bash 가상 경로라 훅의 Windows 파이썬이 본문 파일을 열지 못했음
  - `cygpath`가 있으면 임시 폴더를 `C:/...` 꼴로 바꿔 훅 입력에 넣음(훅은 바꾸지 않음), 없는 Mac·Linux는 그대로
  - Windows에서 `통과 60 / 실패 6`이던 것이 `통과 66 / 실패 0`

- `tools/check-install.sh`의 PROGRESS §0 설치 버전 대조와 저장소 훅 `progress-stale-check.sh`가 같은 OS 기기 여러 대를 구분하지 못하던 문제 수정([Issue #271](https://github.com/yanos0218/AI/issues/271))
  - 표면 이름으로 시작하는 첫 행만 보던 것을 `Windows`·`Windows(패키지 설치 PC)`처럼 같은 표면의 행을 모두 보도록 바꿈
  - 행 전체에서 부분 문자열로 찾던 것을 "설치된 것" 칸의 첫 백틱 값과 정확히 비교하도록 바꿈(`v0.18.4`가 `v0.18.4-11-g9cd1d29`에 일치하던 것을 막음)
  - `tools/test-progress-stale-check.sh`에 여러 행·앞부분만 같은 버전 사례 6건 추가, `check-install.sh`도 `PROGRESS_FILE`로 시험함

- `git-guardrails` 훅이 하위 명령 뒤에 다른 인자가 끼거나 긴 옵션을 쓴 위험 명령을 확인 없이 통과시키던 문제 수정([Issue #269](https://github.com/yanos0218/AI/issues/269))
  - `reset`·`clean`·`branch`·`checkout`·`tag`를 하위 명령 바로 뒤 옵션이 아니라 같은 명령 조각(`;`·`&`·`|` 전까지) 안의 인자로 판정함
  - 새로 확인(ask)이 뜨는 형태는 `reset HEAD~1 --hard`, `clean -n -f`·`--force`, `branch --delete --force`·`-d -D`·`-df`, `checkout HEAD -- .`, `tag --delete`
  - 인자 60개가 낀 판정과 `reset` 300번이 든 입력도 0.14초 이내(Windows Git Bash), 오탐 방지 사례(`branch -d x`, `tag -a v1 -m x`, `clean -n` 등)는 통과
  - `tools/test-git-guardrails.sh`에 ask 15건·통과 12건·시간 2건 추가
- 형식 검사 훅(`format_check.py`)이 옵션이 낀 `git commit`의 본문을 검사하지 않던 문제 수정([Issue #270](https://github.com/yanos0218/AI/issues/270))
  - `git -C "공백 경로" commit`, `git -c 키=값 commit`, `git --no-pager commit`처럼 `git`과 `commit` 사이에 전역 옵션이 끼면 위반 본문이 통과하던 것을 막음
  - `doc_drift.py`와 같은 옵션 집합(`-C` 따옴표 경로 포함, `-c 값`, `--no-pager`, `--no-optional-locks`)을 건너뜀
  - `tools/test-format-guard.sh`에 옵션이 낀 커밋 10건 추가
- `git-guardrails` 훅이 `git`과 하위 명령 사이에 전역 옵션이 낀 위험 명령을 확인 없이 통과시키던 문제 수정([Issue #268](https://github.com/yanos0218/AI/issues/268))
  - `git -C 경로 push`, `git -c 키=값 push`, `git --no-pager push`, `git -C 경로 reset --hard` 등 7종 판정이 모두 확인(ask)을 띄움
  - 값을 받는 옵션(`-C`·`-c`·`--git-dir` 등)과 따옴표 경로를 건너뛰고 하위 명령을 찾음, 새 훅 판정은 0.14초(Windows Git Bash)
  - `tools/test-git-guardrails.sh`에 옵션이 낀 형태 17건·통과해야 할 형태 6건·긴 옵션 나열 시간 2건 추가, `GG_HOOK` 환경변수로 다른 훅 파일을 시험할 수 있음

### Changed

- `tools/check-docs.sh`가 문서 형식 검사(`format_check.py scan md`)도 함께 돌림([Issue #274](https://github.com/yanos0218/AI/issues/274))
  - `check-docs.sh` 통과만 보고 push했다가 CI의 형식 검사(번호 인접)에서 실패하던 빈틈을 막음
  - 대상 목록(`docs/*.md`·README·CHANGELOG·`drafts/*.md`)은 이 스크립트가 유일한 정의, `lint.yml`의 별도 형식 검사 단계는 삭제하고 `check-docs.sh` 단계가 대신함
  - 기존 파이썬 선택 로직을 재사용하고 대상이 0개이거나 파이썬이 없으면 실패 처리
- `dev-release` 스킬의 마일스톤 절차 보강([Issue #267](https://github.com/yanos0218/AI/issues/267))
  - 이슈 배정이 모두 끝난 뒤 마지막에 마일스톤을 닫도록 순서를 명시함(닫힌 마일스톤은 `gh issue edit`이 못 찾아 실패)
  - 앞 릴리즈에 이미 배정된 이슈는 옮기지 않고, 이미 닫았을 때 다시 여는 방법과 zsh 반복문 주의를 추가함

## [0.18.4] - 2026-11-05

### Added

- 형식 검사 훅(`format_check.py`)에 이슈 번호 인접 검사 추가([Issue #264](https://github.com/yanos0218/AI/issues/264))
  - `#242는`처럼 번호 바로 뒤에 한글·영문이 붙으면 GitHub이 링크로 바꾸지 않아, 이슈·PR·릴리즈·커밋 본문과 음슴체 대상 `.md`에서 막음
  - 링크 주소·URL·백틱·따옴표 속 글자는 보지 않음, 과거 이슈 본문 35건과 커밋 11줄은 그대로 둠

### Changed

- `tools/eng-scan.py`가 파일 줄 번호 목록과 `file://` 안내 문장을 영어 설명으로 세던 오탐을 제거함([Issue #266](https://github.com/yanos0218/AI/issues/266))
  - 영어 우세 24건이 20건으로 줄고 비율은 1.8%에서 1.5%로 정정됨
- 전역 지침 `base/claude-md/CLAUDE.md`를 10,734바이트에서 9,292바이트로 줄임([Issue #242](https://github.com/yanos0218/AI/issues/242))
  - 사고 날짜·이슈 근거 괄호 9곳과 §8 사례 줄을 덜어냄(규칙 문장은 그대로, 이유는 `docs/decisions.md`와 이슈에 있음)
  - §5 서브에이전트 세부(전용 에이전트·모델 값, Sonnet 지정, 병렬 위임 파일 분리)를 `base/claude-md-details/subagents.md`로 분리하고 본문에는 읽으라는 한 문장만 둠
  - 목록 항목 두 개가 줄바꿈 없이 붙어 있던 4곳을 분리

## [0.18.3] - 2026-11-05

### Fixed

- heredoc 가림 순서 오류를 `verifier-guard`·`doc-drift-check`에도 수정([Issue #263](https://github.com/yanos0218/AI/issues/263))
  - `hooklib.mask_command` 추가, `verifier_guard.py`·`doc_drift.py`·`hooklib.command_words`·`bulk_read_log.py`가 사용
  - 따옴표 밖의 `<<`만 연산자로 보고 구분자는 원문에서 읽으며, 본문 속 짝 없는 따옴표가 뒤의 판정을 흐트러뜨리지 않음
  - 고쳐진 증상
    - heredoc 본문의 `>`를 파일 쓰기로 보고 `verifier-guard`가 deny하던 오탐
    - heredoc 본문의 `git commit`을 실제 커밋으로 보던 `doc-drift-check`의 오탐
    - 짝 없는 따옴표가 든 heredoc 뒤의 `> 파일`을 `verifier-guard`가 허용하던 누락
  - `tools/test-hooks-py.sh`(통과 50 / 실패 0)·`tools/test-doc-drift.sh`(통과 28건)에 시험 추가, 수정 전 훅으로는 4건 실패 확인
- `bulk-read-log` 훅이 정상 조회를 대량 조회로 오탐하던 문제 수정([Issue #262](https://github.com/yanos0218/AI/issues/262))
  - `--limit` 단독 기준을 20에서 100으로 올림(세션 시작의 `gh issue list --limit 50` 제외)
  - 결과를 파일로 저장하는 명령(`> 파일`, `>> 파일`)은 제외, `2>&1`·`> /dev/null`은 파일 저장으로 보지 않음
  - 따옴표 heredoc(`<<'EOF'`) 본문 속 글을 명령으로 보던 순서 오류 수정(`quote_mask`가 먼저 돌아 `EOF`를 지움)
  - `tools/test-hooks-py.sh`에 케이스 10개 추가(통과 42 / 실패 0, 수정 전 훅으로는 5건 실패 확인)
- `md-format-check` 훅의 문장형 종결 검사가 "있다(근거)", "하나다 —", "~다," 꼴을 놓치던 문제 수정([Issue #261](https://github.com/yanos0218/AI/issues/261))
  - 정정 전 docs에서 기존 식은 0줄, 보강한 식은 55줄 적발, 조사 "마다"는 제외
  - `tools/test-format-guard.sh`에 케이스 4개 추가(통과 48 / 실패 0)
  - CI `lint` job에 `format_check.py scan md` 단계 추가, Edit·Write를 거치지 않은 쓰기와 기존 위반을 사후에 잡음
- `tools/` 스크립트 11개, `drafts/hooks/notify.sh`, `base/skills/live-status/scripts/live.sh`가 이름만 보고 `python3`를 골라 Windows의 Microsoft Store 별칭(출력 "Python", 종료 코드 49)에 걸리던 문제 수정([Issue #255](https://github.com/yanos0218/AI/issues/255))
  - `tools/install.sh`처럼 `python3`·`python` 중 `-c 'import sys'`가 실제로 성공하는 것을 고름
  - `tools/test-python-pick.sh` 추가, 이름 순서만 믿는 줄이 남았는지 정적으로 확인하고 가짜 별칭을 앞에 둔 채 `check-cram.sh`·`check-docs.sh`를 실행함, CI `설치 병합 시험` job에 등록
- `tools/install.ps1`이 설치 뒤 다시 시작하는 방법을 알리지 않아 생기던 문제 2건에 안내 추가([Issue #258](https://github.com/yanos0218/AI/issues/258), [Issue #259](https://github.com/yanos0218/AI/issues/259))
  - Git·Python을 이번 실행에서 설치했으면 Claude Code와 터미널 창을 모두 닫고 새 창에서 시작하라고 안내함(같은 창은 새 PATH를 몰라 `python`이 Store 별칭으로 잡힘)
  - Claude Code 세션 안(`CLAUDECODE=1`)에서 Git Bash 없이 시작한 경우 그 세션의 명령이 `git-guardrails` 훅 실패로 막힐 수 있다고 경고함
  - [docs/install.md](docs/install.md) 주의에 같은 내용 추가

### Changed

- [docs/testing.md](docs/testing.md)와 [docs/os-differences.md](docs/os-differences.md)의 파이썬 선택 규칙을 "실행 확인 후 선택"으로 정정(도구는 `python3`→`python` 이름 순서였음)
- 읽기 차단 서술 정정([Issue #228](https://github.com/yanos0218/AI/issues/228), [Issue #231](https://github.com/yanos0218/AI/issues/231))
  - [docs/install.md](docs/install.md)는 "작업 폴더 밖 읽기가 막힘"을 `Read` 도구 한정으로 고치고 대화형 `Bash`는 막히지 않는다고 적음
  - [docs/review-vs-official.md](docs/review-vs-official.md)에 Windows 2.1.318 대화형 재현(2026-11-04)과, 공식 문서가 읽기 전용 `Bash` 명령도 이 설정의 영향 대상으로 적고 있어 어긋난다는 점을 추가
  - [docs/HANDOFF.md](docs/HANDOFF.md)의 남은 재시험에서 Windows를 뺌

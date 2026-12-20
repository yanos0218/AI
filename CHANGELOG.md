# Changelog

형식은 [Keep a Changelog](https://keepachangelog.com/ko/1.1.0/), 버전은 [docs/versioning.md](docs/versioning.md).
**최근 3개 릴리즈 + `[Unreleased]`만 남기고 이전 이력은 지운다**

- 릴리즈마다 [GitHub Releases](https://github.com/yanos0218/AI/releases)에 같은 내용이 있어 중복 관리를 피함(예: `gh release view v0.5.0`)

## [Unreleased]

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

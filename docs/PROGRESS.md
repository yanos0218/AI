# claude-config 진행 보드 (PROGRESS)

> "지금 어디까지 됐고, 다음에 뭘 할지"를 이 문서 하나로 추적함. kolo_pwa `docs/PROGRESS.md`와 같은 역할.
>
> **역할 분리**
>
> - 이 문서 = **자산 현황 + 배포 상태** (살아있는 표, 계속 갱신). 할 일·완료 이력은 Issues
> - [HANDOFF.md](HANDOFF.md) = **새 세션이 처음 읽는 입구** (목적, 지금 상태, 문서 지도, 핵심 원칙)
> - [decisions.md](decisions.md) = **굳어진 결정 사항** (주제별)
> - [README.md](../README.md) = **무엇이 왜 이렇게 만들어졌는지** (구조, 설치, 검토표)
> - git log = 완료된 변경 이력
>
> **업데이트 규칙**: §0 표는 자산 단계·배포 여부가 바뀔 때 갱신함. 새 할 일은 `gh issue create --label task`로. 세션이 끝날 때 이 표와 HANDOFF "지금" 절을 같이 갱신함.
>
> **크기 규칙 ([Issue #49](https://github.com/yanos0218/AI/issues/49), 2026-09-08; 범위 조정 [Issue #11](https://github.com/yanos0218/AI/issues/11) 2026-09-12)**: 이 파일은 **§0 자산 현황 표**만 담음. 할 일·발견한 문제·완료 이력은 전부 GitHub Issue로 관리함(라벨 `task`/`bug`, open/closed로 진행 상태 구분).

---

## 0. 자산 현황 — 단계와 배포 상태

모든 자산(지침·스킬·훅·설정)은 아래 네 단계 중 하나에 있음. 단계는 **앞으로만** 감. 뒤로 가야 하면(기본에서 문제 발견) 기본 영역은 그대로 두고 수정안을 `drafts/`에 만들어 다시 검증함.

| 단계 | 뜻 | 있는 곳 |
| --- | --- | --- |
| 계획 | 하기로 했지만 파일이 없음 | GitHub Issue(`task` 라벨)만 |
| 초안 | 파일은 있지만 시험 전 | `drafts/` |
| 검증 | 시험 진행 중, 결과는 해당 이슈 댓글에 | `drafts/` |
| 기본 | 시험 통과 + 사용자 반영 요청 → 승격 커밋 | `base/` |

"기본"이 되면 끝이 아니라 **배포**(어느 표면에 실제로 설치됐는가)와 **관리**([Issue #42](https://github.com/yanos0218/AI/issues/42) 정기 점검 대상)가 따라옴. 시험·승격 이력은 각 행의 이슈에 있음.

### 표면별 설치 버전

설치할 때 이 표만 고침. 아래 자산 표의 칸은 이 버전 기준임(2026-09-29 git 기록으로 계산, [#168](https://github.com/yanos0218/AI/issues/168)).

- 버전 표기
  - 릴리즈 태그 기준 `git describe` 값 하나만 씀(예: `v0.13.1-8-gca8f24e` = v0.13.1 이후 8커밋, 커밋 ca8f24e)
  - `tools/install.sh`가 끝에 적을 값을 출력하고, `tools/check-install.sh`가 이 행과 설치 버전 파일을 대조함([#180](https://github.com/yanos0218/AI/issues/180))
  - 같은 OS 기기가 여럿이면 `표면(기기 이름)` 행을 따로 두고, "설치된 것" 칸 첫 백틱 값에 그 기기 버전만 씀(대조는 이 값과 정확히 비교, [#271](https://github.com/yanos0218/AI/issues/271))

| 표면 | 설치된 것 | 설치일 | 다음 |
| --- | --- | --- | --- |
| Windows | `v0.18.6-13-g4ce0937`(2026-12-05 `tools/install.sh`로 설치, `check-install.sh` 일치, `pdf-extract` 내려받기 위치 수정 [#315](https://github.com/yanos0218/AI/issues/315), 이전 설치분의 반영: Python이 없을 때 형식 검사 알림 [#305](https://github.com/yanos0218/AI/issues/305), 한글 경로 검사 [#306](https://github.com/yanos0218/AI/issues/306)과 root 홈 설정 기록 [#307](https://github.com/yanos0218/AI/issues/307) 수정 포함, 이전 설치는 `v0.18.5-54-g1887cd7`로 같은 날 설치, 훅의 파이썬 선택이 실행 안 되는 스토어 별칭을 건너뜀 [#303](https://github.com/yanos0218/AI/issues/303), 이전 설치는 `v0.18.5-48-g20cc951`로 같은 날 설치, `pdf-extract` 표 값 질문 수정 [#302](https://github.com/yanos0218/AI/issues/302), 이전 설치는 `v0.18.5-46-g6976537`로 같은 날 `config-update` 설치, `check-install.sh` 일치, `pdf-extract` 깨진 쪽·2단·출력 폴더·스캔본 오판 수정 [#297](https://github.com/yanos0218/AI/issues/297)·[#298](https://github.com/yanos0218/AI/issues/298)·[#299](https://github.com/yanos0218/AI/issues/299)·[#300](https://github.com/yanos0218/AI/issues/300) 등 반영, 이전 설치는 `v0.18.4-29-ga4365dd`로 2026-11-07 `config-update` 설치, `git-guardrails` 낱말 경계 오탐 수정 [#277](https://github.com/yanos0218/AI/issues/277), 이전 설치는 `v0.18.4-24-g7b78dd9`로 `v0.18.4-11-g9cd1d29` 이후 `base/` 변경 없음, 직전 기록 `v0.18.4-11`은 실제 설치본이 `v0.16.0-66-g46dfc54`여서 바로잡음, v0.18.4 이후 `git-guardrails` 옵션이 낀 위험 명령 판정 [#268](https://github.com/yanos0218/AI/issues/268), 인자가 낀 위험 명령 판정 [#269](https://github.com/yanos0218/AI/issues/269), 형식 검사 훅 옵션이 낀 `git commit` 본문 검사 [#270](https://github.com/yanos0218/AI/issues/270), 이전 설치는 `v0.18.4-9-g2e89110`·`v0.18.4-7-g4d8441d`, 그 전은 `v0.16.0-66-g46dfc54`로 v0.16.0 이후 전역 지침 3건 [#224](https://github.com/yanos0218/AI/issues/224), `language: korean` 추가 [#223](https://github.com/yanos0218/AI/issues/223), `dev-release` Release 제목 확인 [#221](https://github.com/yanos0218/AI/issues/221), 문서 낡음 훅 승격·Windows 경로 수정 [#219](https://github.com/yanos0218/AI/issues/219), `auditor` Haiku화·전역 지침 세부 규칙 분리 [#236](https://github.com/yanos0218/AI/issues/236)) | 2026-12-05 | 해당 없음(최신 설치) |
| Windows(두 번째 PC) | `v0.18.4-16-g5d82940`(내려받은 저장소에서 `tools/install.sh`로 설치해 저장소 기반이 됨, [#268](https://github.com/yanos0218/AI/issues/268)·[#269](https://github.com/yanos0218/AI/issues/269)·[#270](https://github.com/yanos0218/AI/issues/270)·[#271](https://github.com/yanos0218/AI/issues/271) 수정 포함, 이전 설치는 `v0.18.4` 패키지 설치로 개발 PC와 다른 깨끗한 Windows에서 `tools/install.ps1` 한 줄 설치, winget v1.2 실패로 Git·Python 직접 설치, 설치 끝 안내 문구와 새 창 세션 정상 확인 [#258](https://github.com/yanos0218/AI/issues/258)·[#259](https://github.com/yanos0218/AI/issues/259)) | 2026-11-07 | 기본 권한 모드 새 세션에서 `git -C` 확인 질문 시험 완료([#268](https://github.com/yanos0218/AI/issues/268), Bash·PowerShell 모두 질문 표시와 거절 시 차단 확인, 자동 모드는 [#273](https://github.com/yanos0218/AI/issues/273)에서 재확인) |
| Mac mini | `v0.18.6-58-g4a93104`(2026-12-20 `tools/install.sh`로 설치, `check-install.sh` 일치, 따옴표 안 줄바꿈 뒤의 위험 옵션 확인 [#338](https://github.com/yanos0218/AI/issues/338) 반영, 이전 설치는 `v0.18.6-48-gf4f18e5`로 2026-12-20 `tools/install.sh`로 설치, `check-install.sh` 일치, 확인 창의 스크립트 표시 수정 [#329](https://github.com/yanos0218/AI/issues/329) 반영, 이전 설치는 `v0.18.6-43-gde13474`로 2026-12-20 `tools/install.sh`로 설치, `check-install.sh` 일치, 스킬·에이전트의 저장소 이력 제거 [#325](https://github.com/yanos0218/AI/issues/325) 반영, 이전 설치는 `v0.18.6-38-gc9928d9`로 2026-12-20 `tools/install.sh`로 설치, `check-install.sh` 일치, 실행되지 않는 본문의 문구는 거절·안내 [#325](https://github.com/yanos0218/AI/issues/325) 반영, 새 세션에서 거절 뒤 Write로 다시 함을 1회 확인, 이전 설치는 `v0.18.6-36-g63616d7`로 2026-12-20 `tools/install.sh`로 설치, `check-install.sh` 일치, 삭제 확인 훅의 줄 합쳐 읽기 수정 [#325](https://github.com/yanos0218/AI/issues/325) 반영, 이전 설치는 `v0.18.6-29-g1989c0e`로 2026-12-19 `tools/install.sh`로 설치, `check-install.sh` 일치, 훅 버그 3건 [#322](https://github.com/yanos0218/AI/issues/322)·[#323](https://github.com/yanos0218/AI/issues/323)·[#324](https://github.com/yanos0218/AI/issues/324) 반영, 이전 설치는 `v0.18.6-24-g6d54f48`로 같은 날 설치, 브랜치 강제 이동 확인과 문서 읽기 지시 완화 [#325](https://github.com/yanos0218/AI/issues/325) 반영, 이전 설치는 `v0.18.6-22-g54a4385`로 같은 날 설치, GitHub을 안 쓸 때의 훅 간섭 수정 [#326](https://github.com/yanos0218/AI/issues/326) 반영, 이전 설치는 `v0.18.6-18-g6ccb38f`로 같은 날 설치, 삭제 확인 훅 [#320](https://github.com/yanos0218/AI/issues/320)과 설치 백업 [#321](https://github.com/yanos0218/AI/issues/321) 반영, 이전 설치는 `v0.18.5-70-gcaef1d5`로 2026-11-29 다른 저장소 폴더의 `config-update`로 설치, `check-install.sh` 일치, `base/` 변경 없음 [#293](https://github.com/yanos0218/AI/issues/293), 이전 설치는 `v0.18.5-69-g0365260`로 같은 날 `config-update`로 설치, `check-install.sh` 일치, `pdf-extract` 표 값 질문 [#302](https://github.com/yanos0218/AI/issues/302), 파이썬 선택 [#303](https://github.com/yanos0218/AI/issues/303), Python이 없을 때 형식 검사 알림 [#305](https://github.com/yanos0218/AI/issues/305), 한글 경로 검사 [#306](https://github.com/yanos0218/AI/issues/306), root 홈 설정 기록 [#307](https://github.com/yanos0218/AI/issues/307) 수정 포함, 이전 설치는 `v0.18.5-45-gb72c4dc`로 같은 날 설치, `pdf-extract` 스캔본 오판·출력 폴더 `.gitignore` [#300](https://github.com/yanos0218/AI/issues/300), 이전 설치는 `v0.18.5-42-g69c4327`로 `pdf-extract` 한글 2단 순서·표 질문·출력 폴더 [#298](https://github.com/yanos0218/AI/issues/298)·[#299](https://github.com/yanos0218/AI/issues/299), 이전 설치는 `v0.18.5-40-g18412c2`로 `pdf-extract` 2단 문서 단위 판정 [#298](https://github.com/yanos0218/AI/issues/298), 이전 설치는 `v0.18.5-38-g370a6bc`로 `pdf-extract` 실행 명령 [#299](https://github.com/yanos0218/AI/issues/299), 이전 설치는 `v0.18.5-34-g75537d8`로 `pdf-extract` 깨진 쪽·2단 처리 [#297](https://github.com/yanos0218/AI/issues/297)·[#298](https://github.com/yanos0218/AI/issues/298), 이전 설치는 `v0.18.5-27-g3e27c0b`로 문서 낡음 훅 `cd` 반영 [#291](https://github.com/yanos0218/AI/issues/291), 그 앞은 `v0.18.4-28-g958726a`로 v0.18.4 이후 `git-guardrails` 낱말 경계 오탐 [#277](https://github.com/yanos0218/AI/issues/277), `dev-release` 마일스톤 절차 [#267](https://github.com/yanos0218/AI/issues/267), v0.18.3 이후 번호 인접 검사 [#264](https://github.com/yanos0218/AI/issues/264), 전역 지침 줄이기와 `subagents.md` 분리 [#242](https://github.com/yanos0218/AI/issues/242), v0.18.2 이후 heredoc 가림 순서 `mask_command` [#263](https://github.com/yanos0218/AI/issues/263), `bulk-read-log` 오탐 줄이기 [#262](https://github.com/yanos0218/AI/issues/262), `format_check.py` 문장형 종결 정규식 보강 [#261](https://github.com/yanos0218/AI/issues/261), `live-status` 스크립트의 `python` 우선 선택 [#255](https://github.com/yanos0218/AI/issues/255), v0.18.0 이후 `config-update` 패키지 설치 판별 [#248](https://github.com/yanos0218/AI/issues/248), `session-start-check` 패키지 설치 낡음 알림 [#252](https://github.com/yanos0218/AI/issues/252), 훅 4개의 `python` 우선 선택 [#253](https://github.com/yanos0218/AI/issues/253), `install.sh` 버전 기록 환경변수) | 2026-12-19 | 해당 없음(최신 설치)<br>2026-11-30 이 기기만 claude.ai 스킬 동기화 끔([설정](install.md#claudeai-스킬-동기화-끄기-선택-기기별)) |
| Linux(RHEL 계열) | `v0.18.5-64-g67bed81`(2026-11-29 설치, 한글 경로 검사 누락 [#306](https://github.com/yanos0218/AI/issues/306)과 root 홈의 설정 변경 미기록 [#307](https://github.com/yanos0218/AI/issues/307) 수정, 이전 설치는 `v0.18.5-61-g8854cfc`로 같은 날 `config-update`로 설치, `check-install.sh` 일치, 문서 낡음 훅 `cd` 반영 [#291](https://github.com/yanos0218/AI/issues/291), 파이썬 선택 수정 [#303](https://github.com/yanos0218/AI/issues/303), Python이 없을 때 형식 검사 알림 [#305](https://github.com/yanos0218/AI/issues/305) 포함, 파이썬 3.6.8에서 시험 12개 478건 통과 [#292](https://github.com/yanos0218/AI/issues/292), 이전 설치는 `v0.18.4-30-ge1e6e7d`로 2026-11-07 `config-update`로 설치, `git-guardrails` 낱말 경계 오탐 수정 [#277](https://github.com/yanos0218/AI/issues/277), 이전 설치는 `v0.16.0-67-gfcf77aa`로 v0.16.0 이후 전역 지침 3건 [#224](https://github.com/yanos0218/AI/issues/224), `language: korean` 추가 [#223](https://github.com/yanos0218/AI/issues/223), `dev-release` Release 제목 확인 [#221](https://github.com/yanos0218/AI/issues/221), 문서 낡음 훅 기본 승격과 윈도우 경로 수정 [#219](https://github.com/yanos0218/AI/issues/219), `auditor` Haiku화·전역 지침 세부 규칙 분리 [#236](https://github.com/yanos0218/AI/issues/236)) | 2026-11-29 | 남은 미검증 [#292](https://github.com/yanos0218/AI/issues/292), Mac 지문 `diff`([#194](https://github.com/yanos0218/AI/issues/194)), 새 대화형 세션 확인은 2026-10-22 정상, 2026-10-27 대화형 `Bash`가 읽기 차단을 건너뜀([#228](https://github.com/yanos0218/AI/issues/228)), 2026-10-28 새 세션 조사 요청 시험 1회에서 첫 도구 호출이 `research.md` 읽기([#236](https://github.com/yanos0218/AI/issues/236)) |
| 웹(Claude.ai) | 스킬 3개 v0.11.4, Project instructions | 2026-09-19~20, 2026-09-12 | [v0.18.6 Release](https://github.com/yanos0218/AI/releases/tag/v0.18.6) zip 업로드, Project instructions는 `bash tools/pack.sh`가 만드는 합본 `dist/claude-md-web.md`로 갱신([#243](https://github.com/yanos0218/AI/issues/243), 2026-12-05 합본 머지와 조사 규칙 요약 앞세움 [#310](https://github.com/yanos0218/AI/issues/310), 기존 Project 반영은 미확인), 2026-11-30 컷은 스킬 zip 업로드 미반영 |

### 자산별 단계와 배포

칸은 `✓` 최신 / `갱신 대기` 옛 버전이 있음 / `✗` 미설치 / `-` 해당 없음.

| 자산 | 단계 | Windows | Mac mini | Linux | 웹(Claude.ai) | 다음 행동 |
| --- | --- | --- | --- | --- | --- | --- |
| 전역 지침 `base/claude-md/CLAUDE.md` | 기본 (2026-11-05 사고 날짜·이슈 근거 괄호와 §5 서브에이전트 세부(`subagents.md`로 분리)를 덜어 1,442바이트 줄이고 붙은 목록 줄 4곳 수정 [#242](https://github.com/yanos0218/AI/issues/242), 2026-10-28 §5 조사 세부 규칙을 `base/claude-md-details/`로 분리해 약 1.9KB 줄임 [#236](https://github.com/yanos0218/AI/issues/236), 2026-10-26 §4 사용자에게 시킬 명령 표시·§5 추천 전 이슈 최신 댓글 확인·§8 설계 사전 검토 칸 추가 [#224](https://github.com/yanos0218/AI/issues/224), 2026-10-17 §2 큰 작업 끝 점검·§4 CI 대기 추가, 새 세션 전후 2회씩 [#169](https://github.com/yanos0218/AI/issues/169) [#176](https://github.com/yanos0218/AI/issues/176)) | ✓ | ✓ | ✓ | 합본 `dist/claude-md-web.md`로 갱신 대기(2026-12-05 새 Project 시험에서 부록과 조사 규칙 적용 확인, [#310](https://github.com/yanos0218/AI/issues/310)) | - |
| 모듈 규칙 `base/rules/docs-format.md` | 기본 (2026-09-28 이슈·PR 음슴체, 필드 예외 범위) | ✓ | ✓ | ✓ | - | - |
| `settings.example.json` (권한·훅·상태줄·env·기본 모델·effort·응답 언어) | 기본 (2026-09-29 형식 검사·대시보드 훅 등록 [#141](https://github.com/yanos0218/AI/issues/141) [#136](https://github.com/yanos0218/AI/issues/136), 기록 훅 async·`if` 조건 [#147](https://github.com/yanos0218/AI/issues/147), 2026-10-21 모델·effort 고정 키 [#187](https://github.com/yanos0218/AI/issues/187), 2026-10-22 읽기 차단과 허용 폴더 계산 [#195](https://github.com/yanos0218/AI/issues/195) [#205](https://github.com/yanos0218/AI/issues/205), 2026-10-26 `language: korean` [#223](https://github.com/yanos0218/AI/issues/223)) | ✓ | ✓ | ✓ | - | 다른 저장소 폴더에서 연 대화형 세션의 `config-update` 확인 끝남(Windows 2026-10-27 [#195](https://github.com/yanos0218/AI/issues/195), Mac mini 2026-11-29 [#293](https://github.com/yanos0218/AI/issues/293)) |
| 서브에이전트 재귀 차단 `env.CLAUDE_CODE_MAX_SUBAGENT_SPAWN_DEPTH` | 기본 (재귀 시도 차단 실측 2026-09-13 [#75](https://github.com/yanos0218/AI/issues/75)) | ✓ | ✓ | ✓ | - | - |
| git-guardrails 훅 | 기본 (push 차단 확인 2026-09-08, 제한 시간 초과 통과 문제 수정 2026-09-28 [#142](https://github.com/yanos0218/AI/issues/142), 2026-10-24 `onFailure: "block"`과 오류 안전망 [#211](https://github.com/yanos0218/AI/issues/211), 2026-11-07 `git -C`·`-c`·`--no-pager`처럼 옵션이 낀 위험 명령 판정 승격, 시험 `tests/test-git-guardrails.sh` 통과 [#268](https://github.com/yanos0218/AI/issues/268), 2026-11-07 인자가 낀 `reset HEAD~1 --hard`·`clean -n -f`·`branch --delete --force`·`checkout HEAD -- .`·`tag --delete` 판정 추가, 시험 통과·CI 5개 작업 통과 뒤 닫음 2026-11-07 [#269](https://github.com/yanos0218/AI/issues/269)) | ✓ (2026-11-07) | ✓ (2026-11-07) | ✓ (2026-11-07) | - | 자동 모드의 확인 질문 거절 시험은 [#273](https://github.com/yanos0218/AI/issues/273)에서 마침(기본 모드는 Bash·PowerShell 모두 `git -C` push·`branch --delete --force`의 질문 표시와 거절 시 차단을 2026-11-07 확인하고 #268 닫음), `restore`에 인자가 낀 형태와 `alias`·`bash -c` 감싸기는 범위 밖 |
| gh-throttle 훅 | 기본 (병렬 직렬화 실측 2026-09-13 [#74](https://github.com/yanos0218/AI/issues/74), 제한 시간 30초 [#142](https://github.com/yanos0218/AI/issues/142)) | ✓ | ✓ | ✓ | - | - |
| session-start-check 훅(SessionStart) | 기본 (2026-11-04 패키지 설치 낡음 알림 승격, 시험 26건 통과·실제 GitHub 조회 확인 [#252](https://github.com/yanos0218/AI/issues/252)) (설정 낡음 판정 수정 2026-09-28 [#150](https://github.com/yanos0218/AI/issues/150), `tests/test-session-start-check.sh` 15/15) | ✓ | ✓ | ✓ | - | Windows 느린 시각 훅 시간 측정, 패키지 설치 알림은 개발 PC `claude -p` 세션에서 도착 확인(2026-11-04, [#252](https://github.com/yanos0218/AI/issues/252)), 깨끗한 Windows의 터미널 대화형 세션도 알림 도착 확인(2026-11-29, [#290](https://github.com/yanos0218/AI/issues/290)) |
| bulk-read-log 훅(PostToolUse) | 기본 (2026-09-15 [#100](https://github.com/yanos0218/AI/issues/100), 서브에이전트 조회 제외 [#134](https://github.com/yanos0218/AI/issues/134)) | ✓ | ✓ | ✓ | - | - |
| config-changelog 훅 | 기본 (2026-10-17 조각 단위 판정·명령 등록 `if` 반영, 시험 31/31 [#173](https://github.com/yanos0218/AI/issues/173)·[#147](https://github.com/yanos0218/AI/issues/147)) | ✓ | ✓ | ✓ | - | `/root` 설정 경로 기록 2026-11-29 기본 반영, Linux 설치 [#307](https://github.com/yanos0218/AI/issues/307)<br>개발 PC는 2026-11-29 설치(`check-install.sh` 일치, 새 대화형 세션 동작은 미검증), 두 번째 PC는 옛 버전<br>Mac mini는 2026-11-29 설치(`check-install.sh` 일치, 새 대화형 세션 동작은 미검증) |
| 훅 파이썬 전환(`hooklib.py` + 셸 입구·파이썬 본체) | 기본 (2026-09-28 승격, 30일 명령 766건 대조 [#144](https://github.com/yanos0218/AI/issues/144)) | ✓ | ✓ | ✓ | - | Linux 파이썬 3.6.8에서 훅 시험 32/32 통과(2026-10-22, [#202](https://github.com/yanos0218/AI/issues/202)), 새 세션에서 실제 동작 확인 |
| statusline 훅 | 기본 (터미널 CLI 전용, VS Code 패널엔 안 나옴) | ✓ | ✓ | ✓ | - | - |
| 컴팩션 안전망 훅(`compact-snapshot.sh`·`compact-snapshot-show.sh`) | 기본 (2026-09-27 승격, 실제 자동 컴팩션에서 확인 [#104](https://github.com/yanos0218/AI/issues/104)) | ✓ | ✓ | ✓ | - | - |
| 형식 검사 훅(`format-guard.sh`·`md-format-check.sh`·`format_check.py`·`check-cram.py`) | 기본 (2026-09-29 승격, 시험 32/32, 새 세션에서 위반 커밋 차단 확인 [#141](https://github.com/yanos0218/AI/issues/141)) | ✓ | ✓ | ✓ | - | 실행되는 Python이 없으면 막지 않고 알리도록 2026-11-29 기본 반영, 설치본 훅을 임시로 바꾼 Windows 실제 세션에서 알림 도착 확인 [#305](https://github.com/yanos0218/AI/issues/305)<br>옵션(`-C`·`-c`·`--no-pager`)이 낀 `git commit` 본문 검사 2026-11-07 기본 반영, 시험 `bash tests/test-format-guard.sh`에 새 10건 통과(Windows에서 기존 6건은 수정 전에도 실패), Windows 설치 뒤 실제 세션에서 `git -C … -c … commit` 위반 본문이 차단됨, 2026-11-07 닫음 [#270](https://github.com/yanos0218/AI/issues/270)<br>`check-cram.py` 필드-값 형식 예외 판정 2026-10-17 기본 반영 [#175](https://github.com/yanos0218/AI/issues/175)<br>`#n` 번호 인접 검사 2026-11-05 추가, 시험 56/56 [#264](https://github.com/yanos0218/AI/issues/264)<br>`.md` 문장형 검사 2026-10-21 추가, 시험 43/43(2026-10-26 `bash tests/test-format-guard.sh` 재실행) [#188](https://github.com/yanos0218/AI/issues/188)<br>Linux의 `LC_ALL` 한글 경로 누락 2026-11-29 수정 [#306](https://github.com/yanos0218/AI/issues/306)<br>개발 PC는 2026-11-29 설치(`check-install.sh` 일치, 새 대화형 세션 동작은 미검증), 두 번째 PC는 옛 버전<br>Mac mini는 2026-11-29 설치(`check-install.sh` 일치, 새 대화형 세션 동작은 미검증) |
| 용도별 에이전트 3종(`base/agents/` + `verifier-guard`) | 기본 (2026-09-27 승격, 새 세션 18회 [#131](https://github.com/yanos0218/AI/issues/131)) | ✓ | ✓ | ✓ | - | VS Code 화면에서 위임 사용 확인 |
| dev-release 스킬 | 기본 (3시나리오 2026-09-08, 문서 동기화 확인 단계 [#121](https://github.com/yanos0218/AI/issues/121), 2026-10-26 Release 제목 확인 단계 [#221](https://github.com/yanos0218/AI/issues/221), 2026-11-05 마일스톤 배정 뒤 닫기 순서 [#267](https://github.com/yanos0218/AI/issues/267)) | ✓ | ✓ | ✓ | 갱신 대기(v0.11.4) | - |
| dev-workflow 스킬 | 기본 (3시나리오 2026-09-09) | ✓ | ✓ | ✓ | 갱신 대기(v0.11.4) | - |
| repo-setup 스킬 | 기본 (3시나리오 2026-09-09) | ✓ | ✓ | ✓ | 갱신 대기(v0.11.4) | - |
| self-audit 스킬 | 기본 (3시나리오 2026-09-13, 이슈 본문 형식 수정 2026-10-07 [#172](https://github.com/yanos0218/AI/issues/172)) | ✓ | ✓ | ✓ | ✗ | Mac 새 세션 발동 미검증, Linux는 2026-10-27 `test-skill.sh`(새 프로세스 `claude -p`)로 발동 확인(`Skill` 호출·서브에이전트 위임, 후보 없음 응답, 비용 $0.56) |
| config-update 스킬 | 기본 (2026-11-04 패키지 설치 판별 승격, 새 세션 2시나리오 통과 [#248](https://github.com/yanos0218/AI/issues/248)) (원격 확인 수정 3시나리오 2026-09-28 [#150](https://github.com/yanos0218/AI/issues/150), 2026-10-24 결과 보고에 PROGRESS 기록 줄 포함·명령 하나씩 실행 문구, 새 세션 시험 2시나리오 [#181](https://github.com/yanos0218/AI/issues/181)) | ✓ | ✓ | ✓ | ✗ | 패키지 설치 안내는 개발 PC `claude -p` 세션에서 확인(2026-11-04, [#248](https://github.com/yanos0218/AI/issues/248)), 깨끗한 Windows의 터미널 대화형 세션에서도 안내 확인(2026-11-29, [#290](https://github.com/yanos0218/AI/issues/290)), VS Code는 미검증, 8단계 보고 확인 완료(Windows·Linux 모두 2026-10-26, Linux는 기록 줄 "없음" 안내까지 확인), Linux는 2026-10-27 설치 뒤 PROGRESS 행을 갱신하고 `check-install.sh`의 기록 줄이 "있음"으로 바뀜을 확인(스킬을 새 세션에서 다시 돌린 것은 아님) |
| 알림 훅(`notify.sh`, 승인 대기·긴 작업 끝) | 초안·보류 (2026-10-24 가짜 도구 시험 18건, 설계 근거 [#209](https://github.com/yanos0218/AI/issues/209), 보류 결정 [#5](https://github.com/yanos0218/AI/issues/5)) | - | - | - | - | 알림을 놓친 실제 사례가 생기면 재개(macOS 알림 권한 점검과 실제 도착 확인부터), 현황 확인은 내장 화면([#212](https://github.com/yanos0218/AI/issues/212)) |
| 문서 낡음 알림 훅(`doc-drift-check.sh`, 커밋 때 사라진 경로 참조·링크 대상·CHANGELOG 문구, 경고만, PreToolUse Bash `git *`) | 기본 (2026-10-27 승격, 2026-10-26 시험 26건 통과, 커밋 50건 재생에서 AI 2건 모두 실제 낡음·OpenClaw·kolo-api·kolo_pwa 0건(오탐 1종 수정 뒤), 설계 근거 [#218](https://github.com/yanos0218/AI/issues/218), 작업 [#219](https://github.com/yanos0218/AI/issues/219)) | ✓ | ✓ | ✓ | - (훅 등록은 웹에 없음) | 파이썬 3.6은 정적 확인(`ast` 3.6 문법 + `vermin` 최소 3.6)과 RHEL 8 기기 실제 실행(시험 26건·9건 통과, [#219](https://github.com/yanos0218/AI/issues/219)) 모두 2026-10-26 끝남, 라이브 세션 발동은 2026-10-27 확인(경로를 변수 없이 적은 `git -C` 커밋만 잡힘, [#219](https://github.com/yanos0218/AI/issues/219)), Windows는 2026-10-27 설치(훅 직접 호출 27건 통과, 새 대화형 세션 발동은 미검증), Linux는 2026-10-27 `config-update`로 설치(`check-install.sh` 일치)하고 같은 날 이 기기 대화형 세션에서 발동 확인(시험 저장소에서 참조 파일을 지운 `git -C` 커밋에 경고, 새로 연 세션에서의 발동은 미검증)<br>Linux의 `LC_ALL` 한글 경로 누락 2026-11-29 수정 [#306](https://github.com/yanos0218/AI/issues/306)<br>개발 PC는 2026-11-29 설치(`check-install.sh` 일치, 새 대화형 세션 동작은 미검증), 두 번째 PC는 옛 버전<br>Mac mini는 2026-11-29 설치(`check-install.sh` 일치, 새 대화형 세션 동작은 미검증) |
| 쉬운 설명 지침 주입 훅(`easy-explain-hint.sh`, UserPromptSubmit, 쉬운 설명 재요청이면 비유·예시 지침 추가) | 초안 (2026-10-26 시험 9건 통과·과거 프롬프트 456건 재생에서 발동 12건 모두 실제 요청, 근거 [#222](https://github.com/yanos0218/AI/issues/222), 후보 [#220](https://github.com/yanos0218/AI/issues/220)) | - | - | - | - | `claude -p`와 VS Code 확장 라이브 세션에서 주입 확인(2026-10-26, 표식 단어 시험), 승격은 사용자 요청 때 |
| 남은 작업 이슈 번호 검사 훅(`subissue-check.sh`, 이 저장소 전용 예정, `gh issue comment`) | 초안 (2026-12-20 시험 17건 통과, [#332](https://github.com/yanos0218/AI/issues/332)) | - | - | - | - | 설정에 등록하지 않아 동작하지 않음, 승격은 사용자 요청 때 |
| repo-setup 라이선스 항목(10번) | 초안 (2026-12-20 `drafts/skills/repo-setup/`, [#333](https://github.com/yanos0218/AI/issues/333)) | - | - | - | - | 새 세션 3상황 시험 미실행 |
| 실시간 현황 자동 종료·화면 없는 환경 안내(`drafts/skills/live-status`) | 초안 (2026-12-20 시험 통과, [#335](https://github.com/yanos0218/AI/issues/335)) | - | - | - | - | 가려진 탭에서 유지되는지 실제 브라우저로 확인, 승격 때 기존 시험과 합침 |
| 상태줄 한도 사용률(`drafts/hooks/statusline.sh`) | 초안 (2026-12-20 시험 통과, [#336](https://github.com/yanos0218/AI/issues/336)) | - | - | - | - | 실제 상태줄 화면 확인, 승격 때 `base/hooks/`로 옮김 |
| 실시간 세션 현황 스킬(`live-status`, `claude agents --json` 기반) | 기본 (2026-10-26 승격, 새 세션 발동 시험 3상황 통과, 2026-10-25 시험 105건, 구조도·타임라인·에이전트 팀(문서 형식 기준)·토큰 요약·사용량 화면 연결, 설계 근거 [#212](https://github.com/yanos0218/AI/issues/212), [#213](https://github.com/yanos0218/AI/issues/213)) | ✓ | ✓ | ✓ | - (로컬 전용) | 에이전트 팀 구역을 실제 팀 파일로 확인([#216](https://github.com/yanos0218/AI/issues/216)), 기기 설치 뒤 확인(Windows 2026-10-26·Linux 2026-10-25 실제 기기 확인은 완료) |
| pdf-extract 스킬 | 기본 (2026-09-27 승격, 새 세션 6시나리오 [#132](https://github.com/yanos0218/AI/issues/132)) | ✓ (MarkItDown 가상환경) | ✓ (MarkItDown 가상환경 2026-09-29) | ✓ (MarkItDown 가상환경 2026-11-29, Rocky는 python3.11) | - (웹은 PDF 직접 처리) | CID 깨짐 시험 [#287](https://github.com/yanos0218/AI/issues/287)<br>깨진 쪽·2단 수정 2026-11-28 Mac, Windows는 2026-11-29 설치 뒤 변환·판정·출력 폴더 확인, 표 값 질문이 poppler가 없어 실패해 같은 날 수정, 새 세션 5회 시험 [#302](https://github.com/yanos0218/AI/issues/302), 2단 판정은 2026-11-29 문서 단위로 수정, 표 값 질문은 직접 읽기, 한글 2단의 순서 섞임은 한계로 마감 [#298](https://github.com/yanos0218/AI/issues/298), 스캔본 오판 수정 [#300](https://github.com/yanos0218/AI/issues/300)<br>Linux는 2026-11-29 스크립트 직접 실행으로 변환·판정·출력 폴더와 원본 직접 읽기 확인, 새 세션 발동과 읽기 차단 환경은 미확인 [#292](https://github.com/yanos0218/AI/issues/292) |
| usage-dashboard 스킬(요청 시 켜는 기록 훅 + 로컬 대시보드) | 기본 (2026-09-29 승격, Windows 실사용·Mac 화면 확인 [#136](https://github.com/yanos0218/AI/issues/136), 2026-10-25 캐시 만료 판정·화면 개선 반영 [#215](https://github.com/yanos0218/AI/issues/215)) | ✓ | ✓ | - (Linux 제외) | - (로컬 전용) | `claude -p` 세션은 기록 안 됨, 90일 쌓인 뒤(2026-12 말) Windows 처리 시간 측정 |
| `base/vscode/` 확장 목록·설정·설치 스크립트 | 기본 (2026-09-29 16개 [#165](https://github.com/yanos0218/AI/issues/165), Mac 폴백 확인 [#57](https://github.com/yanos0218/AI/issues/57), 2026-10-24 WSL의 Windows `code` 중단 [#204](https://github.com/yanos0218/AI/issues/204)) | ✓ | ✓ | - | - | - |
| `tools/install.ps1` (Windows PowerShell 한 줄 설치기, 릴리즈 zip 기준 2단계) | 기본 (v0.18.0 2026-11-04, 초기화한 깨끗한 Windows에서 훅 병합까지 확인 [#247](https://github.com/yanos0218/AI/issues/247), CI Windows PowerShell 5.1 시험 8건 [#249](https://github.com/yanos0218/AI/issues/249)) | ✓ (새 기기 확인, 기존 개발 PC 행과 다른 기기) | - | - | - | 2026-11-29 1단계의 기존 `settings.json` 병합을 `main`에 반영(임시 폴더 시험, 실제 깨끗한 PC 미확인 [#304](https://github.com/yanos0218/AI/issues/304))<br>깨끗한 Windows(Git·Python 없음)에 v0.18.2(2026-11-04 컷)를 설치해 `config-update` 안내·낡음 알림 확인(개발 PC `claude -p` 확인은 2026-11-04 끝나 [#248](https://github.com/yanos0218/AI/issues/248)·[#252](https://github.com/yanos0218/AI/issues/252)·[#251](https://github.com/yanos0218/AI/issues/251) 닫음) |
| `tools/bootstrap.sh` (신규 기기 설치) | 기본 (빈 `HOME` 시뮬레이션 2026-09-17) | - | - | - | - | 실제 신규 기기에서 curl 한 줄 검증 |
| 저장소 전용 훅(`.claude/hooks/` baseline-guard·pre-commit-check·session-end-check·handoff-stale-check·progress-stale-check·close-check) | 기본 (2026-09-29 커밋 검사 우회·경로 읽기 수정 [#156](https://github.com/yanos0218/AI/issues/156) [#163](https://github.com/yanos0218/AI/issues/163)) | 저장소 안 | 저장소 안 | 저장소 안 | - | - |
| 이 저장소 CI(lint.yml + check-docs.sh) | 기본 (2026-09-08, shellcheck 대상 확대 [#161](https://github.com/yanos0218/AI/issues/161)) | GitHub | GitHub | GitHub | - | - |
| 성향 데이터 → 전역 지침 후보 | 초안 (월 점검에서 auto memory·대화 기록 검토 [#9](https://github.com/yanos0218/AI/issues/9) [#15](https://github.com/yanos0218/AI/issues/15)) | - | - | - | - | 월 점검 |
| 블로그용 스킬 | 계획 (역할 구분 선행 [#7](https://github.com/yanos0218/AI/issues/7)) | - | - | - | - | - |
| 사업기획용 스킬 | 계획 (요구사항 미정 [#8](https://github.com/yanos0218/AI/issues/8)) | - | - | - | - | - |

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

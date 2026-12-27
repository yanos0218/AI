# claude-config 진행 보드 (PROGRESS)

> "지금 어디까지 됐고, 다음에 뭘 할지"를 이 문서 하나로 추적함. kolo_pwa `docs/PROGRESS.md`와 같은 역할.
>
> **역할 분리**
>
> - 이 문서 = **자산 단계의 뜻 + 기기별 설치 버전** (설치할 때 갱신). 할 일·완료 이력은 Issues
> - [HANDOFF.md](HANDOFF.md) = **새 세션이 처음 읽는 입구** (목적, 지금 상태, 문서 지도, 핵심 원칙)
> - [decisions.md](decisions.md) = **굳어진 결정 사항** (주제별)
> - [README.md](../README.md) = **무엇이 왜 이렇게 만들어졌는지** (구조, 설치, 검토표)
> - git log = 완료된 변경 이력
>
> **업데이트 규칙**: §0 설치 버전 표는 설치 버전이 바뀔 때 갱신함. 새 할 일은 `gh issue create --label task`로. 세션이 끝날 때 이 표와 HANDOFF "지금" 절을 같이 갱신함.
>
> **크기 규칙 ([Issue #49](https://github.com/yanos0218/AI/issues/49), 2026-09-08; 범위 조정 [Issue #11](https://github.com/yanos0218/AI/issues/11) 2026-09-12)**: 이 파일은 **§0 설치 버전 표**만 담음. 할 일·발견한 문제·완료 이력은 전부 GitHub Issue로 관리함(라벨 `task`/`bug`, open/closed로 진행 상태 구분).

---

## 0. 자산 현황 — 단계와 배포 상태

모든 자산(지침·스킬·훅·설정)은 아래 네 단계 중 하나에 있음. 단계는 **앞으로만** 감. 뒤로 가야 하면(기본에서 문제 발견) 기본 영역은 그대로 두고 수정안을 `drafts/`에 만들어 다시 검증함.

| 단계 | 뜻 | 있는 곳 |
| --- | --- | --- |
| 계획 | 하기로 했지만 파일이 없음 | GitHub Issue(`task` 라벨)만 |
| 초안 | 파일은 있지만 시험 전 | `drafts/` |
| 검증 | 시험 진행 중, 결과는 해당 이슈 댓글에 | `drafts/` |
| 기본 | 시험 통과 + 사용자 반영 요청 → 승격 커밋 | `base/` |

"기본"이 되면 끝이 아니라 **배포**(어느 표면에 실제로 설치됐는가)와 **관리**([Issue #42](https://github.com/yanos0218/AI/issues/42) 정기 점검 대상)가 따라옴. 자산의 단계는 파일이 있는 폴더로, 시험·승격 이력과 남은 확인은 이슈로 봄(자산별 표는 [Issue #375](https://github.com/yanos0218/AI/issues/375)에서 삭제).

### 표면별 설치 버전

설치할 때 이 표만 고침.

- 버전 표기
  - 릴리즈 태그 기준 `git describe` 값 하나만 씀(예: `v0.13.1-8-gca8f24e` = v0.13.1 이후 8커밋, 커밋 ca8f24e)
  - `tools/install.sh`가 끝에 적을 값을 출력하고, `tools/check-install.sh`가 이 행과 설치 버전 파일을 대조함([#180](https://github.com/yanos0218/AI/issues/180))
  - 같은 OS 기기가 여럿이면 `표면(기기 이름)` 행을 따로 두고, "설치된 것" 칸 첫 백틱 값에 그 기기 버전만 씀(대조는 이 값과 정확히 비교, [#271](https://github.com/yanos0218/AI/issues/271))

| 표면 | 설치된 것 | 설치일 | 다음 |
| --- | --- | --- | --- |
| Windows | `v0.19.0-12-gb5b7625`(2026-12-27 `config-update`로 설치, `check-install.sh` 일치, 전역 지침 [#371](https://github.com/yanos0218/AI/issues/371)·[#372](https://github.com/yanos0218/AI/issues/372) 반영, 이전 설치는 `v0.18.8-79-g4028930`로 2026-12-26 `tools/install.sh`로 갱신, `check-install.sh` 일치 [#347](https://github.com/yanos0218/AI/issues/347), 이전 설치는 `v0.18.8-76-g6254b50`(이전 설치는 `v0.18.8-60-gd102f3c`(2026-12-26 `C:\Git\Tools` 대화의 `config-update`로 갱신, `check-install.sh` 일치 [#290](https://github.com/yanos0218/AI/issues/290), 이전 설치는 `v0.18.8-59-g0dcc730`로 2026-12-26 `tools/install.sh`로 설치, `check-install.sh` 일치, 새 세션 `-p`에서 `reco-hint` 지침 주입 확인 [#356](https://github.com/yanos0218/AI/issues/356), 이전 설치는 `v0.18.8-34-g8f3c039`로 2026-12-25 `tools/install.sh`로 다시 설치, `/model` 시험이 바꾼 `model`을 `claude-sonnet-5-6`으로 복구, `base/` 내용은 이전 설치와 같음, 이전 설치는 `v0.18.8-32-g0c5357e`로 2026-12-25 `tools/install.sh`로 설치, `check-install.sh` 일치, `live-status` 자동 종료·화면 없는 환경 안내 [#335](https://github.com/yanos0218/AI/issues/335) 반영, 이전 설치는 `v0.18.8-23-g06aa8fe`로 2026-12-25 `config-update`로 설치, `check-install.sh` 일치, 형식 검사 코드 블록 오탐 [#349](https://github.com/yanos0218/AI/issues/349)·대량 조회 기록 오탐 [#353](https://github.com/yanos0218/AI/issues/353)·전역 지침 반복 지적 3건 [#354](https://github.com/yanos0218/AI/issues/354) 반영, 기본 모델 Sonnet 5.6, 이전 설치는 `v0.18.6-79-gdc7a4cc`로 2026-12-20 `tools/install.sh`로 설치, `check-install.sh` 일치, 따옴표 경로의 문서 저장 거절 [#343](https://github.com/yanos0218/AI/issues/343) 반영, 이전 설치는 `v0.18.6-74-g6b05cb5`로 2026-12-20 `tools/install.sh`로 설치, `check-install.sh` 일치, 삭제 확인 훅의 거절 안내 [#325](https://github.com/yanos0218/AI/issues/325), 상태줄 한도 사용률 [#336](https://github.com/yanos0218/AI/issues/336), 라이선스 항목 [#333](https://github.com/yanos0218/AI/issues/333) 반영, 이전 설치는 `v0.18.6-13-g4ce0937`로 2026-12-05 `tools/install.sh`로 설치, `check-install.sh` 일치, `pdf-extract` 내려받기 위치 수정 [#315](https://github.com/yanos0218/AI/issues/315), 이전 설치분의 반영: Python이 없을 때 형식 검사 알림 [#305](https://github.com/yanos0218/AI/issues/305), 한글 경로 검사 [#306](https://github.com/yanos0218/AI/issues/306)과 root 홈 설정 기록 [#307](https://github.com/yanos0218/AI/issues/307) 수정 포함, 이전 설치는 `v0.18.5-54-g1887cd7`로 같은 날 설치, 훅의 파이썬 선택이 실행 안 되는 스토어 별칭을 건너뜀 [#303](https://github.com/yanos0218/AI/issues/303), 이전 설치는 `v0.18.5-48-g20cc951`로 같은 날 설치, `pdf-extract` 표 값 질문 수정 [#302](https://github.com/yanos0218/AI/issues/302), 이전 설치는 `v0.18.5-46-g6976537`로 같은 날 `config-update` 설치, `check-install.sh` 일치, `pdf-extract` 깨진 쪽·2단·출력 폴더·스캔본 오판 수정 [#297](https://github.com/yanos0218/AI/issues/297)·[#298](https://github.com/yanos0218/AI/issues/298)·[#299](https://github.com/yanos0218/AI/issues/299)·[#300](https://github.com/yanos0218/AI/issues/300) 등 반영, 이전 설치는 `v0.18.4-29-ga4365dd`로 2026-11-07 `config-update` 설치, `git-guardrails` 낱말 경계 오탐 수정 [#277](https://github.com/yanos0218/AI/issues/277), 이전 설치는 `v0.18.4-24-g7b78dd9`로 `v0.18.4-11-g9cd1d29` 이후 `base/` 변경 없음, 직전 기록 `v0.18.4-11`은 실제 설치본이 `v0.16.0-66-g46dfc54`여서 바로잡음, v0.18.4 이후 `git-guardrails` 옵션이 낀 위험 명령 판정 [#268](https://github.com/yanos0218/AI/issues/268), 인자가 낀 위험 명령 판정 [#269](https://github.com/yanos0218/AI/issues/269), 형식 검사 훅 옵션이 낀 `git commit` 본문 검사 [#270](https://github.com/yanos0218/AI/issues/270), 이전 설치는 `v0.18.4-9-g2e89110`·`v0.18.4-7-g4d8441d`, 그 전은 `v0.16.0-66-g46dfc54`로 v0.16.0 이후 전역 지침 3건 [#224](https://github.com/yanos0218/AI/issues/224), `language: korean` 추가 [#223](https://github.com/yanos0218/AI/issues/223), `dev-release` Release 제목 확인 [#221](https://github.com/yanos0218/AI/issues/221), 문서 낡음 훅 승격·Windows 경로 수정 [#219](https://github.com/yanos0218/AI/issues/219), `auditor` Haiku화·전역 지침 세부 규칙 분리 [#236](https://github.com/yanos0218/AI/issues/236)))) | 2026-12-27 | 해당 없음(최신 설치) |
| Windows(두 번째 PC) | `v0.18.4-16-g5d82940`(내려받은 저장소에서 `tools/install.sh`로 설치해 저장소 기반이 됨, [#268](https://github.com/yanos0218/AI/issues/268)·[#269](https://github.com/yanos0218/AI/issues/269)·[#270](https://github.com/yanos0218/AI/issues/270)·[#271](https://github.com/yanos0218/AI/issues/271) 수정 포함, 이전 설치는 `v0.18.4` 패키지 설치로 개발 PC와 다른 깨끗한 Windows에서 `tools/install.ps1` 한 줄 설치, winget v1.2 실패로 Git·Python 직접 설치, 설치 끝 안내 문구와 새 창 세션 정상 확인 [#258](https://github.com/yanos0218/AI/issues/258)·[#259](https://github.com/yanos0218/AI/issues/259)) | 2026-11-07 | 기본 권한 모드 새 세션에서 `git -C` 확인 질문 시험 완료([#268](https://github.com/yanos0218/AI/issues/268), Bash·PowerShell 모두 질문 표시와 거절 시 차단 확인, 자동 모드는 [#273](https://github.com/yanos0218/AI/issues/273)에서 재확인) |
| Mac mini | `v0.19.0-11-g5071a07`(2026-12-27 `tools/install.sh`로 설치, `check-install.sh` 일치, 전역 지침 [#372](https://github.com/yanos0218/AI/issues/372) 반영, 이전 설치는 `v0.19.0-7-g5b2da9f`로 2026-12-27 `tools/install.sh`로 설치, 전역 지침 [#371](https://github.com/yanos0218/AI/issues/371) 반영, 이전 설치는 `v0.19.0-2-g1c6e82b`로 2026-12-27 `config-update`로 설치, `check-install.sh` 일치, 이전 설치는 `v0.18.8-16-g472b7ac`로 2026-12-25 `tools/install.sh`로 설치, `check-install.sh` 일치, 기본 모델 Sonnet 5.6과 5.6 별칭 요구 버전 안내 [#357](https://github.com/yanos0218/AI/issues/357) 반영, 이전 설치는 `v0.18.8-11-gaaf7f06`로 2026-12-24 설치, 전역 지침 대안 확인 문구 보완 [#354](https://github.com/yanos0218/AI/issues/354) 반영, 이전 설치는 `v0.18.8-8-g2b9e3c2`로 같은 날 설치, 전역 지침 3건 [#354](https://github.com/yanos0218/AI/issues/354) 반영, 이전 설치는 `v0.18.8-2-gaa87393`로 2026-12-23 설치, 대량 조회 기록 훅의 좁힌 `--jq` 조회 오탐 줄임 [#353](https://github.com/yanos0218/AI/issues/353) 반영, 이전 설치는 `v0.18.7-6-gdda3ed4`로 2026-12-22 `tools/install.sh`로 설치, `check-install.sh` 일치, 코드 블록 안 줄 Edit 오탐 수정 [#349](https://github.com/yanos0218/AI/issues/349) 반영, 이전 설치는 `v0.18.7-1-g4f39fe8`로 2026-12-20 `tools/install.sh`로 설치, `check-install.sh` 일치, 따옴표 경로의 문서 저장 거절 [#343](https://github.com/yanos0218/AI/issues/343) 반영, 이전 설치는 `v0.18.6-73-g5716282`로 2026-12-20 `tools/install.sh`로 설치, `check-install.sh` 일치, `repo-setup` 라이선스 항목 [#333](https://github.com/yanos0218/AI/issues/333) 반영, 이전 설치는 `v0.18.6-69-g5d53d36`로 2026-12-20 `tools/install.sh`로 설치, `check-install.sh` 일치, 상태줄 한도 사용률 표시 [#336](https://github.com/yanos0218/AI/issues/336) 반영, 이전 설치는 `v0.18.6-63-g74921b6`로 2026-12-20 `tools/install.sh`로 설치, `check-install.sh` 일치, 파이썬·`jq`가 없을 때의 세션 시작 알림 [#340](https://github.com/yanos0218/AI/issues/340) 반영, 이전 설치는 `v0.18.6-60-gbda13b3`로 2026-12-20 `tools/install.sh`로 설치, `check-install.sh` 일치, 파이썬이 없을 때의 따옴표 안 줄바꿈 판정 [#338](https://github.com/yanos0218/AI/issues/338) 반영, 이전 설치는 `v0.18.6-58-g4a93104`로 2026-12-20 `tools/install.sh`로 설치, `check-install.sh` 일치, 따옴표 안 줄바꿈 뒤의 위험 옵션 확인 [#338](https://github.com/yanos0218/AI/issues/338) 반영, 이전 설치는 `v0.18.6-48-gf4f18e5`로 2026-12-20 `tools/install.sh`로 설치, `check-install.sh` 일치, 확인 창의 스크립트 표시 수정 [#329](https://github.com/yanos0218/AI/issues/329) 반영, 이전 설치는 `v0.18.6-43-gde13474`로 2026-12-20 `tools/install.sh`로 설치, `check-install.sh` 일치, 스킬·에이전트의 저장소 이력 제거 [#325](https://github.com/yanos0218/AI/issues/325) 반영, 이전 설치는 `v0.18.6-38-gc9928d9`로 2026-12-20 `tools/install.sh`로 설치, `check-install.sh` 일치, 실행되지 않는 본문의 문구는 거절·안내 [#325](https://github.com/yanos0218/AI/issues/325) 반영, 새 세션에서 거절 뒤 Write로 다시 함을 1회 확인, 이전 설치는 `v0.18.6-36-g63616d7`로 2026-12-20 `tools/install.sh`로 설치, `check-install.sh` 일치, 삭제 확인 훅의 줄 합쳐 읽기 수정 [#325](https://github.com/yanos0218/AI/issues/325) 반영, 이전 설치는 `v0.18.6-29-g1989c0e`로 2026-12-19 `tools/install.sh`로 설치, `check-install.sh` 일치, 훅 버그 3건 [#322](https://github.com/yanos0218/AI/issues/322)·[#323](https://github.com/yanos0218/AI/issues/323)·[#324](https://github.com/yanos0218/AI/issues/324) 반영, 이전 설치는 `v0.18.6-24-g6d54f48`로 같은 날 설치, 브랜치 강제 이동 확인과 문서 읽기 지시 완화 [#325](https://github.com/yanos0218/AI/issues/325) 반영, 이전 설치는 `v0.18.6-22-g54a4385`로 같은 날 설치, GitHub을 안 쓸 때의 훅 간섭 수정 [#326](https://github.com/yanos0218/AI/issues/326) 반영, 이전 설치는 `v0.18.6-18-g6ccb38f`로 같은 날 설치, 삭제 확인 훅 [#320](https://github.com/yanos0218/AI/issues/320)과 설치 백업 [#321](https://github.com/yanos0218/AI/issues/321) 반영, 이전 설치는 `v0.18.5-70-gcaef1d5`로 2026-11-29 다른 저장소 폴더의 `config-update`로 설치, `check-install.sh` 일치, `base/` 변경 없음 [#293](https://github.com/yanos0218/AI/issues/293), 이전 설치는 `v0.18.5-69-g0365260`로 같은 날 `config-update`로 설치, `check-install.sh` 일치, `pdf-extract` 표 값 질문 [#302](https://github.com/yanos0218/AI/issues/302), 파이썬 선택 [#303](https://github.com/yanos0218/AI/issues/303), Python이 없을 때 형식 검사 알림 [#305](https://github.com/yanos0218/AI/issues/305), 한글 경로 검사 [#306](https://github.com/yanos0218/AI/issues/306), root 홈 설정 기록 [#307](https://github.com/yanos0218/AI/issues/307) 수정 포함, 이전 설치는 `v0.18.5-45-gb72c4dc`로 같은 날 설치, `pdf-extract` 스캔본 오판·출력 폴더 `.gitignore` [#300](https://github.com/yanos0218/AI/issues/300), 이전 설치는 `v0.18.5-42-g69c4327`로 `pdf-extract` 한글 2단 순서·표 질문·출력 폴더 [#298](https://github.com/yanos0218/AI/issues/298)·[#299](https://github.com/yanos0218/AI/issues/299), 이전 설치는 `v0.18.5-40-g18412c2`로 `pdf-extract` 2단 문서 단위 판정 [#298](https://github.com/yanos0218/AI/issues/298), 이전 설치는 `v0.18.5-38-g370a6bc`로 `pdf-extract` 실행 명령 [#299](https://github.com/yanos0218/AI/issues/299), 이전 설치는 `v0.18.5-34-g75537d8`로 `pdf-extract` 깨진 쪽·2단 처리 [#297](https://github.com/yanos0218/AI/issues/297)·[#298](https://github.com/yanos0218/AI/issues/298), 이전 설치는 `v0.18.5-27-g3e27c0b`로 문서 낡음 훅 `cd` 반영 [#291](https://github.com/yanos0218/AI/issues/291), 그 앞은 `v0.18.4-28-g958726a`로 v0.18.4 이후 `git-guardrails` 낱말 경계 오탐 [#277](https://github.com/yanos0218/AI/issues/277), `dev-release` 마일스톤 절차 [#267](https://github.com/yanos0218/AI/issues/267), v0.18.3 이후 번호 인접 검사 [#264](https://github.com/yanos0218/AI/issues/264), 전역 지침 줄이기와 `subagents.md` 분리 [#242](https://github.com/yanos0218/AI/issues/242), v0.18.2 이후 heredoc 가림 순서 `mask_command` [#263](https://github.com/yanos0218/AI/issues/263), `bulk-read-log` 오탐 줄이기 [#262](https://github.com/yanos0218/AI/issues/262), `format_check.py` 문장형 종결 정규식 보강 [#261](https://github.com/yanos0218/AI/issues/261), `live-status` 스크립트의 `python` 우선 선택 [#255](https://github.com/yanos0218/AI/issues/255), v0.18.0 이후 `config-update` 패키지 설치 판별 [#248](https://github.com/yanos0218/AI/issues/248), `session-start-check` 패키지 설치 낡음 알림 [#252](https://github.com/yanos0218/AI/issues/252), 훅 4개의 `python` 우선 선택 [#253](https://github.com/yanos0218/AI/issues/253), `install.sh` 버전 기록 환경변수) | 2026-12-27 | 해당 없음(최신 설치)<br>2026-11-30 이 기기만 claude.ai 스킬 동기화 끔([설정](install.md#claudeai-스킬-동기화-끄기-선택-기기별)) |
| Linux(RHEL 계열) | `v0.18.5-64-g67bed81`(2026-11-29 설치, 한글 경로 검사 누락 [#306](https://github.com/yanos0218/AI/issues/306)과 root 홈의 설정 변경 미기록 [#307](https://github.com/yanos0218/AI/issues/307) 수정, 이전 설치는 `v0.18.5-61-g8854cfc`로 같은 날 `config-update`로 설치, `check-install.sh` 일치, 문서 낡음 훅 `cd` 반영 [#291](https://github.com/yanos0218/AI/issues/291), 파이썬 선택 수정 [#303](https://github.com/yanos0218/AI/issues/303), Python이 없을 때 형식 검사 알림 [#305](https://github.com/yanos0218/AI/issues/305) 포함, 파이썬 3.6.8에서 시험 12개 478건 통과 [#292](https://github.com/yanos0218/AI/issues/292), 이전 설치는 `v0.18.4-30-ge1e6e7d`로 2026-11-07 `config-update`로 설치, `git-guardrails` 낱말 경계 오탐 수정 [#277](https://github.com/yanos0218/AI/issues/277), 이전 설치는 `v0.16.0-67-gfcf77aa`로 v0.16.0 이후 전역 지침 3건 [#224](https://github.com/yanos0218/AI/issues/224), `language: korean` 추가 [#223](https://github.com/yanos0218/AI/issues/223), `dev-release` Release 제목 확인 [#221](https://github.com/yanos0218/AI/issues/221), 문서 낡음 훅 기본 승격과 윈도우 경로 수정 [#219](https://github.com/yanos0218/AI/issues/219), `auditor` Haiku화·전역 지침 세부 규칙 분리 [#236](https://github.com/yanos0218/AI/issues/236)) | 2026-11-29 | 남은 미검증 [#292](https://github.com/yanos0218/AI/issues/292), Mac 지문 `diff`([#194](https://github.com/yanos0218/AI/issues/194)), 새 대화형 세션 확인은 2026-10-22 정상, 2026-10-27 대화형 `Bash`가 읽기 차단을 건너뜀([#228](https://github.com/yanos0218/AI/issues/228)), 2026-10-28 새 세션 조사 요청 시험 1회에서 첫 도구 호출이 `research.md` 읽기([#236](https://github.com/yanos0218/AI/issues/236)) |
| 웹(Claude.ai) | 스킬 3개 v0.11.4, Project instructions v0.19.0 | 2026-09-19~20, 2026-12-27 | [v0.18.7 Release](https://github.com/yanos0218/AI/releases/tag/v0.18.7) zip 업로드, Project instructions는 `bash tools/pack.sh`가 만드는 합본 `dist/claude-md-web.md`로 갱신([#243](https://github.com/yanos0218/AI/issues/243), 2026-12-05 합본 머지와 조사 규칙 요약 앞세움 [#310](https://github.com/yanos0218/AI/issues/310), 2026-12-27 하네스 프로젝트 지침을 v0.19.0 합본으로 교체하고 저장 뒤 다시 읽어 원본과 같음을 확인), 2026-11-30 컷은 스킬 zip 업로드 미반영 |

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

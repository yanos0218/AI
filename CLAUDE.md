# claude-config 저장소 규칙

세션 시작: `docs/HANDOFF.md`는 아래 `@` import로 이미 로드돼 있으니 다시 읽지 않는다. PROGRESS·결정 사항·그 밖 `.md`는 HANDOFF 문서 지도가 가리킬 때만 읽고, README·docs를 순회하며 다시 조사하지 않는다(전역 §5의 순회 읽기보다 이 규칙이 우선). 최신 상태는 `gh issue list --state open`. 할 일은 `task`, 발견한 문제는 `bug` 라벨.

@docs/HANDOFF.md

## 기본 영역과 작업 영역

- **기본 영역** = `base/` (실제로 배포되는 원본). `base/skills/_*`는 틀이라 예외. 여기 있는 것은 검증이 끝났고 사용자가 기본 반영을 요청한 것뿐이다.
- **작업 영역** = `drafts/`. 새 스킬·지침 수정안·훅 초안은 전부 여기서 만든다. 승격 조건은 `drafts/README.md`.
- 작업 중 기본 영역의 개선점이 보이면 **고치지 말고** GitHub Issue(`task` 라벨)로 적는다. 사용자가 승인하기 전까지 기본 영역은 건드리지 않는다. 승인은 "기본에 반영해"이며, 기존 자산의 버그 수정(문서·`bug` 이슈에 적힌 의도와 다른 동작을 바로잡는 것)은 바뀌는 `base/` 파일을 적은 제안을 승인한 답("진행해", "추천대로" 포함)도 인정한다. 파일을 적지 않았거나 새 동작이 섞이면 인정하지 않는다. `.claude/hooks/baseline-guard.sh`가 쓰기 앞에서 확인 프롬프트를 띄운다.
- 예외
  - 기본 영역의 오탈자·깨진 링크처럼 동작에 영향 없는 수정은 확인 프롬프트에서 사유를 말하고 승인받으면 된다.
- **새 기본 영역 자산(훅·스킬·설정 키)을 만들 때는 구현 전에 설계(무엇을·왜·어떻게 검증할지)를 채팅에 제시하고 승인받은 뒤 만든다.**
  - 기존 자산 수정(버그 수정, 문구 정정)에는 안 걸린다
    - 새로 생기는 것에만.
- 2026-12-20: 새 동작(훅의 거절 안내, 새 파일 `guard_text.py`)을 `drafts/`를 거치지 않고 `base/`에서 만들어 설치·push함(사후에 "기본에 반영해"를 받음, [Issue #325](https://github.com/yanos0218/AI/issues/325)). **앞으로는 착수 전에 버그 수정인지 새 동작인지 먼저 밝히고, 새 동작은 `drafts/`에서 시작한다.**

## 규칙 이탈

- 이 저장소의 목적은 Claude를 규칙적으로 만드는 것이다. 그러므로 여기서 정한 규칙(이 파일, `docs/versioning.md`, `drafts/README.md`, `docs/PROGRESS.md` 머리말)에서 **Claude 스스로 벗어나지 않는다.**
- 벗어나야 할 이유가 생기면: 멈추고 → 근거(공식 문서·커뮤니티·실제 사고)를 찾아 → 사용자에게 제안 → 승인되면 **규칙 문서를 먼저 고친 뒤** 진행한다. 순서를 바꾸지 않는다.

## 검증

- 바꾼 것별 검사 명령, 시험 도구, 세 OS 호환 규칙, 설치 순서는 [docs/testing.md](docs/testing.md)(2026-09-29 분리).
- 스크립트는 Mac(bash 3.2·BSD 도구·`python3`만)에서도 돌게 쓰고, `base/` 설치는 커밋한 뒤에 한다. 둘 다 2026-09-28~29에 실제 문제로 이어졌다.
- 스킬 발동은 새 세션(`tests/test-skill.sh`)으로 시험한다. 같은 세션 안에서 직접 부르는 것은 발동 시험이 아니다.
- push한 커밋의 CI는 전역 §4의 `gh run watch`를 직접 쓰지 않고 `bash tools/ci-wait.sh .`로 확인한다([docs/testing.md](docs/testing.md), [Issue #229](https://github.com/yanos0218/AI/issues/229)).

## 문서 규칙

- 파일마다 역할이 하나다. README = 입구(구조·설치 요약·링크). HANDOFF = 새 세션의 입구(지금 상태 **4줄 이하 + 링크**, 문서 지도, 핵심 원칙, 결정 사항은 `docs/decisions.md`로 분리). PROGRESS = 자산 단계·배포 표 + 완료 이력. 할 일은 GitHub Issues. 상세 주제는 `docs/<주제>.md` 하나씩.
- 줄 수 상한(`tools/check-docs.sh`가 CI에서 검사): README 120, 이 파일 60, `base/claude-md/CLAUDE.md` 200, HANDOFF 40, PROGRESS 300, CHANGELOG 400, SKILL.md 80. HANDOFF는 4,500바이트 상한도 있음(한 줄에 이력이 쌓이는 것 방지, [Issue #308](https://github.com/yanos0218/AI/issues/308)).
  - 넘으면 줄이는 게 아니라 **분리**한다
    - README는 `docs/`로.
    - PROGRESS는 §0 표만 담으므로 보통 넘지 않는다.
- 새 주제를 README에 절로 추가하지 않는다. `docs/`에 파일을 만들고 README 구조 목록에 한 줄 + 링크.
- 형식: markdownlint 통과(MD013 제외), Keep a Changelog, 릴리즈 노트는 음슴체, 표는 헤더 구분선 정렬.
- 링크
  - 파일·폴더 경로는 항상 클릭되는 링크로 쓴다.
  - 과거 결정을 가리킬 땐 해당 GitHub Issue 링크(closed 포함, PROGRESS.md엔 더 이상 항목별 앵커 없음).
  - 코드 블록 안에는 링크가 안 되므로 구조 목록은 표로.

## 문서 갱신

- 세션 끝
  - `docs/PROGRESS.md`(§0 자산 현황표의 단계·배포 열 + 항목 상태) + `docs/HANDOFF.md`(지금 절) 갱신. 세션 끝에 한 번만 고치고 설치 버전은 PROGRESS §0에만 적는다.
  - 관찰 기록 파일은 따로 쓰지 않는다. 요청·작업 방식의 반복은 월 점검에서 `self-audit`가 대화 기록을 직접 읽어 찾는다(2026-09-28 `drafts/observations/` 폐지).
  - 전역 지침 반영은 월 점검 때 후보로만.
- 할 일과 발견한 문제는 GitHub Issue로 관리한다(라벨 `task`/`bug`, [Issue #11](https://github.com/yanos0218/AI/issues/11) 2026-09-12). 진행 보드는 §0 배포 표만 담당.
- 여러 세션에 걸치는 이슈는 **작업할 때마다 댓글로 진행 상황을 남긴다.**
  - 끝났을 때 요약 하나만 쓰지 않는다. 중간에 뭘 했는지가 댓글 이력으로 남아야 한다.
  - 끝나면 커밋에 `Refs #N`만 쓰고, 검증 끝난 뒤 `gh issue close`로 직접 닫는다(push 순간 자동으로 닫혀 검증 전에 닫히는 위험 방지, [Issue #122](https://github.com/yanos0218/AI/issues/122)).
- 작업 중 원본 이슈에서 파생된 작업은 평행한 새 이슈로 두지 않고 sub-issue로 연결한다(개인 저장소에서도 동작 확인, 2026-09-13).
  - 새로 열 땐 `gh issue create --parent <원본번호>`, 이미 있는 이슈를 묶을 땐 `gh issue edit <원본번호> --add-sub-issue <파생번호>`.
- 2026-09-13: 여러 커밋에 걸치는 작업(셸 스크립트 스타일 통일)을 다 끝내고 커밋한 뒤에야 Issue를 열어, 순서가 거꾸로 됐다(소급 기록 [Issue #64](https://github.com/yanos0218/AI/issues/64)). **앞으로는 착수 시점에 먼저 Issue부터 연다.**
- 2026-12-25: 닫기 규칙을 바꾸며 확인이 끝난 일을 `검증 제외`로 적게 해, 마지막 댓글이 미검증이 남은 채 닫힌 것처럼 읽혔다([Issue #336](https://github.com/yanos0218/AI/issues/336)). **앞으로 닫기 규칙을 바꾸기 전에 닫힌 이슈의 마지막 댓글이 어떻게 읽히는지 먼저 확인한다.**
- 자산 단계는 계획 → 초안 → 검증 → 기본 순으로만 올린다. 단계를 올리는 커밋에는 근거(시험 결과 또는 사용자 요청)를 본문에 적는다.
- 기본 영역을 바꾸면 README 구조·검토표와 설치본(`~/.claude/...`)도 같은 배치에서 맞춘다.

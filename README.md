# claude-config

**개인용 Claude 설정의 원본 저장소.** 개발자가 아닌 사용자가 여러 프로젝트를 오가며 Claude Code(CLI·VS Code)와 Claude.ai(웹·데스크톱)를 쓸 때, 매번 같은 설명을 반복하지 않고 · 멋대로 진행하거나 너무 자주 묻지 않게 하고 · 검증 없이 "됐다"고 못 하게 하고 · 결론만 짧게 듣기 위한 지침·스킬·훅·설정을 여기서 만들고, 검증하고, 각 기기와 웹에 배포함.

저장소 전용 규칙은 각 저장소에 두고 여기서는 참조만 함. 다른 저장소 내용을 복사하지 않음.

구성 요소가 어떻게 이어지고 어떤 순서로 운영되는지(자산 수명·훅이 도는 시점·세션·릴리즈·점검)는 [docs/operating-flow.md](docs/operating-flow.md). 맨 위에 전체 흐름도(그림)가 있음.

## 구조 — 네 묶음

파일은 역할이 넷으로 나뉨. **①만 실제로 배포**되고, 나머지는 ①을 만들고 지키기 위한 것임. 폴더 이름이 곧 영역임.

### ① `base/` — 배포되는 것 (기본 영역)

검증을 마치고 사용자가 반영을 요청한 것만 들어옴. `~/.claude`와 Claude.ai에 복사되는 원본. Claude가 여기를 고치려 하면 [baseline-guard.sh](.claude/hooks/baseline-guard.sh)가 확인을 요구함.

| 경로 | 무엇 |
| --- | --- |
| [base/claude-md/CLAUDE.md](base/claude-md/CLAUDE.md) | 모든 프로젝트에 적용되는 공통 지침 (언어, 답변 방식, 확인 기준, 검증, Git)<br>길어서 옮긴 세부 규칙은 [base/claude-md-details/](base/claude-md-details/)에 두고 `~/.claude/claude-md-details/`에 설치(필요할 때만 읽힘) |
| [base/skills/dev-release/](base/skills/dev-release/SKILL.md) | "버전 올려줘 / 릴리즈 하자"<br>릴리즈 절차 |
| [base/skills/dev-workflow/](base/skills/dev-workflow/SKILL.md) | "테스트 어떻게 해 / 파일 정리해줘"<br>구조·테스트 방법을 문서로 정하고 실행 증거 보고 |
| [base/skills/repo-setup/](base/skills/repo-setup/SKILL.md) | "저장소 표준 맞춰줘"<br>[최소 표준](docs/repo-standard.md)과 대조해 고른 것만 생성 |
| [base/skills/self-audit/](base/skills/self-audit/SKILL.md) | "self-audit 해줘"<br>대화 기록에서 안 지켜진 규칙·문서화 안 된 결정 찾기 |
| [base/skills/pdf-extract/](base/skills/pdf-extract/SKILL.md) | "PDF 요약해줘"<br>텍스트로 바꿔 읽어 토큰 절약 |
| [base/skills/config-update/](base/skills/config-update/SKILL.md) | "설정 업데이트해줘"<br>설치본이 낡았으면 원본에서 갱신 |
| [base/skills/live-status/](base/skills/live-status/SKILL.md) | "지금 돌고 있는 세션 보여줘"<br>세션·서브에이전트 실시간 화면 |
| [base/skills/usage-dashboard/](base/skills/usage-dashboard/SKILL.md) | "토큰 대시보드 켜줘"<br>토큰 사용 기록과 화면(Windows·Mac) |
| [base/hooks/](base/hooks/) | 전역 훅 14개<br>위험 명령 확인, 형식 검사, 기록, 알림, 상태줄 `statusline.sh` 등. 훅별 동작은 [훅이 도는 시점](docs/operating-flow.md#훅이-도는-시점) |
| [base/agents/](base/agents/) | 용도별 서브에이전트<br>조사 `researcher`(Sonnet, 읽기·웹만), 문서·참조 점검 `auditor`(Haiku, 읽기만), 검사 실행 `verifier`(Haiku, 쓰기·커밋 명령은 `verifier-guard.sh`가 차단). `~/.claude/agents/`에 설치 |
| [base/settings.example.json](base/settings.example.json) | `~/.claude/settings.json` 예시 (허용·거부 명령, 훅, 상태줄, 기본 모델·effort) |
| [base/rules/](base/rules/) | 모듈 규칙<br>기본 지침을 건드리지 않고 주제별로 붙이는 파일. `~/.claude/rules/`에 설치 |
| [base/vscode/](base/vscode/) | 새 기기에 VS Code 확장·설정을 맞추는 목록과 스크립트 |
| [base/skills/_template/](base/skills/_template/SKILL.md) | 새 스킬을 시작할 때 복사하는 틀 (배포 제외) |

### ② `drafts/` — 만드는 중인 것 (작업 영역)

`base/`와 같은 구조로 초안을 두고, 시험을 통과하면 ①로 옮김. 배포·pack 대상이 아님. 승격 절차는 [drafts/README.md](drafts/README.md). 초안별 진행 상황은 GitHub Issues.

### ③ `docs/` — 이 저장소를 운영하기 위한 문서

| 경로 | 무엇 |
| --- | --- |
| [docs/surfaces.md](docs/surfaces.md) | CLI·VS Code·웹별 적용 방식 |
| [docs/operating-flow.md](docs/operating-flow.md) | 적용 위치, 훅이 도는 시점, 작업 흐름 |
| [docs/HANDOFF.md](docs/HANDOFF.md) | 새 대화의 입구(지금 상태, 문서 지도, 핵심 원칙) |
| [docs/decisions.md](docs/decisions.md) | 굳어진 결정 사항 |
| [docs/PROGRESS.md](docs/PROGRESS.md) | 자산 단계의 뜻과 보류·기각 |
| [docs/versioning.md](docs/versioning.md) | 이 저장소의 버전·릴리즈 규칙 |
| [.claude/rules/docs.md](.claude/rules/docs.md) | 문서 규칙(자동 로드) |
| [docs/install.md](docs/install.md) | 기기·웹별 설치 상세 |
| [docs/github.md](docs/github.md) | GitHub 사용 범위와 Actions 한도 |
| [docs/repo-standard.md](docs/repo-standard.md) | GitHub 저장소의 최소 표준 |
| [docs/review-vs-official.md](docs/review-vs-official.md) | 공식 문서·커뮤니티 권장과 대조한 검토표 |
| [docs/research.md](docs/research.md) | 조사 규칙 |
| [docs/issue-format.md](docs/issue-format.md) | 이슈 작성 형식 |
| [docs/skill-development.md](docs/skill-development.md) | 새 스킬 만드는 절차와 시험 방법 |
| [docs/os-differences.md](docs/os-differences.md) | 운영체제별 차이 |
| [docs/models.md](docs/models.md) | 기본 모델·effort 기준 |
| [docs/testing.md](docs/testing.md) | 바꾼 것별 검사와 시험 |
| [docs/tools.md](docs/tools.md) | 자동화·검사 도구의 파일별 설명 |
| [docs/research/](docs/research/README.md) | 2026-09-13 이전 조사 기록 |
| [docs/tool-catalog.md](docs/tool-catalog.md) | 조사한 외부 도구·내장 기능의 판정 |
| [docs/monthly-check.md](docs/monthly-check.md) | 월 점검 체크리스트 14항목 |
| [docs/config-lifecycle.md](docs/config-lifecycle.md) | 설정 층 구조와 변경 이력 장치 |
| [CHANGELOG.md](CHANGELOG.md) · [CLAUDE.md](CLAUDE.md) | 기본 영역의 버전별 변경 이력 · 이 저장소 안에서 Claude가 지킬 규칙 |

### ④ `tools/`, `tests/`, `.claude/`, `.github/` — 자동화·검사

설치·점검 도구, 시험, 저장소 전용 훅, CI 워크플로. 파일별 설명은 [docs/tools.md](docs/tools.md).

## 어디서 무엇이 적용되나

CLI·VS Code·웹에서 스킬·지침·훅을 넣는 방법의 차이는 [docs/surfaces.md](docs/surfaces.md).

## 설치 (요약)

기본 영역이 바뀌면 각 기기에서 다시 설치함. 상세와 Claude.ai·VS Code 절차는 [docs/install.md](docs/install.md).

```bash
# Windows PowerShell — 준비물 없이 한 줄(Git·Python은 동의 후 자동 설치, Issue #247)
irm https://raw.githubusercontent.com/yanos0218/AI/main/tools/install.ps1 | iex
# Mac·Linux 신규 기기 — clone 없이 한 줄로
bash -c "$(curl -fsSL https://raw.githubusercontent.com/yanos0218/AI/main/tools/bootstrap.sh)"
# 이미 clone된 저장소 — 갱신
bash tools/install.sh            # --dry-run 으로 먼저 볼 수 있음
```

이미 설치돼 있으면 어느 저장소에 있든 "설정 업데이트해줘"라고 말해도 됨(`config-update` 스킬). CLAUDE.md·훅·스킬을 복사하고 `settings.json`에 `permissions`·`hooks`·`statusLine`·`env`·`model`·`effortLevel`·`modelSettings`·`language` 키를 합침(그 밖의 기기별 키는 유지). 스킬·훅은 **새 세션**부터 적용됨. 그 기기에 깔린 버전은 `~/.claude/.claude-config-version` 2행.

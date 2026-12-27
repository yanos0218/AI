# 문서 규칙

[CLAUDE.md](../../CLAUDE.md)에서 분리한 지침(2026-12-27, 줄 수 상한). 세션 시작 때 자동으로 로드된다.

- 파일마다 역할이 하나다. README = 입구(구조·설치 요약·링크). HANDOFF = 새 세션의 입구(지금 상태 **4줄 이하 + 링크**, 문서 지도, 핵심 원칙, 결정 사항은 `docs/decisions.md`로 분리). PROGRESS = 자산 단계의 뜻 + 보류·기각. 할 일은 GitHub Issues. 상세 주제는 `docs/<주제>.md` 하나씩.
- 줄 수 상한(`tools/check-docs.sh`가 CI에서 검사): README 120, `CLAUDE.md` 60, `base/claude-md/CLAUDE.md` 200, HANDOFF 40, PROGRESS 300, CHANGELOG 400, SKILL.md 80. HANDOFF는 4,500바이트 상한도 있음(한 줄에 이력이 쌓이는 것 방지, [Issue #308](https://github.com/yanos0218/AI/issues/308)).
  - 넘으면 줄이는 게 아니라 **분리**한다
    - README는 `docs/`로.
    - PROGRESS는 단계 정의와 보류 목록이라 보통 넘지 않는다.
- 새 주제를 README에 절로 추가하지 않는다. `docs/`에 파일을 만들고 README 구조 목록에 한 줄 + 링크.
- 형식: markdownlint 통과(MD013 제외), Keep a Changelog, 릴리즈 노트는 음슴체, 표는 헤더 구분선 정렬.
- 링크
  - 파일·폴더 경로는 항상 클릭되는 링크로 쓴다.
  - 과거 결정을 가리킬 땐 해당 GitHub Issue 링크(closed 포함, PROGRESS.md엔 더 이상 항목별 앵커 없음).
  - 코드 블록 안에는 링크가 안 되므로 구조 목록은 표로.

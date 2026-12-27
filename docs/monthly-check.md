# 월 점검 — 매달 첫 세션에서 (C-21)

세션 시작 시 HANDOFF의 "마지막 월 점검"이 30일 넘었으면 Claude가 **제안만** 함. 실행은 사용자가 "점검하자"라고 할 때. 아래를 답변에 복사해 진행 상황을 표시함.

```text
월 점검 YYYY-MM
- [ ] 1. 도구 버전
  - `claude --version`, `claude doctor`. 업데이트가 있으면 `research` 라벨 이슈 중 "다시 볼 시점" 지난 것 재조사(`gh issue list --label research --state all`)
- [ ] 2. 설치본 대조
  - `bash tools/check-install.sh`. DIFF는 base 반영 또는 재설치, 프로젝트 settings.local.json에 2개 저장소 이상 반복된 권한은 base/settings.example.json 승격 후보
- [ ] 3. 설정 변경 이력
  - ~/.claude/config-changelog.md 를 그 기기에서 읽고, 반영할 변경만 Issue 후보로 남긴 뒤 원본은 비움
- [ ] 4. auto memory 검토
  - ~/.claude/projects/*/memory/*.md 를 그 기기에서 읽음(저장소로 복사하지 않음). 저장소 무관 성향은 Issue로 후보 등록(`task` 라벨)
- [ ] 5. 대화 기록 검토
  - 사용자가 요청하면 self-audit 스킬 실행(최근 세션 기록을 직접 읽음, 비용 발생). 두 번 이상 반복된 것만 전역 지침 후보로 Issue 등록
  - 모델 새 버전이 나온 달에는 대화창에서 `/doctor prompt-audit`도 한 번 돌림. `self-audit`가 못 보는 지침·스킬 문서의 경로 존재 확인, 지침 파일끼리 충돌, 이력 서술을 봄(비교 결과는 [Issue #234](https://github.com/yanos0218/AI/issues/234))
  - `python3 tools/eng-scan.py --examples 40`(Windows는 `python`)으로 그 기기의 월별 영어 우세 비율을 잼. API 오류 메시지 같은 오탐을 빼고도 3% 이상이면 훅 검토 이슈를 엶(기준은 [Issue #223](https://github.com/yanos0218/AI/issues/223), 훅 가능 범위는 [Issue #374](https://github.com/yanos0218/AI/issues/374))
  - `python3 tools/reco-scan.py --since <지난 점검일> --detail`(Windows는 `python`)로 댓글을 안 읽고 쓴 "다음 추천"을 셈. 시험 대화를 뺀 실제 위반이 있으면 [Issue #373](https://github.com/yanos0218/AI/issues/373)의 `Stop` 훅 설계로 초안 착수를 제안함
  - 시험 없이 반영한 알림성 전역 지침 문안(drafts/README.md 승격 조건 1)이 지난 점검 이후 지켜졌는지도 함께 확인. 안 지켜졌으면 문안 보강이나 훅 후보로 Issue(#182)
- [ ] 6. 스킬 재시험
  - base/skills/* 각 3시나리오를 tests/test-skill.sh 로 (Sonnet). 실패하면 초안으로 내려 수정
- [ ] 7. /insights
  - 대화형 세션에서 실행, 제안 중 반복되는 것만 후보
- [ ] 8. 사용량
  - 상태줄 $ 누계, claude.ai 사용량 페이지, GitHub Settings → Billing → Actions 분
  - 대화형 세션에서 `/usage`를 열어 경고 목록과 비율을 이슈 댓글에 한 번 기록함(경고 4건이 나오고 한 줄 해결책이 붙는 것은 2026-10-28 확인, [Issue #233](https://github.com/yanos0218/AI/issues/233))
  - 비율은 겹침 값이라 합산하지 않고, 전월과 같은 경고가 계속 나오는지만 봄
- [ ] 9. 이슈 정리
  - 열린 Issue(`gh issue list --state open`) 우선순위 재검토. 웹 업로드 버전([install.md](install.md))이 낡았는지 확인
  - 파생 관계인데 sub-issue로 안 묶인 것 없는지도 함께: 본문에서 다른 이슈 번호(`#N`)를 파생 의미로 언급한 것 찾아 대조(`docs/issue-format.md` "이슈 수명 관리")
  - 예약 실행 확인: `gh run list --workflow lint.yml --event schedule --limit 3`의 최근 실행이 2주 안인지 봄. GitHub 예약은 몇 시간 늦거나 건너뛸 수 있고, 공개 저장소는 60일간 활동이 없으면 꺼짐. 없으면 Actions 화면에서 워크플로 사용 상태부터 확인([Issue #318](https://github.com/yanos0218/AI/issues/318))
- [ ] 10. 검토표 갱신
  - docs/review-vs-official.md에서 상태가 바뀐 행 갱신. 새로 발견한 문제·제안은 Issue로(`task`/`bug` 라벨, 2026-09-12부터 파일 대신). 새 기능은 조사 규칙대로 조사해 `research` 라벨 이슈로
- [ ] 11. 릴리즈 판단
  - [Unreleased]가 비어 있지 않고 다른 기기 설치가 예정돼 있으면 컷(versioning.md 컷 시점)
- [ ] 12. 크램 검사 예외 검토
  - `.claude/cram-exceptions.txt`에 쌓인 오탐에서 공통 패턴이 보이면 `base/hooks/check-cram.py` 휴리스틱이나 `docs-format.md` 예외 규칙에 반영
- [ ] 13. 이슈 형식 검사 드리프트
  - `docs/issue-format.md`의 라벨별 필수 헤딩과 `.github/workflows/issue-format-check.yml`의 헤딩 목록이 일치하는지 대조. 문서만 바뀌고 워크플로가 낡았으면 같이 고침
- [ ] 14. HANDOFF "마지막 월 점검" 갱신
```

관련 항목: [Issue #42](https://github.com/yanos0218/AI/issues/42) 정의, [Issue #43](https://github.com/yanos0218/AI/issues/43) 대조·이력, [Issue #9](https://github.com/yanos0218/AI/issues/9) 메모리 수집, [Issue #16](https://github.com/yanos0218/AI/issues/16) insights, [Issue #33](https://github.com/yanos0218/AI/issues/33)·[Issue #10](https://github.com/yanos0218/AI/issues/10) 사용량, [Issue #49](https://github.com/yanos0218/AI/issues/49) 보드 크기.

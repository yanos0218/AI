# 기본 모델·effort 기준

개발 작업의 기본 모델과 effort를 모든 기기에서 같게 맞추는 기준임. 결정 근거는 [Issue #187](https://github.com/yanos0218/AI/issues/187), 조사는 [Issue #177](https://github.com/yanos0218/AI/issues/177).

## 결정 (2026-10-21, 2026-12-25 5.6으로 갱신)

- 기본은 Sonnet 5.6, effort는 medium([Issue #357](https://github.com/yanos0218/AI/issues/357), 2026-12-25 Sonnet 5.5에서 올림)
  - 원본은 [base/settings.example.json](../base/settings.example.json)의 `model`·`effortLevel`·`modelSettings`
  - 같은 방식으로 `language: korean`(응답 언어)도 맞춤([Issue #223](https://github.com/yanos0218/AI/issues/223), 영어 진행 설명 줄이기)
    - 효과는 [tools/eng-scan.py](../tools/eng-scan.py)로 월별 영어 우세 블록 비율을 비교함, 2026-10-28 기준선은 9월 5.3%·10월 3.5%(10월 26일 반영 전후가 섞임)
  - `tools/install.sh`가 설치할 때마다 이 값으로 맞춤(기기에서 `/model`로 바꿔 둔 값도 되돌아옴)
- 모델은 별칭(`sonnet`)이 아니라 전체 ID로 적음
  - 별칭이 가리키는 버전이 CLI 버전마다 달라, 기기 간 차이의 원인이 되기 때문
  - 새 모델이 나오면 원본의 ID를 직접 올림
- `modelSettings`의 5.5 두 항목은 구버전 기기를 위해 남기고 5.6 항목은 추가하지 않음
  - 2.1.353과 2.1.358에서 최상위 `effortLevel: low`만 줘도 Opus 5.6·Sonnet 5.6·Opus 5.5가 시작 화면에 `low`로 표시됨(2026-12-25, 요청 단위 적용은 미확인)
  - 예전에 적은 "최상위 `effortLevel`은 Opus 5.5에서 무시됨"은 이 확인과 어긋나므로 5.5 항목을 지우지 않고 유지만 함

## 작업별로 고르는 기준

| 작업 | 모델 | effort |
| --- | --- | --- |
| 기능 구현·일반 수정 | Sonnet 5.6 | medium |
| 기계적 작업(이름 바꾸기 등) | Sonnet 5.6 | low |
| 설계·어려운 디버깅·코드 리뷰 | Opus 5.6으로 올림([올리는 때](#판단-모델을-올리는-때)) | medium, 막히면 high |
| 장시간 무인 실행 | Fable 5.2<br>사용 크레딧으로 청구될 수 있어 실행 전 확인 | 개별 판단 |

- 근거는 공식 costs 문서("Sonnet handles most coding tasks well", Opus는 복잡한 설계·다단계 추론에만)와 claude.dev 글(2026-09-22~25, 제작자 측정)
- 작업 종류별 공식 권장 표는 없음(미확인)
- 모델별 구독 한도 소모 배율은 공식 수치가 없고, 2026-10-24에 이 계정에서 [tools/measure-model.sh](../tools/measure-model.sh)로 실측함([Issue #178](https://github.com/yanos0218/AI/issues/178))
  - 같은 읽기 전용 작업(규칙 위반 5개 찾기) 1회당 5시간 한도 소모는(5.5 기준) Opus 5.5가 4%p(1회), Sonnet 5.5가 평균 1.5%p(2회, 1%p와 2%p)
  - 대략 2~3배로 보이나 표본이 작고 사용률 눈금이 1%p라 거칠며 회차마다 토큰 사용량 차이가 커서 확정 배율은 아님
  - 정답은 Opus 5/5, Sonnet 9/10(한 회차에서 오답 1개)
  - 도구는 모델마다 목표 몫 3%p를 채우면 다음 모델로 넘어가 Opus는 1회만 돌았음

## 올리고 내리는 법

- 모델
  - `/model`만 입력해 선택기를 열고 `s`를 누르면 그 세션만 바뀜(선택기 안내 문구 "s to use this session only")
  - `/model <이름>`(`/model opus` 등)과 선택기의 enter는 `~/.claude/settings.json`의 `model`을 기본값으로 저장함(2026-12-25 2.1.353·2.1.358에서 확인)
    - 저장된 값은 설치 때 원본 값으로 되돌아오므로, 오래 바꾸려면 원본을 고침
  - 올리는 이름은 어느 버전에서나 `/model opus`, 가리키는 모델만 CLI 버전에 따라 다름
    - 2.1.354 이상은 Opus 5.6
    - 2.1.354 미만은 Opus 5.5(2026-12-25 2.1.353 대화형에서 `Set model to Opus 5.5`로 확인)
    - 5.6을 쓰려면 CLI·확장을 먼저 올림
    - 셸에 `ANTHROPIC_DEFAULT_OPUS_MODEL`이 설정돼 있으면 그 값이 우선하므로, 구버전에서는 5.6으로 고정돼 `/model opus`가 거절됨
- effort
  - `/effort <수준>`으로 바꿈
  - 세션 중에 바꿔도 캐시는 유지됨(claude.dev 글)
- plan 모드에서만 Opus를 쓰는 `opusplan` 별칭은 도입하지 않음
  - 한도 소모 배율이 대략 2~3배로 추정될 뿐 표본이 작아 보류 유지

## 판단 모델을 올리는 때

평소는 Sonnet 5.6으로 하고, 아래 때만 Opus로 올렸다가 끝나면 내림. 기준은 아직 가설이며 월 점검에서 Opus 사용 세션 수와 재요청 건수를 대조해 고침([Issue #357](https://github.com/yanos0218/AI/issues/357)).

| 때 | 내려오는 시점 |
| --- | --- |
| 새 기능·동작 변경의 설계를 제시하기 직전 | 설계 승인 뒤 구현을 시작할 때 |
| 같은 버그·실패를 2번 시도해도 안 풀릴 때 | 원인을 찾은 뒤 |
| `base/` 승격과 릴리즈 컷 전의 리뷰 | 리뷰가 끝났을 때 |
| 훅·권한·비밀 파일처럼 보안이 걸린 설계 | 설계가 끝났을 때 |

- 올리지 않는 경우는 이름 바꾸기·문서 갱신·조회·이슈 정리 같은 기계적 작업
- 설계만 맡길 세션이면 `claude --model opus`로 새로 시작해도 됨
- 근거의 한계
  - 2026-11-20 이후 실사용 세션 38개는 사실상 전부 Sonnet이었고 Opus로 올린 기록이 없어, 이 기준이 효과가 있었다는 실측은 아직 없음
  - 같은 읽기 전용 작업(규칙 위반 5개 찾기)을 모델당 1회 돌린 결과는 네 모델 모두 5/5였고 비용은 Sonnet 5.5 $0.277, Sonnet 5.6 $0.306, Opus 5.5 $0.574, Opus 5.6 $0.619였음(품질 차이는 가리지 못함, 표본 1회)
  - Opus 5.6의 한도 소모 배율은 미측정이며 2027-01-03까지 유료 플랜 한도가 2배라 그 뒤에 잼

## 기기에서 어긋났는지 보는 법

- `bash tools/check-install.sh`
  - 설치본 `settings.json`의 세 키가 원본과 같은지 대조
- `bash tools/fingerprint.sh`
  - `settings model`, `settings modelSettings`, `모델 환경변수` 줄을 기기끼리 비교
  - `5.6 별칭 요구 버전` 줄은 터미널 CLI와 VS Code 확장 중 낮은 쪽이 2.1.354 이상인지, `/model opus`가 5.6과 5.5 중 어느 쪽으로 풀리는지 알려 줌(`check-install.sh`에도 같은 구역이 나옴, 어긋남이 아니라 안내)
- 새 세션이 다른 모델로 시작하는 공식 원인(model-config 문서)
  - 선택기에서 `s`·`--model`로 그 세션에만 적용한 경우
  - 프로젝트·관리형 settings의 `model`, 셸의 `ANTHROPIC_MODEL`, 조직 기본값이 더 높은 우선순위인 경우
  - `~/.claude/settings.json`에 쓰지 못한 경우
  - `--resume`·`--continue`로 재개해 저장된 모델이 유지된 경우

## 한계

- 5.5 모델 ID는 CLI v2.1.284 이상이 필요함
  - Sonnet 5.5는 v2.1.284, Opus 5.5는 v2.1.280, Haiku 5.5는 v2.1.293 이상
  - 구버전 기기는 `fingerprint.sh`의 CLI 버전 줄로 확인하고 CLI를 올림
- 5.6은 CLI v2.1.354 이상에서 선택기·`/model opus`로 쓸 수 있음(공식 최소 버전 문서는 못 찾았고 2026-12-25 이 Mac의 2.1.353·2.1.358 대화형 실행으로 확인)
  - 기본 모델의 5.6 전체 ID는 2.1.353에서도 시작해서 응답함
  - 별칭이 가리키는 모델은 CLI 버전이 정함(변수를 뺀 `claude -p`에서 2.1.353은 5.5, 2.1.358은 5.6)
  - 셸의 `ANTHROPIC_DEFAULT_OPUS_MODEL`·`ANTHROPIC_DEFAULT_SONNET_MODEL`이 별칭보다 우선함, 이 Mac의 VS Code 설정(`Claude Code: Environment Variables`)에 5.6 값이 들어 있어 VS Code에서 띄운 모든 `claude`가 상속함(2026-12-25 사용자가 `echo`와 설정 화면으로 확인), 그래서 별칭 시험은 `env -u`로 변수를 뺀 뒤에 함
  - 고정이 필요한 모델은 전체 ID로 적음
  - npm `stable` 채널은 2026-12-25에 2.1.352라 그 채널을 쓰는 기기는 5.6을 받지 못할 수 있음
- 서브에이전트 모델은 이 설정과 별개
  - 각 에이전트 파일의 `model`이 정하고, 그 밖의 서브에이전트는 [subagents.md](../base/claude-md-details/subagents.md)가 Sonnet으로 정함

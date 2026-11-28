#!/usr/bin/env bash
# pdf-extract의 판정 함수 시험(Issue #297, Issue #298). CI에는 MarkItDown이 없어 가짜 글줄과 글자로 확인한다.
# 실제 PDF 변환은 시험하지 못하므로 pdf2md.py를 바꾼 뒤에는 MarkItDown 가상환경에서 표본 PDF를 직접 돌린다.
#   bash tests/test-pdf2md.sh
set -u
cd "$(dirname "${0}")/.." || exit 1
py=""
for c in python3 python; do
  p="$(command -v "${c}" 2>/dev/null)" && "${p}" -c 'import sys' >/dev/null 2>&1 && { py="${p}"; break; }
done
if [[ -z "${py}" ]]; then echo "미검증: 실행되는 python이 없음"; exit 0; fi

# 접두어 없이 한글을 출력해야 함(Issue #299). 한글 Windows의 기본 인코딩 cp949에서 긴 줄표가 든 이름으로 확인한다
out="$(PYTHONIOENCODING=cp949 PYTHONDONTWRITEBYTECODE=1 "${py}" base/skills/pdf-extract/scripts/pdf2md.py '없는파일—.pdf' 2>&1)"; rc=$?
if [[ "${rc}" -ne 1 || "${out}" != 'ERROR 파일 없음: 없는파일—.pdf'* ]]; then
  echo "실패: cp949 환경의 한글 출력(종료 코드 ${rc}) ${out}"; exit 1
fi
echo "cp949 환경 출력 통과"

PYTHONIOENCODING=utf-8 PYTHONDONTWRITEBYTECODE=1 "${py}" - <<'EOF'
import os
import sys
import tempfile
from collections import namedtuple

sys.path.insert(0, 'base/skills/pdf-extract/scripts')
import pdf2md as m

Line = namedtuple('Line', 'x0 x1 width')
count = [0, 0]


def check(name, got, want):
    count[got != want] += 1
    if got != want:
        print('실패: {} (결과 {!r}, 기대 {!r})'.format(name, got, want))


def lines(x0, x1, n):
    return [Line(x0, x1, x1 - x0)] * n


W = 600
left, right = lines(40, 290, 30), lines(310, 560, 30)
def page(items):
    return m.column_counts(W, items)


def doc(*pages):
    return m.is_two_column(*[sum(v) for v in zip(*pages)])


check('줄 수 세기', page(left + right + lines(40, 560, 3) + lines(40, 100, 5)), (30, 30, 63))
check('2단', doc(page(left + right)), True)
check('2단에 가로지르는 제목 몇 줄', doc(page(left + right + lines(40, 560, 3))), True)
check('1단', doc(page(lines(40, 560, 40))), False)
check('한쪽 단만', doc(page(left)), False)
check('오른쪽 줄이 기준보다 적음', doc(page(lines(40, 290, 20) + lines(310, 560, 9))), False)
check('오른쪽 줄이 기준 개수', doc(page(lines(40, 290, 20) + lines(310, 560, 10))), True)
check('좁은 표 칸', doc(page(lines(40, 160, 30) + lines(400, 520, 30))), False)
check('빈 쪽', doc(page([])), False)
check('절반은 아님', doc((15, 15, 60)), False)
check('절반 초과', doc((16, 15, 60)), True)
check('좌우 쏠림 20%', doc((80, 20, 100)), True)
check('좌우 쏠림 20% 미만', doc((81, 19, 100)), False)
one_side = page(left + lines(310, 400, 30))
check('그림이 한 단을 차지한 쪽이 많아도 문서 전체로 판정', doc(page(left + right), one_side, one_side), True)
check('1단 문서에 2단 부록 조금', doc(page(left + right), *[page(lines(40, 560, 40))] * 3), False)

clean = '정상적으로 추출되는 한국어 문장입니다. ' * 20
broken = '(cid:12)' * 100
check('깨진 쪽 번호', m.bad_pages([clean] * 150 + [broken]), [151])
check('가운데 깨진 쪽 둘', m.bad_pages([clean, broken, clean, '�' * 100]), [2, 4])
check('깨진 쪽 없음', m.bad_pages([clean, clean]), [])
check('기준 5%는 정상', m.bad_pages(['가' * 95 + '�' * 5]), [])
check('기준 5% 초과', m.bad_pages(['가' * 94 + '�' * 6]), [1])
check('글자가 거의 없는 쪽 제외', m.bad_pages(['\ufffd' * (m.LOW_PAGE - 1)]), [])
check('low_pages에 안 잡히는 짧은 cid 쪽은 표시', m.bad_pages(['(cid:1)' * (m.LOW_PAGE - 1)]), [1])

def reader(first, second):
    calls = []

    def read(all_texts):
        calls.append(all_texts)
        return (second if all_texts else first), [0, 0, 0]

    return read, calls


read, calls = reader([clean], [])
check('글자가 있으면 한 번만 읽음', (m.pick_pages(read)[2], calls), (False, [False]))
read, calls = reader(['가' * 2] * 3, [clean] * 3)
check('글자가 적으면 안까지 다시 읽음', (m.pick_pages(read), calls), (([clean] * 3, [0, 0, 0], True), [False, True]))
read, calls = reader([''], [''])
check('스캔본은 다시 읽어도 글자 없음', m.average_chars(m.pick_pages(read)[0]), 0)
check('기준 글자 수면 다시 읽지 않음', m.pick_pages(reader(['가' * m.AVG_SCANNED], [])[0])[2], False)
check('빈 문서 평균', m.average_chars([]), 0)


def ignored(name, before=None):
    with tempfile.TemporaryDirectory() as tmp:
        d = os.path.join(tmp, name)
        os.makedirs(d)
        path = os.path.join(d, '.gitignore')
        if before is not None:
            with open(path, 'w') as f:
                f.write(before)
        m.ignore_out_dir(d + os.sep)
        if not os.path.exists(path):
            return None
        with open(path) as f:
            return f.read()


check('출력 폴더에 .gitignore 생성', ignored(m.OUT_DIR_NAME), '*\n')
check('있는 .gitignore는 그대로', ignored(m.OUT_DIR_NAME, 'a\n'), 'a\n')
check('다른 폴더는 건드리지 않음', ignored('docs'), None)

print('통과 {} / 실패 {}'.format(count[0], count[1]))
sys.exit(1 if count[1] else 0)
EOF

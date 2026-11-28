#!/usr/bin/env python3
"""PDF를 MarkItDown으로 마크다운 텍스트로 바꾸고, 믿을 수 있는 텍스트인지 먼저 판정한다.

사용법: python pdf2md.py <PDF 경로> [출력 폴더(기본: 임시 폴더)]
종료 코드와 첫 줄
  0 OK        변환 완료. out=<md 경로>, low_pages=<글자가 거의 없는 쪽 번호(그림 쪽일 수 있음)>
              engine=<markitdown|pdfminer> — 2단 문서면 pdfminer(MarkItDown은 2단 본문을 표로 오인해 뒤섞음)
                글자가 그림 요소 안에 든 문서도 pdfminer(MarkItDown은 단어를 모두 붙여 냄)
              two_column=<문서 전체의 왼쪽 단 줄 수>/<오른쪽 단 줄 수>/<본문 줄 수>(판정 근거)
              garbled_pages=<일부만 깨졌을 때 그 쪽 번호>, garbled_pdf=<그 쪽만 모은 PDF 경로(직접 읽기용)>
              engine=pdfminer면 둘째 줄에 표를 원본으로 확인하라는 안내를 출력한다
  1 ERROR     파일 없음·읽기 실패
  2 MISSING   Python 3.10 미만, 또는 markitdown(0.1.6 이상) 미설치·낡은 버전 — 설치는 사용자 확인 후
  3 SCANNED   쪽당 글자 수가 적어 스캔본으로 판정 — 변환 결과를 쓰지 않는다(빈 결과를 성공으로 오인하는 사고 방지)
  4 GARBLED   글자는 있지만 "(cid:1234)"·대체 문자로 깨짐 — 변환 결과를 쓰지 않는다(한글 CID 폰트, pdfminer.six #1035)
"""
import io
import os
import re
import sys
import tempfile

MIN_VERSION = (0, 1, 6)   # 0.1.4에서 CVE-2025-64512 패치, 0.1.6에서 PDF 변환 메모리 증가 수정
AVG_SCANNED = 100         # 쪽당 평균 글자 수가 이보다 적으면 스캔본
LOW_PAGE = 20             # 이보다 적은 쪽은 그림·스캔 쪽으로 보고 low_pages에 적는다
GARBLED_RATIO = 0.05      # 깨진 글자(cid 토큰·대체 문자)가 문서 전체나 한 쪽의 5%를 넘으면 깨진 것으로 본다
# 2단 판정: 문서 전체의 본문 줄을 합쳐 본다. 쪽마다 판정하면 그림·표가 한쪽 단을 차지한 쪽이 빠진다(Issue #298)
# 한쪽 단 줄이 본문 줄의 절반을 넘고, 좌우에 각각 COL_MIN_LINES개 이상이며, 적은 쪽이 COL_MIN_BALANCE 이상이면 2단
COL_MIN_LINES = 10
COL_MIN_SHARE = 0.5
COL_MIN_BALANCE = 0.2
COL_LINE_WIDTH = 0.25     # 쪽 폭 대비. 이보다 넓은 줄만 본문 줄로 센다(좁은 표 칸 제외)
COL_LEFT_END = 0.54       # 왼쪽 단의 줄은 이 위치 전에 끝난다
COL_RIGHT_START = 0.46    # 오른쪽 단의 줄은 이 위치 뒤에서 시작한다
COL_WIDE = 0.55           # 이보다 넓으면 단 하나에 속하지 않는 줄
# pdfminer의 글 덩어리 묶음 간격(줄 높이 대비, 기본 0.5). 줄 간격이 넓은 한글 논문은 기본값이면 좌우 단이 한 줄씩 섞인다(Issue #298)
LINE_MARGIN = 1.0
OUT_DIR_NAME = 'pdf-extract-out'  # 작업 폴더 안에 만드는 출력 폴더 이름(SKILL.md와 같게)


def parse_version(text):
    """'0.1.8b1' 같은 베타 표기도 앞 세 숫자로 비교한다."""
    m = re.match(r'(\d+)\.(\d+)\.(\d+)', text)
    return tuple(int(x) for x in m.groups()) if m else (0, 0, 0)


def garbled_ratio(text):
    """"(cid:123)" 토큰은 원래 글자 하나로 치고, 대체 문자와 함께 전체 대비 비율을 낸다."""
    cid = len(re.findall(r'\(cid:\d+\)', text))
    bad = cid + text.count('�')
    total = len(''.join(re.sub(r'\(cid:\d+\)', '_', text).split()))
    return bad / total if total else 0.0


def bad_pages(texts):
    """깨진 비율이 기준을 넘는 쪽 번호. 글자가 거의 없는 쪽은 low_pages가 다룬다."""
    return [i for i, t in enumerate(texts, 1)
            if len(''.join(t.split())) >= LOW_PAGE and garbled_ratio(t) > GARBLED_RATIO]


def text_lines(element, line_type, container_type):
    """pdfminer 레이아웃 요소에서 글줄만 꺼낸다."""
    if isinstance(element, line_type):
        yield element
    elif isinstance(element, container_type):
        for child in element:
            yield from text_lines(child, line_type, container_type)


def column_counts(page_width, lines):
    """한 쪽의 (왼쪽 단, 오른쪽 단, 본문) 줄 수. lines는 x0·x1·width를 가진 글줄 목록."""
    body = [l for l in lines if l.width > page_width * COL_LINE_WIDTH]
    narrow = [l for l in body if l.width <= page_width * COL_WIDE]
    left = sum(1 for l in narrow if l.x1 <= page_width * COL_LEFT_END)
    right = sum(1 for l in narrow if l.x0 >= page_width * COL_RIGHT_START)
    return left, right, len(body)


def is_two_column(left, right, body):
    """문서 전체를 합친 줄 수로 판정한다."""
    fewer = min(left, right)
    return (fewer >= COL_MIN_LINES and left + right > body * COL_MIN_SHARE
            and fewer >= (left + right) * COL_MIN_BALANCE)


def average_chars(texts):
    return sum(len(''.join(t.split())) for t in texts) / len(texts) if texts else 0


def pick_pages(read):
    """read(all_texts)는 (쪽별 글, 단 줄 수)를 돌려준다. 글자가 적을 때만 그림 요소 안까지 다시 읽는다(Issue #300).
    처음부터 안까지 읽으면 멀쩡한 문서에 깨진 쪽이 새로 잡힌다. 셋째 값은 다시 읽었는지 여부."""
    texts, columns = read(False)
    if average_chars(texts) >= AVG_SCANNED:
        return texts, columns, False
    texts, columns = read(True)
    return texts, columns, True


def ignore_out_dir(out_dir):
    """작업 폴더에 만든 출력 폴더가 실수로 커밋되지 않게 한다. 다른 이름의 폴더와 있는 .gitignore는 건드리지 않는다."""
    path = os.path.join(out_dir, '.gitignore')
    if os.path.basename(os.path.abspath(out_dir)) == OUT_DIR_NAME and not os.path.exists(path):
        with open(path, 'w', encoding='utf-8') as f:
            f.write('*\n')


def utf8_stdout():
    """환경변수 접두어 없이 한글을 출력한다. 접두어가 붙은 명령은 읽기 차단 설정에서 거부된다(Issue #299)."""
    if hasattr(sys.stdout, 'reconfigure'):
        sys.stdout.reconfigure(encoding='utf-8')
    else:  # Python 3.6
        sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8', line_buffering=True)


def main():
    utf8_stdout()
    if len(sys.argv) < 2:
        print('ERROR 사용법: python pdf2md.py <PDF> [출력 폴더]')
        return 1
    pdf = sys.argv[1]
    out_dir = sys.argv[2] if len(sys.argv) > 2 else tempfile.gettempdir()
    if not os.path.isfile(pdf):
        print(f'ERROR 파일 없음: {pdf}')
        return 1
    if sys.version_info < (3, 10):
        print(f'MISSING Python {sys.version.split()[0]} — markitdown은 3.10 이상 필요')
        return 2
    try:
        import markitdown
        from markitdown import MarkItDown
        import pypdfium2
        from pdfminer.high_level import extract_pages, extract_text
        from pdfminer.layout import LAParams, LTContainer, LTTextContainer, LTTextLine
    except ImportError:
        print('MISSING markitdown[pdf] 미설치')
        return 2
    if parse_version(markitdown.__version__) < MIN_VERSION:
        print(f'MISSING markitdown {markitdown.__version__} — 0.1.6 이상 필요')
        return 2

    def read(all_texts):
        texts, columns = [], [0, 0, 0]
        for page in extract_pages(pdf, laparams=LAParams(all_texts=all_texts)):
            # 그림 요소 안의 글은 all_texts일 때만 글 덩어리가 되며, 안으로 들어가야 보인다
            inner = LTContainer if all_texts else LTTextContainer
            boxes = [b for el in page for b in text_lines(el, LTTextContainer, inner)]
            texts.append(''.join(b.get_text() for b in boxes))
            lines = [l for b in boxes for l in text_lines(b, LTTextLine, LTTextContainer)]
            columns = [a + b for a, b in zip(columns, column_counts(page.width, lines))]
        return texts, columns

    try:
        texts, columns, in_figure = pick_pages(read)
    except Exception as e:  # 암호·손상 PDF
        print(f'ERROR PDF 읽기 실패: {e}')
        return 1
    counts = [len(''.join(t.split())) for t in texts]
    pages = len(counts)
    avg = average_chars(texts)
    low = [i + 1 for i, c in enumerate(counts) if c < LOW_PAGE]
    if pages == 0 or avg < AVG_SCANNED:
        print(f'SCANNED pages={pages} avg_chars_per_page={avg:.0f}')
        return 3
    ratio = garbled_ratio(''.join(texts))
    if ratio > GARBLED_RATIO:
        print(f'GARBLED pages={pages} garbled_ratio={ratio:.0%}')
        return 4

    engine = 'pdfminer' if in_figure or is_two_column(*columns) else 'markitdown'
    if engine == 'pdfminer':
        text = extract_text(pdf, laparams=LAParams(line_margin=LINE_MARGIN, all_texts=in_figure))
    else:
        text = MarkItDown().convert(pdf).text_content
    os.makedirs(out_dir, exist_ok=True)
    ignore_out_dir(out_dir)
    stem = os.path.join(out_dir, os.path.splitext(os.path.basename(pdf))[0])
    out = stem + '.md'
    with open(out, 'w', encoding='utf-8') as f:
        f.write(text)
    lines = text.count('\n') + 1
    bad = bad_pages(texts)
    bad_pdf = '-'
    if bad:
        source, part = pypdfium2.PdfDocument(pdf), pypdfium2.PdfDocument.new()
        part.import_pages(source, [n - 1 for n in bad])
        bad_pdf = stem + '.garbled.pdf'
        part.save(bad_pdf)
    print(f'OK pages={pages} chars={len(text)} lines={lines} low_pages={",".join(map(str, low)) or "-"} '
          f'engine={engine} two_column={"/".join(map(str, columns))} garbled_pages={",".join(map(str, bad)) or "-"} '
          f'garbled_pdf={bad_pdf} out={out}')
    if engine == 'pdfminer':
        print(f'표 확인: pdfminer 변환본이라 표의 칸이 풀려 있음. 표의 값을 답하기 전에 Read로 원본을 직접 읽어 확인: {pdf}')
    return 0


if __name__ == '__main__':
    sys.exit(main())

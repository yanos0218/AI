"""bulk-read-log 본체(Issue #144). 서브에이전트에 맡기지 않고 직접 실행한 대량 조회 명령을 기록만 한다.
기록 훅이라 오류가 나면 조용히 통과한다(기록 한 줄이 빠질 뿐)."""
import datetime
import io
import os
import re

import hooklib as h

# --limit 단독 기준은 100 이상(Issue #262: 세션 시작 때 쓰는 `gh issue list --limit 50`은 출력이 20줄 안팎이라 오탐이었다)
API = re.compile(r'gh\s+api[^\n]*/(issues|comments)[^\n]*--jq')
LIST = re.compile(r'gh\s+issue\s+list[^\n]*--json[^\n]*(body|comments)|--limit\s+[1-9][0-9]{2,}|git\s+log[^\n]*-p[^\n]*--all')
SEGMENT = re.compile(r'\n|;|&&|\|\|')
# 결과를 파일로 저장하는 명령은 대화 컨텍스트에 쌓이지 않는다(2>&1, >/dev/null은 파일 저장이 아님)
FILE_OUT = re.compile(r'(?<![0-9&>])>{1,2}\s*(?!/dev/null|&)[^\s|&;>]')
# --jq/-q 식이 본문(body)이나 댓글 전체를 내지 않으면 출력이 좁혀진 조회다(Issue #353). 식은 따옴표 안이라 가린 사본이 아닌 원문에서 본다
JQ_EXPR = re.compile(r'(?:--jq|\s-q)[ =]+(.*)$', re.S)
JQ_WIDE = re.compile(r'body|comments(?!\s*\|\s*length)')


def narrowed(raw_seg):
    """--jq/-q 식이 있고 그 식이 본문·댓글 전체를 내지 않으면 True."""
    m = JQ_EXPR.search(raw_seg)
    return bool(m) and not JQ_WIDE.search(m.group(1))


def is_bulk(masked, raw=None):
    """가린 명령에서 대량 조회로 볼 부분이 있는지. 명령을 ; && || 줄바꿈으로 나눠 조각마다 보고, 파일로 저장하는 조각은 뺀다.
    raw는 masked와 길이가 같은 원문(따옴표 안 jq 식을 보려고 받음). gh api 조각은 --jq가 기준의 일부라 좁혀진 것으로 치지 않는다."""
    raw = masked if raw is None else raw
    start = 0
    for m in list(SEGMENT.finditer(masked)) + [None]:
        end = m.start() if m else len(masked)
        seg, rseg = masked[start:end], raw[start:end]
        if m:
            start = m.end()
        if FILE_OUT.search(seg):
            continue
        if API.search(seg) or (LIST.search(seg) and not narrowed(rseg)):
            return True
    return False


HEADER = ('# 대량 조회 로그 (bulk-read-log 훅이 자동 기록)\n\n서브에이전트 위임 없이 직접 실행한, 대량 조회로 보이는 명령들. '
          '쌓인 개수가 session-start-check.sh 기준을 넘으면 다음 세션에서 알려준다. 검토 후 비운다(월 점검 3번과 같은 방식).\n\n'
          '| 시각 | 명령 | 작업 폴더 |\n| --- | --- | --- |\n')


def main():
    inp = h.read_input()
    if inp.get('agent_id'):          # 서브에이전트 안의 호출은 위임한 것이라 대상 아님(Issue #134)
        return
    cmd = h.command_of(inp)
    # 따옴표·heredoc 안의 글은 실행되는 명령이 아니므로 가리고 본다(순서 문제는 hooklib.mask_command, Issue #262·#263)
    if not is_bulk(h.mask_command(cmd), cmd):
        return
    log = os.path.join(h.HOME, 'bulk-read-log.md')
    new = not os.path.isfile(log)
    with io.open(log, 'a', encoding='utf-8', newline='\n') as f:
        if new:
            f.write(HEADER)
        f.write(f"| {datetime.datetime.now().strftime('%Y-%m-%d %H:%M')} | {h.one_line(cmd)} | {inp.get('cwd') or os.getcwd()} |\n")


if __name__ == '__main__':
    try:
        main()
    except Exception as e:  # 기록 훅: 실패해도 작업을 막지 않는다
        h.log_error('bulk-read-log', e)

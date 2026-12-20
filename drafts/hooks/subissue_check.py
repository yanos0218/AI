"""subissue-check 본체(초안, Issue #332). 남은 작업을 댓글에만 쌓지 않게 한다.
gh issue comment 본문의 '남은 작업·남은 제안·남은 과제·후속 작업' 등으로 끝나는 제목의 절에 이슈 번호가 없는 항목이 있으면 deny.
'없음' 한 줄은 통과. '남은 미검증' 절은 close-check가 맡으므로 보지 않는다. 본문을 읽지 못하면 ask.
훅이 못 보는 것: 다른 이름의 절, 웹 화면에서 단 댓글, 댓글 수정 API.
명령 나누기는 close_check.py를 그대로 쓴다. .claude/hooks/로 옮길 때 아래 경로 두 줄을 지운다."""
import io
import os
import re
import shlex
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '..', '.claude', 'hooks'))
sys.path.insert(0, os.path.join(HERE, '..', '..', 'base', 'hooks'))
import close_check as c  # noqa: E402
import hooklib as h  # noqa: E402

HEADING = re.compile(r'#{2,4}\s+(.*)')
# 제목이 남은 일을 가리키며 끝날 때만 대상이다(뒤의 괄호는 허용). "남은 제안 검토"·"후속 작업 완료"는 결과 보고라 뺀다.
TARGET = re.compile(r'(?:남은\s*(?:제안|작업|과제|일)|후속\s*(?:작업|과제|제안)|^후속$)(?:\s*\([^)]*\))?$')
ITEM = re.compile(r'(?:[-*+]|\d+\.)\s')
ISSUE = re.compile(r'(?<![\w&])#\d+|/issues/\d+')
NONE = re.compile(r'(?:[-*]\s+)?없음\.?')


class Unreadable(Exception):
    pass


def body_of(cmd, start, cwd):
    """댓글 명령에서 본문을 꺼낸다. 본문 옵션이 없으면 None."""
    seg = c.segment(cmd, start)
    try:
        words = shlex.split(seg.replace('\\\n', ' '), comments=True)
    except ValueError:
        raise Unreadable()
    for i, word in enumerate(words):
        name, eq, val = word.partition('=') if word.startswith('--') else (word, '', '')
        if name not in ('-b', '--body', '-F', '--body-file'):
            continue
        if not eq:
            val = words[i + 1] if i + 1 < len(words) else ''
        if name in ('-b', '--body'):
            if '$(' in val or val.startswith('$'):
                raise Unreadable()
            return val
        if val == '-':
            spans = [s for s in h.heredoc_spans(cmd) if s[0] > start]
            if not spans:
                raise Unreadable()
            return cmd[spans[0][0]:spans[0][1]]
        path = c.native(os.path.expanduser(val))
        try:
            with io.open(os.path.join(cwd or '.', path), encoding='utf-8', errors='replace') as f:
                return f.read()
        except (OSError, IOError):
            raise Unreadable()
    return None


def sections(body):
    """(절 제목, 빈 줄을 뺀 줄 목록). 대상 제목의 절만."""
    found, current, fenced = [], None, False
    for line in body.replace('\r', '').split('\n'):
        if line.lstrip().startswith('```'):
            fenced = not fenced
            continue
        if fenced:
            continue
        m = HEADING.match(line)
        if m:
            current = None
            if TARGET.search(m.group(1).strip()):
                current = (m.group(1).strip(), [])
                found.append(current)
        elif current and line.strip() and not re.match(r'(Refs|Co-Authored-By)\b', line):
            current[1].append(line)
    return found


def items(lines):
    """목록 항목(하위 줄 포함)과 표의 내용 줄. 그 밖의 글은 한 덩어리로 본다."""
    out, table = [], 0
    for line in lines:
        if line.startswith('|'):
            table += 1
            if table > 2:           # 머리글과 구분선은 항목이 아니다
                out.append(line)
            continue
        table = 0
        if ITEM.match(line) or not out:
            out.append(line)
        else:
            out[-1] += '\n' + line
    return out


def missing(body):
    """이슈 번호가 없는 (절 제목, 항목 첫 줄) 목록."""
    bad = []
    for title, lines in sections(body):
        if len(lines) == 1 and NONE.fullmatch(lines[0].strip()):
            continue
        bad += [(title, h.one_line(item.split('\n')[0], 60)) for item in items(lines) if not ISSUE.search(item)]
    return bad


def main():
    inp = h.read_input()
    cmd = h.command_of(inp)
    masked = h.mask_command(cmd)
    bad, unread = [], False
    for m in c.starts(masked, c.COMMENT):
        try:
            body = body_of(cmd, m.start(), inp.get('cwd'))
        except Unreadable:
            unread = True
            continue
        if body:
            bad += missing(body)
    if bad:
        listed = ' / '.join('[{}] {}'.format(t, line) for t, line in bad[:5])
        h.decision('deny', 'subissue-check: 남은 작업에 이슈 번호가 없는 항목 {}건: {}. 항목마다 sub-issue를 만들고'
                   '("gh issue create --parent 원본번호") 번호를 적은 뒤 다시 게시함. 남은 것이 없으면 "없음" 한 줄'
                   .format(len(bad), listed))
    elif unread:
        h.decision('ask', 'subissue-check: 댓글 본문을 읽지 못함(파일이 아직 없거나 $(...) 사용). '
                   '본문 파일을 먼저 만들고 게시 명령을 따로 실행하면 확인 창이 뜨지 않음')


if __name__ == '__main__':
    main()

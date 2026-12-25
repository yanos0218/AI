"""comment-heading 본체(초안). 댓글의 소제목을 목록 항목으로 쓰지 않게 한다(docs/issue-format.md "공통").
gh issue comment 본문에 '- 결과'처럼 소제목 낱말만 있고 하위 줄이 달린 최상위 항목이 둘 이상이면 deny.
문장이 이어지는 항목과 낱말 목록에 없는 주어는 보지 않는다(목록의 주어·설명 줄바꿈 규칙과 겹치지 않게).
본문을 읽지 못하면 통과시킨다(형식 검사라 막지 않음). 훅이 못 보는 것: 웹 화면 댓글, 댓글 수정 API."""
import os
import re
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
sys.path.insert(0, os.path.join(ROOT, 'base', 'hooks'))
sys.path.insert(0, os.path.join(ROOT, '.claude', 'hooks'))
import close_check as c  # noqa: E402
import hooklib as h  # noqa: E402
import subissue_check as s  # noqa: E402

WORDS = ('환경', '배경', '방법', '시험 방법', '결과', '한계', '검증', '확인', '확인한 것', '본 것', '판단', '문제',
         '바꾼 것', '이유', '사유', '방향', '결정', '추적', '남은 상태', '남은 것', '남은 항목', '남은 미검증',
         '확인하지 않기로 한 것', '확인하지 않고 남긴 것', '옮긴 것', '다시 열 조건')
LABEL = re.compile(r'[-*]\s+(?:\*\*)?(?:%s)(?:\*\*)?\s*' % '|'.join(map(re.escape, WORDS)))


def labels(body):
    """하위 줄이 달린 소제목용 최상위 항목들."""
    lines, fenced = [], False
    for line in body.replace('\r', '').split('\n'):
        if line.lstrip().startswith('```'):
            fenced = not fenced
            continue
        if not fenced and line.strip():
            lines.append(line.rstrip())
    return [line for line, nxt in zip(lines, lines[1:]) if LABEL.fullmatch(line) and nxt[:1] in (' ', '\t')]


def main():
    inp = h.read_input()
    cmd = h.command_of(inp)
    masked = h.mask_command(cmd)
    for m in c.starts(masked, c.COMMENT):
        try:
            body = s.body_of(cmd, m.start(), inp.get('cwd'))
        except s.Unreadable:
            continue
        found = labels(body) if body else []
        if len(found) >= 2:
            h.decision('deny', 'comment-heading: 목록 항목을 소제목으로 씀({}). 소제목이 둘 이상이면 "### 결과"처럼 '
                       '### 제목으로 나누고 다시 게시함. 규칙은 docs/issue-format.md "공통"'.format(', '.join(found[:4])))
            return


if __name__ == '__main__':
    main()

"""git-guardrails.sh의 보조 판별. 셸 문자열 매칭으로 못 하는 따옴표·heredoc 구분을 맡는다.

join·join-text(Issue #338): 훅이 처음 판정에서 아무것도 못 찾았을 때 불린다. 따옴표 안의 실제 줄바꿈을 공백으로
바꿔 출력한다(join은 훅 입력 JSON, join-text는 스크립트 내용). 바꿀 것이 없으면 아무것도 출력하지 않는다.
훅은 바꾼 글을 다시 판정하므로, 여기서 잘못 바꾸면 확인 창이 늘 수는 있어도 줄지는 않는다.

인자가 없으면 2차 판별(Issue #325). 훅이 확인 창을 띄우려 할 때만 불린다.
표준입력의 훅 입력(JSON)에서 실행되지 않는 heredoc 본문(python3에 넘기는 것, 문서 파일로 저장하는 것)을
지운 입력을 출력한다. 지울 것이 없으면 아무것도 출력하지 않는다. 훅은 지운 입력을 다시 판정해
위험이 사라지면 거절(deny)한다. 여기서 잘못 판정해도 명령은 실행되지 않는다.
"""
import json
import re
import sys

HEREDOC = re.compile(r"^(?P<head>[^\n]*<<\s*'(?P<tag>\w+)'[^\n]*)\n(?P<body>.*?)^(?P=tag)$", re.S | re.M)
PYTHON = re.compile(r"(^|[;&|]\s*)python3?(\s+-[A-Za-z]+)*(\s+-)?\s*<<")
DOCUMENT = re.compile(
    r"(^|[;&|]\s*)cat\s*>\s*(\"[^\"\n]*\.(md|txt|json)\"|'[^'\n]*\.(md|txt|json)'|[^\s;&|]+\.(md|txt|json))\s*<<"
    r"|--body-file\s+-\s*<<"
    r"|git commit[^\n;&|]*-F\s+-\s*<<")
# 본문이 다른 명령을 실행하거나 파일을 지울 수 있으면 지우지 않는다(확인 창 유지)
RUNS = re.compile(r"subprocess|os\.system|popen|os\.exec|os\.spawn|pty\.|shutil")


def strip_body(match):
    head, body = match.group("head"), match.group("body")
    python_text = PYTHON.search(head) and not RUNS.search(body)
    document = DOCUMENT.search(head) and "|" not in head.split("<<")[1]
    if python_text or document:
        return head + "\n" + match.group("tag")
    return match.group(0)


TAG = re.compile(r"<<-?[ \t]*(['\"]?)([A-Za-z_]\w*)\1")


def join_quoted(text):
    """따옴표 안의 줄바꿈을 공백으로. 주석과 heredoc 본문의 따옴표는 세지 않는다(짝이 어긋나 뒤 줄이 붙는 것을 막음)."""
    out, quote, tags, i = list(text), None, [], 0
    while i < len(text):
        c = text[i]
        if quote:
            if c == "\\" and quote != "'":
                i += 2
                continue
            if c == quote[-1]:
                quote = None
            elif c == "\n":
                out[i] = " "
        elif c == "\\":
            i += 2
            continue
        elif c == "#" and (i == 0 or text[i - 1] in " \t\n;&|("):
            end = text.find("\n", i)
            i = len(text) if end < 0 else end
            continue
        elif c in "\"'":
            quote = "$'" if c == "'" and text[i - 1:i] == "$" else c
        elif text.startswith("<<", i) and not text.startswith("<<<", i) and text[i - 1:i] != "<":
            found = TAG.match(text, i)
            if found:
                tags.append(found.group(2))
                i = found.end()
                continue
        elif c == "\n" and tags:
            for tag in tags:
                end = re.compile(r"^[ \t]*" + tag + r"[ \t\r]*$", re.M).search(text, i + 1)
                i = end.end() if end else len(text)
            tags = []
            continue
        i += 1
    return "".join(out)


def main():
    mode = sys.argv[1] if len(sys.argv) > 1 else ""
    raw = sys.stdin.buffer.read().decode("utf-8", "replace")
    if mode == "join-text":
        joined = join_quoted(raw)
        if joined != raw:
            sys.stdout.buffer.write(joined.encode("utf-8"))
        return
    data = json.loads(raw)
    command = data["tool_input"]["command"]
    changed = join_quoted(command) if mode == "join" else HEREDOC.sub(strip_body, command)
    if changed == command:
        return
    data["tool_input"]["command"] = changed
    sys.stdout.buffer.write(json.dumps(data, ensure_ascii=False).encode("utf-8"))


if __name__ == "__main__":
    main()

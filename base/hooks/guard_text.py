"""git-guardrails.sh의 2차 판별용(Issue #325). 훅이 확인 창을 띄우려 할 때만 불린다.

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
    r"(^|[;&|]\s*)cat\s*>\s*[^\s;&|]+\.(md|txt|json)\s*<<"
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


def main():
    data = json.loads(sys.stdin.buffer.read().decode("utf-8"))
    command = data["tool_input"]["command"]
    stripped = HEREDOC.sub(strip_body, command)
    if stripped == command:
        return
    data["tool_input"]["command"] = stripped
    sys.stdout.buffer.write(json.dumps(data, ensure_ascii=False).encode("utf-8"))


if __name__ == "__main__":
    main()

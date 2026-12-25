"""reco-hint.sh 본체(Issue #356). 3.6 호환, 표준 라이브러리만 쓴다."""
import json
import os
import re
import sys

sys.path.append(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'base', 'hooks'))
import hooklib  # noqa: E402

# 좁게 잡는다: "추천대로 진행해줘"·"추천안으로" 같은 승인 문장은 제외하고 추천을 요청하는 꼴만 본다.
ASK = re.compile(r'추천\s*해\s*(줘|주세요|줄래|달라|봐)')

HINT = ('[reco-hint] 사용자가 추천을 요청함. 전역 §5·§2대로 추천 후보 이슈마다 최신 댓글을 gh issue view <번호> --json comments로 '
        '직접 읽은 뒤에만 추천할 것. 마지막 댓글은 자르지 말고 끝까지 읽을 것. 못 읽은 이슈는 추천하지 말고 "읽지 못함"으로 따로 적을 것.')


def main():
    try:
        prompt = hooklib.read_input().get('prompt') or ''
        if ASK.search(prompt):
            print(json.dumps({'hookSpecificOutput': {'hookEventName': 'UserPromptSubmit',
                                                     'additionalContext': HINT}}, ensure_ascii=False))
    except Exception as e:  # 훅 오류로 사용자 입력을 막지 않는다
        hooklib.log_error('reco-hint', e)


main()

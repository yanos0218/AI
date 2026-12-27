#!/usr/bin/env python3
"""대화 기록에서 '다음 추천' 문단이 이슈 댓글을 읽고 쓴 것인지 센다(Issue #373). 읽기 전용, 3.6 호환.

사용: python3 tools/reco-scan.py [--since 2026-12-24] [--detail]
이 기기의 ~/.claude/projects 전체를 훑는다(임시 폴더에서 연 시험 대화는 뺀다). 대화 내용은 출력하지 않는다.
  안읽음    : 이 대화에서 댓글을 조회·작성하거나 만든 적 없는 번호를 적음
  낡음      : 읽거나 쓴 뒤 다른 곳에서 댓글이 늘었는데 그 번호를 적음(gh와 저장소 폴더가 필요)
"""
import argparse
import datetime
import glob
import json
import os
import re
import subprocess
import sys

HEAD = re.compile(r'^\s*(#{1,4}\s*|[-*]\s*)?\**\s*((훑은|문제)[^\n]*?(와|및|·)\s*)?다음\s*(추천|(작업\s*)?1\s*순위)')
REF = re.compile(r'(?:#|issues/)(\d+)')
NUM = re.compile(r'(?<![\w.\-/])(\d{1,5})(?![\w.\-])')
GH = re.compile(r'\bgh(?:\.exe)?\s+(issue\s+(view|comment|close|create)|api)\b')
TEMP = re.compile(r'^(/private)?/(tmp|var/folders)/|[\\/]AppData[\\/]Local[\\/]Temp[\\/]', re.I)
KEYS = ('보고', '번호있음', '안읽음', '낡음', '낡음 확인 불가')
CACHE = {}


def when(s):
    return datetime.datetime.strptime(s[:19], '%Y-%m-%dT%H:%M:%S')


def comment_times(cwd, num):
    """이슈 댓글 작성 시각. 조회하지 못하면 None."""
    key = (cwd, num)
    if key not in CACHE:
        try:
            p = subprocess.run(['gh', 'issue', 'view', num, '--json', 'comments'], cwd=cwd,
                               stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, timeout=30)
            data = json.loads(p.stdout.decode('utf-8', 'replace')) if p.returncode == 0 else None
            CACHE[key] = None if data is None else [when(c['createdAt']) for c in data['comments']]
        except (OSError, ValueError, KeyError, subprocess.TimeoutExpired):
            CACHE[key] = None
    return CACHE[key]


def records(path):
    with open(path, encoding='utf-8', errors='replace') as f:
        for line in f:
            try:
                o = json.loads(line)
            except ValueError:
                continue
            if isinstance(o, dict) and not o.get('isSidechain'):
                yield o


def scan(path, since, total, detail):
    cwd = None
    known = {}     # 번호 -> 마지막으로 읽거나 쓴 시각
    mine = []      # 이 대화가 댓글을 쓴 시각
    creating = set()
    for o in records(path):
        cwd = cwd or o.get('cwd')
        if cwd and TEMP.search(cwd):
            return None
        now = o.get('timestamp')
        content = (o.get('message') or {}).get('content')
        if not now or not isinstance(content, list):
            continue
        for b in content:
            if not isinstance(b, dict):
                continue
            kind = b.get('type')
            if o.get('type') == 'user' and kind == 'tool_result' and b.get('tool_use_id') in creating:
                for n in REF.findall(json.dumps(b.get('content'), ensure_ascii=False)):
                    known[n] = when(now)
            if o.get('type') != 'assistant':
                continue
            if kind == 'tool_use':
                cmd = (b.get('input') or {}).get('command') or ''
                m = GH.search(cmd)
                if not m:
                    continue
                if m.group(2) == 'create':
                    creating.add(b.get('id'))
                if 'comment' in cmd or re.search(r'gh(\.exe)?\s+issue\s+close', cmd):
                    for n in NUM.findall(cmd):
                        known[n] = when(now)
                if re.search(r'gh(\.exe)?\s+issue\s+(comment|close)', cmd):
                    mine.append(when(now))
            elif kind == 'text' and now >= since:
                report(b.get('text') or '', when(now), cwd, path, known, mine, total, detail)
    return cwd


def report(text, at, cwd, path, known, mine, total, detail):
    lines = text.split('\n')
    for i, line in enumerate(lines):
        if not HEAD.search(line):
            continue
        nums = sorted(set(REF.findall(' '.join(lines[i:i + 5])[:420])), key=int)
        total['보고'] += 1
        if not nums:
            return
        total['번호있음'] += 1
        unread = [n for n in nums if n not in known]
        stale, unknown = [], []
        for n in nums:
            if n not in known:
                continue
            times = comment_times(cwd, n) if cwd and os.path.isdir(cwd) else None
            if times is None:
                unknown.append(n)
            elif any(known[n] + datetime.timedelta(seconds=60) < t < at
                     and not any(abs((t - m).total_seconds()) < 90 for m in mine) for t in times):
                stale.append(n)
        total['안읽음'] += bool(unread)
        total['낡음'] += bool(stale)
        total['낡음 확인 불가'] += bool(unknown)
        if (unread or stale) and detail:
            print('  %s %s 안읽음=%s 낡음=%s' % (at.strftime('%Y-%m-%d %H:%M'), os.path.basename(path)[:8],
                                           ','.join(unread) or '-', ','.join(stale) or '-'))
        return


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--since', default='', help='이 날짜(YYYY-MM-DD)부터의 답변만 셈')
    ap.add_argument('--detail', action='store_true', help='걸린 문단의 시각·대화·이슈 번호를 출력')
    args = ap.parse_args()
    if hasattr(sys.stdout, 'buffer'):
        sys.stdout = open(sys.stdout.fileno(), 'w', encoding='utf-8', closefd=False)
    home = os.environ.get('CLAUDE_CONFIG_DIR') or os.path.join(os.path.expanduser('~'), '.claude')
    repos, files = {}, 0
    for path in sorted(glob.glob(os.path.join(home, 'projects', '*', '*.jsonl'))):
        total = dict.fromkeys(KEYS, 0)
        cwd = scan(path, args.since, total, args.detail)
        if cwd is None:
            continue
        files += 1
        name = re.split(r'[\\/]', cwd.rstrip('\\/'))[-1]
        acc = repos.setdefault(name, dict.fromkeys(KEYS, 0))
        for k in KEYS:
            acc[k] += total[k]
    print('대화 %d개' % files)
    for name in sorted(repos):
        print('%s: %s' % (name, ', '.join('%s %d' % (k, repos[name][k]) for k in KEYS)))
    if not files:
        print('대화 기록이 없어 미검증')
        return 2
    return 0


if __name__ == '__main__':
    sys.exit(main())

#!/usr/bin/env bash
# Token use of one Claude Code session of this repo, in at most 10 lines.
#
#   bin/session_usage.sh               # the newest transcript of this repo
#   bin/session_usage.sh <file.jsonl>  # a given one
#
# Adds the session's subagents/ transcripts (helper agents too). Each API
# call counts ONCE by message.id: every record of one reply repeats its usage,
# so a plain sum doubles it. counted = input + cache_creation + output;
# cache_read is shown apart. Gaps over 4 min between calls show the
# cache_creation paid right after (cache expiry). "active" is the sum of the
# gaps under 10 min between records, so a session left open overnight shows
# its working time next to its wall time.
set -euo pipefail

if [[ $# -ge 1 ]]; then
  file=$1
else
  root="$(cd "$(git -C "$(dirname "$0")/.." rev-parse --git-common-dir)/.." && pwd -P)"
  dir="$HOME/.claude/projects/$(echo "$root" | sed 's#[^A-Za-z0-9]#-#g')"
  file="$(ls -t "$dir"/*.jsonl 2>/dev/null | head -1)"
  [[ -n "$file" ]] || { echo "no transcript in $dir"; exit 1; }
fi

python3 -I - "$file" <<'PY'
import collections, datetime as dt, glob, json, os, sys

main = sys.argv[1]
subs = sorted(glob.glob(os.path.join(main[:-len('.jsonl')], 'subagents', '**', '*.jsonl'), recursive=True))

def when(r):
    t = r.get('timestamp')
    return dt.datetime.fromisoformat(t.replace('Z', '+00:00')) if t else None

def calls_of(path):
    calls = collections.OrderedDict()
    times = []
    for line in open(path, encoding='utf-8'):
        try:
            r = json.loads(line)
        except ValueError:
            continue
        if r.get('type') not in ('user', 'assistant'):
            continue
        if when(r):
            times.append(when(r))
        m = r.get('message') or {}
        if r['type'] != 'assistant' or not m.get('id') or not m.get('usage'):
            continue
        c = calls.setdefault(m['id'], {'first': when(r), 'model': m.get('model')})
        c['u'] = m['usage']
        c['last'] = when(r)
    return calls, times

def counted(u):
    return u.get('input_tokens', 0) + u.get('cache_creation_input_tokens', 0) + u.get('output_tokens', 0)

def k(n):
    return f'{n / 1e6:.2f}M' if n >= 1e6 else f'{n / 1e3:.0f}K' if n >= 1e3 else str(n)

main_calls, times = calls_of(main)
sub_calls = collections.OrderedDict()
for s in subs:
    for mid, c in calls_of(s)[0].items():
        if mid not in main_calls:
            sub_calls.setdefault(mid, c)
every = list(main_calls.values()) + list(sub_calls.values())

tot = collections.Counter()
for c in every:
    u = c['u']
    tot['in'] += u.get('input_tokens', 0)
    tot['cc'] += u.get('cache_creation_input_tokens', 0)
    tot['out'] += u.get('output_tokens', 0)
    tot['cr'] += u.get('cache_read_input_tokens', 0)
models = collections.Counter(c['model'] for c in every)

L = list(main_calls.values())
peak = max(L, key=lambda c: c['u'].get('input_tokens', 0) + c['u'].get('cache_read_input_tokens', 0) + c['u'].get('cache_creation_input_tokens', 0), default=None)
gaps = []
for a, b in zip(L, L[1:]):
    g = (b['first'] - a['last']).total_seconds()
    if g > 240:
        gaps.append((a['last'], int(g), b['u'].get('cache_creation_input_tokens', 0)))

local = lambda t: t.astimezone().strftime('%H:%M')
print(f'session  {os.path.basename(main)}' + (f' + {len(subs)} subagent file(s)' if subs else ''))
if times:
    mins = (max(times) - min(times)).total_seconds() / 60
    ordered = sorted(times)
    active = sum(
        g for g in ((b - a).total_seconds() for a, b in zip(ordered, ordered[1:]))
        if g < 600
    ) / 60
    print(f'wall     {min(times).astimezone():%Y-%m-%d %H:%M} -> {local(max(times))} ({mins:.0f} min, active {active:.0f} min)')
print(f"counted  {k(tot['in'] + tot['cc'] + tot['out'])} (input {k(tot['in'])}, cache_creation {k(tot['cc'])}, output {k(tot['out'])})")
print(f"cache_read {k(tot['cr'])}")
print(f'calls    {len(every)} API calls: ' + ', '.join(f'{m} {n}' for m, n in models.most_common()))
if sub_calls:
    print(f'subagents {k(sum(counted(c["u"]) for c in sub_calls.values()))} counted in {len(sub_calls)} calls')
if peak:
    u = peak['u']
    print(f"peak context {k(u.get('input_tokens', 0) + u.get('cache_read_input_tokens', 0) + u.get('cache_creation_input_tokens', 0))} at {local(peak['first'])}")
if gaps:
    print(f'gaps > 4 min: {len(gaps)}; ' + '; '.join(f'{local(t)} {g // 60} min, then {k(cc)} cache_creation' for t, g, cc in gaps[:3]))
else:
    print('gaps > 4 min: none')
PY

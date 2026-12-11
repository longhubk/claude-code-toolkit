#!/usr/bin/env bash
#
# Lọc log service local, in BẢN TÓM TẮT ngắn thay vì đọc cả file (tiết kiệm token).
#
#   log-grep.sh <tên-service|file.log> [--since HH:MM] [--slow MS] [-k từ_khoá]...
#
#   <tên-service>  vd api, web -> lấy file .log mới nhất trong $LOG_GREP_DIR/<tên>/ (mặc định ./logs)
#   --since HH:MM  chỉ xét dòng từ giờ này (giờ máy, hôm nay)
#   --slow MS      ngưỡng request chậm (mặc định 3000)
#   -k TEXT        thêm từ khoá cần bắt (lặp được), vd -k createOrder -k PROJ-123
#
# In ra: số request theo status, top request chậm, dòng 4xx/5xx, ERROR/WARN (gộp trùng, đếm),
# các dòng chứa từ khoá. Mỗi dòng cắt 300 ký tự, bỏ mã màu ANSI.

set -euo pipefail
LOGS="${LOG_GREP_DIR:-$PWD/logs}"
[ $# -ge 1 ] || { sed -n '2,13p' "$0"; exit 2; }
src="$1"; shift
if [ -f "$src" ]; then f="$src"; else
  f="$(ls -t "$LOGS/$src"/*.log 2>/dev/null | head -1 || true)"
  [ -n "$f" ] || { echo "Không có log trong $LOGS/$src/" >&2; exit 1; }
fi
echo "log: $f"
python3 - "$f" "$@" <<'PY'
import json, re, sys, collections, datetime
path, args = sys.argv[1], sys.argv[2:]
since, slow, keys = None, 3000.0, []
i = 0
while i < len(args):
    a = args[i]
    if a == "--since": since = args[i+1]; i += 2
    elif a == "--slow": slow = float(args[i+1]); i += 2
    elif a == "-k": keys.append(args[i+1]); i += 2
    else: sys.exit(f"tham số lạ: {a}")
ansi = re.compile(r"\x1b\[[0-9;]*m")
cut = lambda s: s[:300]
since_ms = None
if since:
    h, m = map(int, since.split(":"))
    since_ms = datetime.datetime.now().replace(hour=h, minute=m, second=0, microsecond=0).timestamp() * 1000
nest_time = re.compile(r"(\d{1,2}/\d{1,2}/\d{4}, \d{1,2}:\d{2}:\d{2} [AP]M)")
status, urls, slow_rows, http_err = collections.Counter(), {}, [], []
errs, keyhits = collections.Counter(), []
for raw in open(path, errors="replace"):
    line = ansi.sub("", raw.rstrip("\n"))
    if not line: continue
    t = None
    if line.startswith("{"):
        try: j = json.loads(line)
        except Exception: j = None
        if j:
            t = j.get("time")
            if since_ms and t and t < since_ms: continue
            rid = j.get("reqId")
            if j.get("req"): urls[rid] = f'{j["req"].get("method","")} {j["req"].get("url","")}'
            if "responseTime" in j:
                sc = (j.get("res") or {}).get("statusCode", 0); status[sc] += 1
                u = urls.get(rid, rid)
                if j["responseTime"] >= slow: slow_rows.append((j["responseTime"], sc, u))
                if sc >= 400: http_err.append(f"{sc} {u} {j['responseTime']:.0f}ms")
            if j.get("level", 0) >= 50: errs[cut(j.get("msg", ""))] += 1
    else:
        m = nest_time.search(line)
        if since_ms and m:
            try:
                if datetime.datetime.strptime(m.group(1), "%m/%d/%Y, %I:%M:%S %p").timestamp()*1000 < since_ms: continue
            except ValueError: pass
        if re.search(r"\b(ERROR|WARN)\b|Error:|Unhandled|ECONNREFUSED|ETIMEDOUT", line):
            errs[cut(nest_time.sub("", line).strip())] += 1
    if keys and any(k in line for k in keys): keyhits.append(cut(line))
print("status:", dict(sorted(status.items())) or "-")
print(f"chậm >= {slow:.0f}ms:", len(slow_rows))
for rt, sc, u in sorted(slow_rows, reverse=True)[:10]: print(f"  {rt:8.0f}ms {sc} {u}")
print("4xx/5xx:", len(http_err))
for r in http_err[-15:]: print("  " + r)
print("ERROR/WARN (gộp):", sum(errs.values()))
for msg, n in errs.most_common(15): print(f"  x{n} {msg}")
if keys:
    print("từ khoá", keys, ":", len(keyhits))
    for r in keyhits[-20:]: print("  " + r)
PY

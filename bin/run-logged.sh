#!/usr/bin/env bash
# Chạy 1 service: vừa in ra terminal, vừa ghi log để log-grep.sh đọc được — giữ N file gần nhất, che token.
#
#   run-logged.sh <tên> [--keep N] -- <lệnh chạy service> [tham số…]
#   vd   run-logged.sh api -- npm run start
#        run-logged.sh web --keep 10 -- npx next dev -p 3000
#
# Ghi:   $LOG_GREP_DIR/<tên>/<tên>_<YYYYmmdd-HHMMSS>.log   (LOG_GREP_DIR mặc định ./logs)
# Giữ:   5 file mới nhất (--keep N hoặc LOG_KEEP=N), file cũ hơn bị xoá.
# Che:   "Bearer xxx" / "Basic xxx" → "<redacted>" trước khi ghi file VÀ trước khi in.
# Đọc:   log-grep.sh <tên> --since HH:MM -k <từ khoá>
set -euo pipefail

name="${1:-}"; shift || true
[ -n "$name" ] || { sed -n '2,11p' "$0"; exit 2; }
keep="${LOG_KEEP:-5}"
if [ "${1:-}" = "--keep" ]; then keep="$2"; shift 2; fi
[ "${1:-}" = "--" ] && shift
[ $# -gt 0 ] || { echo "thiếu lệnh sau --" >&2; exit 2; }

dir="${LOG_GREP_DIR:-$PWD/logs}/$name"
mkdir -p "$dir"
file="$dir/${name}_$(date '+%Y%m%d-%H%M%S').log"
( umask 077; : >"$file" )
find "$dir" -maxdepth 1 -type f -name "${name}_*.log" | sort -r | tail -n +"$((keep + 1))" | xargs -r rm -f --

# Toàn bộ output (stdout + stderr) qua bộ lọc che token rồi tee vào file. Ctrl+C chỉ tới service, không giết bộ ghi log.
exec > >(trap '' INT; sed -u -E 's/(Basic|Bearer) [A-Za-z0-9+/=._-]+/\1 <redacted>/g' | tee -a "$file") 2>&1
echo "[run-logged] $name → $file (giữ $keep file)"
exec "$@"

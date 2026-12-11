#!/usr/bin/env bash
# MẪU script chạy 1 service. Cách dùng: chép thành scripts/<tên>-up.sh, sửa khối CẤU HÌNH, rồi
#   ./scripts/<tên>-up.sh            (chạy trong terminal VSCode — Claude tự gõ / restart được bằng skill local-stack)
# Log: logs/<NAME>/<NAME>_<giờ>.log (giữ 5 file, che token) → đọc bằng: log-grep.sh <NAME> --since HH:MM
set -euo pipefail
WS="$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)"   # thư mục workspace
export LOG_GREP_DIR="$WS/logs"

# ----- CẤU HÌNH -----
NAME=api                     # tên service = tên thư mục log
REPO="$WS/my-api"            # repo của service
PORT=3001
CMD=(npm run start)          # lệnh chạy; service chạy từ bản build thì build trước ở đây
# --------------------

cd "$REPO"
if ss -ltn "sport = :$PORT" | grep -q LISTEN; then
  echo "Port $PORT đang có tiến trình — không bật bản thứ hai (xem: ss -ltnp | grep :$PORT)"; exit 1
fi
# Biến môi trường cần cho lần chạy này (KHÔNG ghi secret vào file — để trong .env của repo):
# export FEATURE_X=1

exec "$HOME/.claude/toolkit/bin/run-logged.sh" "$NAME" -- "${CMD[@]}"

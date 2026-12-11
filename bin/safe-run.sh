#!/usr/bin/env bash
# Chạy lệnh nặng (tsc, jest, next build…) trong "lồng" giới hạn tài nguyên để Ubuntu không bị đơ.
# Vượt RAM → lệnh bị kill (OOM trong scope), máy vẫn sống.
#
# Dùng:  safe-run.sh <lệnh> [tham số…]
#   vd   safe-run.sh npx tsc -p tsconfig.build.json
#        safe-run.sh npx jest src/users/users.service.spec.ts
# Chỉnh giới hạn: SAFE_MEM=6G SAFE_CPU=300% safe-run.sh …   (cần systemd --user: Linux)
set -euo pipefail

[ $# -gt 0 ] || { echo "usage: $0 <command> [args…]" >&2; exit 2; }

MEM="${SAFE_MEM:-6G}"
CPU="${SAFE_CPU:-300%}"   # 300% = 3 nhân / 8

# Node tự giới hạn heap thấp hơn trần scope để báo lỗi sạch trước khi bị kill.
export NODE_OPTIONS="${NODE_OPTIONS:-} --max-old-space-size=4096"

args=("$@")
# Jest: luôn tối đa 2 worker, trừ khi người gọi đã tự đặt.
if printf '%s\n' "$@" | grep -qE '(^|/)jest$' && ! printf '%s\n' "$@" | grep -qE '^(--maxWorkers|-w|--runInBand|-i)'; then
  args+=("--maxWorkers=2")
fi

exec systemd-run --user --scope --quiet \
  -p MemoryMax="$MEM" -p MemorySwapMax=0 -p CPUQuota="$CPU" \
  nice -n 19 ionice -c3 "${args[@]}"

#!/usr/bin/env bash
# Tra code bằng Graphify (graph code dựng offline, không gọi LLM, không tốn token).
# Graph lưu ngoài repo: $GRAPHIFY_CACHE/<tên repo>/ (mặc định ~/.cache/graphify) → git của repo không bị bẩn.
# Mỗi lần gọi: nếu commit/nhánh hoặc file đang sửa trong src/ khác lần dựng trước → tự cập nhật (~25 s), rồi mới tra.
#
# Dùng (chạy từ bất kỳ thư mục nào trong repo):
#   graphify.sh def createOrder
#   graphify.sh callers excludeSoftDeleted
#   graphify.sh query "soft delete restore flow"
#   graphify.sh --repo ~/code/my-web importers src/app/layout.tsx
#   graphify.sh rebuild          # ép dựng lại toàn bộ
#   graphify.sh status           # xem graph đang ở commit nào
#   graphify.sh neo4j            # đẩy graph sang Neo4j để xem (tự gọi khi cần, không tự động)
# Ngoài repo git: dùng $GRAPHIFY_DEFAULT_REPO (đặt trong "env" của .claude/settings.json dự án).
# Cài graphify: uv tool install graphifyy
set -euo pipefail

HERE="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
BIN="$(command -v graphify || echo "$HOME/.local/bin/graphify")"
CACHE="${GRAPHIFY_CACHE:-$HOME/.cache/graphify}"
export GRAPHIFY_QUERY_LOG_DISABLE=1

[ -x "$BIN" ] || { echo "chưa cài graphify: uv tool install graphifyy" >&2; exit 2; }

ROOT=""
if [ "${1:-}" = "--repo" ]; then ROOT=$(readlink -f "$2"); shift 2; fi
[ -n "$ROOT" ] || ROOT=$(git rev-parse --show-toplevel 2>/dev/null || true)
[ -n "$ROOT" ] || ROOT="${GRAPHIFY_DEFAULT_REPO:-}"
[ -n "$ROOT" ] && [ -d "$ROOT/.git" ] || { echo "không thấy repo git (đứng trong repo, --repo DIR, hoặc GRAPHIFY_DEFAULT_REPO)" >&2; exit 2; }
repo=$(basename "$ROOT")
SRC=$ROOT/src; [ -d "$SRC" ] || SRC=$ROOT

D=$CACHE/$repo
G=$D/graphify-out/graph.json
mkdir -p "$D"

stamp() {
  {
    git -C "$ROOT" rev-parse HEAD
    git -C "$ROOT" diff HEAD -- "$SRC" | sha1sum
    git -C "$ROOT" ls-files -o --exclude-standard -- "$SRC" | (cd "$ROOT" && xargs -r sha1sum)
  } | sha1sum | cut -d' ' -f1
}

build() {
  echo "[graphify.sh] cập nhật graph $repo …" >&2
  "$HERE/safe-run.sh" "$BIN" extract "$SRC" --code-only --max-workers 3 --out "$D" >"$D/build.log" 2>&1 \
    || { echo "[graphify.sh] dựng graph lỗi, xem $D/build.log" >&2; exit 1; }
  git -C "$ROOT" rev-parse --abbrev-ref HEAD >"$D/branch"
}

ensure() {
  exec 9>"$D/.lock"; flock 9
  local now; now=$(stamp)
  if [ ! -f "$G" ] || [ "$(cat "$D/stamp" 2>/dev/null)" != "$now" ]; then
    build; echo "$now" >"$D/stamp"
  fi
  flock -u 9
}

case "${1:-}" in
  "" | -h | --help) sed -n '2,15p' "$0"; exit 0 ;;
  rebuild) rm -f "$D/stamp"; ensure; tail -3 "$D/build.log"; exit 0 ;;
  neo4j)
    # Xoá sạch Neo4j rồi nạp graph mới nhất. Cần Neo4j chạy sẵn ở $NEO4J_URI (mặc định bolt://127.0.0.1:7687).
    URI=${NEO4J_URI:-bolt://127.0.0.1:7687}
    (exec 3<>/dev/tcp/127.0.0.1/7687) 2>/dev/null || { echo "Neo4j chưa chạy ở $URI (vd: docker run -d -p 7687:7687 -p 7474:7474 -e NEO4J_AUTH=none neo4j:5)" >&2; exit 1; }
    ensure
    exec "$(dirname "$(readlink -f "$BIN")")/python" -I "$HERE/graphify-neo4j.py" "$G" "$URI" "$repo" ;;
  status)
    echo "repo=$repo graph=$G"
    echo "dựng ở nhánh: $(cat "$D/branch" 2>/dev/null || echo '-')"
    [ "$(cat "$D/stamp" 2>/dev/null)" = "$(stamp)" ] && echo "trạng thái: mới nhất" || echo "trạng thái: cũ, lần tra sau sẽ tự cập nhật"
    exit 0 ;;
esac

ensure
exec "$BIN" "$@" --graph "$G"

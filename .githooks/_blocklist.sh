# Dùng chung cho các hook: đường dẫn danh sách từ cấm (nằm NGOÀI repo).
BL="${TOOLKIT_BLOCKLIST:-$HOME/.claude/toolkit-blocklist.txt}"
bl_ready() {
  [ -s "$BL" ] && return 0
  echo "[$1] không có danh sách từ cấm ($BL) — bỏ qua kiểm." >&2
  return 1
}

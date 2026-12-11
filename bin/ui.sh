#!/usr/bin/env bash
#
# Thao tác trên cửa sổ Chrome THẬT của user (X11, không headless): mở URL, chụp, click, cuộn, gõ.
# Toạ độ x y = toạ độ trên ảnh `shot` của chính cửa sổ đó.
#
#   ui.sh open <url>              mở URL thành tab mới trong Chrome đang chạy
#   ui.sh shot <file.png>         chụp cửa sổ (đường dẫn đầy đủ)
#   ui.sh click <x> <y>           click trái
#   ui.sh scroll <x> <y> <n>      cuộn tại (x,y): n>0 xuống, n<0 lên
#   ui.sh type <text>             gõ chữ vào ô đang focus
#   ui.sh key <keys>              phím, vd Escape, Return, ctrl+l
#
# Cửa sổ chọn theo tiêu đề: UI_WIN (mặc định "Google Chrome" — cửa sổ Chrome hiện cuối cùng).
# Dùng chuột/bàn phím thật: báo user đừng đụng chuột trong lúc chạy.
# Cần: xdotool, xwd, ffmpeg (đã có trên máy này).

set -euo pipefail

UI_WIN="${UI_WIN:-Google Chrome}"

win() {
  local w
  w="$(xdotool search --onlyvisible --name "$UI_WIN" | tail -1)"
  [ -n "$w" ] || { echo "Không thấy cửa sổ có tiêu đề chứa '$UI_WIN'" >&2; exit 1; }
  xdotool windowactivate --sync "$w" 2>/dev/null || true
  printf '%s' "$w"
}

# Hai màn hình (02/12/2026): `mousemove --window` có lúc thả chuột vào chỗ không có cửa sổ
# (getmouselocation báo window:0) -> click/gõ rơi vào hư không. Đổi toạ độ trên ảnh sang toạ độ
# tuyệt đối của màn hình rồi mới dời chuột, sau khi cửa sổ đã được activate.
move() {
  local w="$1" x="$2" y="$3" ax ay
  ax="$(xwininfo -id "$w" | awk '/Absolute upper-left X/{print $NF}')"
  ay="$(xwininfo -id "$w" | awk '/Absolute upper-left Y/{print $NF}')"
  xdotool mousemove --sync $(( ax + x )) $(( ay + y ))
}

# Bộ gõ tiếng Việt (ibus Bamboo) biến chữ xdotool gõ ra ("test" -> "tét"), lệnh dài chạy sai.
# Tạm chuyển sang bàn phím US khi gõ, gõ xong trả lại đúng bộ gõ cũ.
type_plain() {
  local prev
  prev="$(ibus engine 2>/dev/null || true)"
  [ -n "$prev" ] && [ "$prev" != "xkb:us::eng" ] && ibus engine xkb:us::eng && sleep 0.6
  xdotool type --delay 30 "$1"
  [ -n "$prev" ] && [ "$prev" != "xkb:us::eng" ] && ibus engine "$prev"
  return 0
}

cmd="${1:-}"; shift || true
case "$cmd" in
  open)   google-chrome "$1" >/dev/null 2>&1 & sleep 3 ;;
  shot)   W="$(win)"; sleep 0.8; tmp="$(mktemp --suffix=.xwd)"
          xwd -silent -id "$W" -out "$tmp"; ffmpeg -loglevel error -y -i "$tmp" "$1"; rm -f "$tmp"; echo "$1" ;;
  click)  W="$(win)"; move "$W" "$1" "$2"; xdotool click 1 ;;
  scroll) W="$(win)"; move "$W" "$1" "$2"
          n="$3"; b=5; [ "$n" -lt 0 ] && { b=4; n=$(( -n )); }
          xdotool click --repeat "$n" --delay 60 "$b" ;;
  type)   win >/dev/null; type_plain "$1" ;;
  key)    win >/dev/null; xdotool key "$@" ;;
  -h|--help|"") sed -n '2,17p' "$0" ;;
  *) echo "Lệnh lạ: $cmd (xem --help)" >&2; exit 2 ;;
esac

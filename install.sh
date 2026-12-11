#!/usr/bin/env bash
# claude-code-toolkit — cài / gỡ luật, skill, hook cho Claude Code.
#
#   ./install.sh                      bảng tick chọn (whiptail), cài vào ~/.claude
#   ./install.sh --yes                cài theo mặc định, không hỏi
#   ./install.sh --only rules-core,task
#   ./install.sh --lang en            ngôn ngữ Claude trả lời: vi | en | tên ngôn ngữ bất kỳ (vd "日本語")
#   ./install.sh --project <dir>      chép khuôn lớp riêng (CLAUDE.md, .claude/task-config.md, settings, docs/templates) vào 1 dự án
#   ./install.sh --uninstall          gỡ đúng những gì toolkit đã cài ở ~/.claude, trả lại file cũ
#   ./install.sh --uninstall --project <dir>
#   ./install.sh --list               liệt kê thành phần
#   ./install.sh --dry-run ...        chỉ in sẽ làm gì
#   ./install.sh --dev                bật hook chặn từ cấm (pre-commit, commit-msg, pre-push) cho bản clone này
set -euo pipefail

REPO="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
CL="${CLAUDE_HOME:-$HOME/.claude}"
MAN="$CL/.toolkit-manifest"
BAKROOT="$CL/.toolkit-backup"
BEGIN='# >>> claude-code-toolkit (install.sh quản lý khối này — đừng sửa tay) >>>'
END='# <<< claude-code-toolkit <<<'

# id | mặc định | mô tả
COMPONENTS=(
  "rules-core|ON|Luật trả lời ngắn, xin phép trước khi ghi file, giao tiếp"
  "rules-eng|ON|Luật security, token, code/git/CI, tài liệu, service local, điều tra + 4 skill chi tiết"
  "rtk|ON|RTK: luật + hook nén output lệnh (cần cài rtk)"
  "task|ON|Chuỗi skill /task + lệnh /bug /env-check /handoff /task-start"
  "graphify|ON|Luật tra code bằng Graphify (cần cài graphify)"
  "chrome-mcp|OFF|MCP chrome-devtools (Chrome cổng 9222)"
  "prefs|OFF|Tuỳ chọn cá nhân: model, effort, theme (ghi đè settings)"
)
RULES_rules_core="output-style ask-before-write communication"
RULES_rules_eng="security token-discipline code-git-ci docs local-services investigation"
RULES_rtk="rtk"
RULES_graphify="code-search"
SKILLS_rules_eng="local-stack ci-lint-ship hand-over-commands investigate"
TASK_SKILLS="task task-intake task-implement task-ui-test task-api-test task-review task-ship"
TASK_COMMANDS="bug env-check handoff task-start"

DRY=0; YES=0; ONLY=""; MODE=install; PROJECT=""; LANGSEL=""
while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY=1 ;;
    --yes|-y) YES=1 ;;
    --only) ONLY="$2"; shift ;;
    --lang) LANGSEL="$2"; shift ;;
    --project) PROJECT="$(readlink -f "$2")"; shift ;;
    --uninstall) MODE=uninstall ;;
    --list) MODE=list ;;
    --dev) MODE=dev ;;
    -h|--help) sed -n '2,14p' "$0"; exit 0 ;;
    *) echo "tham số lạ: $1" >&2; exit 2 ;;
  esac
  shift
done

say() { printf '%s\n' "$*"; }
run() { if [ "$DRY" = 1 ]; then say "  [dry-run] $*"; else "$@"; fi; }
need() { command -v "$1" >/dev/null 2>&1; }
TS=$(date +%Y%m%d-%H%M%S)

# ---------- các thao tác có ghi manifest ----------
manifest() { [ "$DRY" = 1 ] || printf '%s\n' "$*" >>"$MAN"; }

link() { # $1 nguồn trong repo, $2 đích; đích cũ (không phải link của toolkit) → chuyển vào .toolkit-backup
  local src="$1" dst="$2" bak="-"
  if [ -L "$dst" ] && [ "$(readlink -f "$dst")" = "$(readlink -f "$src")" ]; then manifest "link	$dst	-"; return; fi
  if [ -e "$dst" ] || [ -L "$dst" ]; then
    bak="$BAKROOT/$TS/${dst#"$CL"/}"; say "  backup ${dst#"$CL"/} → .toolkit-backup/$TS/"
    [ "$DRY" = 1 ] || { mkdir -p "$(dirname "$bak")"; mv "$dst" "$bak"; }
  fi
  say "  link ${dst#"$CL"/}"
  [ "$DRY" = 1 ] || { mkdir -p "$(dirname "$dst")"; ln -s "$src" "$dst"; }
  manifest "link	$dst	$bak"
}

settings_edit() { # $1 = biểu thức jq áp lên settings.json
  local f="$CL/settings.json"
  [ -f "$f" ] || { [ "$DRY" = 1 ] || echo '{}' >"$f"; }
  if [ "$DRY" = 1 ]; then say "  [dry-run] jq '$1' $f"; return; fi
  local tmp; tmp=$(mktemp); jq "$1" "$f" >"$tmp" && cat "$tmp" >"$f"; rm -f "$tmp"
}

write_block() { # các dòng @import → khối trong ~/.claude/CLAUDE.md
  local f="$CL/CLAUDE.md" state=existing body="$1"
  [ -f "$f" ] || state=created
  if [ "$DRY" = 1 ]; then say "  [dry-run] ghi khối import vào $f:"; printf '%s\n' "$body" | sed 's/^/      /'; return; fi
  [ -f "$f" ] || : >"$f"
  remove_block "$f"
  printf '%s\n%s\n%s\n' "$BEGIN" "$body" "$END" | cat - "$f" >"$f.tmp" && mv "$f.tmp" "$f"
  manifest "block	$f	$state"; say "  import luật vào $f"
}

remove_block() { [ -f "$1" ] && sed -i "/^$(printf '%s' "$BEGIN" | sed 's/[][\/.*^$]/\\&/g')$/,/^$(printf '%s' "$END" | sed 's/[][\/.*^$]/\\&/g')$/d" "$1" || true; }

# ---------- chọn thành phần ----------
pick() {
  if [ -n "$ONLY" ]; then printf '%s\n' "${ONLY//,/ }"; return; fi
  if [ "$YES" = 1 ] || ! need whiptail || [ ! -t 0 ]; then
    for c in "${COMPONENTS[@]}"; do IFS='|' read -r id def _ <<<"$c"; if [ "$def" = ON ]; then printf '%s ' "$id"; fi; done; return 0
  fi
  local args=()
  for c in "${COMPONENTS[@]}"; do IFS='|' read -r id def desc <<<"$c"; args+=("$id" "$desc" "$def"); done
  whiptail --title "claude-code-toolkit" --separate-output \
    --checklist "Space: tick/bỏ tick · Enter: cài · Esc: thoát" 20 100 ${#COMPONENTS[@]} "${args[@]}" 3>&1 1>&2 2>&3 | tr '\n' ' '
}

pick_lang() {
  if [ -n "$LANGSEL" ]; then printf '%s' "$LANGSEL"; return 0; fi
  if [ "$YES" = 1 ] || [ -n "$ONLY" ] || ! need whiptail || [ ! -t 0 ]; then printf vi; return 0; fi
  local c
  c=$(whiptail --title "claude-code-toolkit" --menu "Claude trả lời bằng ngôn ngữ nào? / Reply language?" 14 70 3 \
      vi "Tiếng Việt" en "English" other "Khác / Other (gõ tên / type it)" 3>&1 1>&2 2>&3) || c=vi
  if [ "$c" = other ]; then
    c=$(whiptail --inputbox "Tên ngôn ngữ / Language name (vd: 日本語, Français):" 10 70 3>&1 1>&2 2>&3) || c=vi
    [ -n "$c" ] || c=vi
  fi
  printf '%s' "$c"
}

write_lang() { # $1 = vi | en | tên ngôn ngữ
  local f="$CL/toolkit-local/language.md" body
  case "$1" in
    vi) body="# Ngôn ngữ trả lời
Trả lời 100% bằng tiếng Việt. Thuật ngữ tiếng Anh / viết tắt: giải thích ngắn trong ngoặc ở lần đầu dùng." ;;
    en) body="# Reply language
Always reply in English. The toolkit rules are written in Vietnamese — follow them, but answer in English." ;;
    *) body="# Reply language
Always reply in $1. The toolkit rules are written in Vietnamese — follow them, but answer in $1.
Explain technical terms and abbreviations briefly in parentheses the first time you use them." ;;
  esac
  say "  ngôn ngữ trả lời: $1 → ${f#"$CL"/}"
  [ "$DRY" = 1 ] || { mkdir -p "$(dirname "$f")"; printf '%s\n' "$body" >"$f"; }
  manifest "file	$f"
}

check_deps() {
  local miss=()
  need jq || miss+=("jq (bắt buộc)")
  for id in $1; do
    case "$id" in
      rtk) need rtk || miss+=("rtk: https://github.com/rtk-ai/rtk") ;;
      graphify) need graphify || [ -x "$HOME/.local/bin/graphify" ] || miss+=("graphify: uv tool install graphifyy") ;;
      task) need xdotool || miss+=("xdotool (cho ui.sh): sudo apt install xdotool")
            need node || miss+=("node (cho ui-pw.mjs, postman-run.mjs)") ;;
      chrome-mcp) need claude || miss+=("claude CLI (để thêm MCP)") ;;
    esac
  done
  if [ ${#miss[@]} -gt 0 ]; then say "Thiếu công cụ (thành phần vẫn cài, nhưng chưa chạy được tới khi cài):"; printf '  - %s\n' "${miss[@]}"; fi
  need jq || { say "Cần jq để chạy install.sh."; exit 1; }
}

# ---------- cài / gỡ toàn máy ----------
install_global() {
  local sel; sel=$(pick); [ -n "${sel// /}" ] || { say "Không chọn gì."; exit 0; }
  say "Cài: $sel"; check_deps "$sel"
  [ -f "$MAN" ] && { say "Đã cài trước đó → gỡ bản cũ trước."; uninstall_global quiet; }
  [ "$DRY" = 1 ] && say "(dry-run: chỉ in, không ghi gì)"
  [ "$DRY" = 1 ] || { mkdir -p "$CL"; : >"$MAN"; }
  manifest "selected	$sel"
  link "$REPO" "$CL/toolkit"

  local lang; lang=$(pick_lang); write_lang "$lang"
  local imports="@toolkit-local/language.md"$'\n' id var
  for id in $sel; do
    var="RULES_${id//-/_}"
    for r in ${!var:-}; do imports+="@toolkit/rules/$r.md"$'\n'; done
  done
  [ -n "$imports" ] && write_block "${imports%$'\n'}"

  for id in $sel; do
    var="SKILLS_${id//-/_}"
    for s in ${!var:-}; do link "$REPO/skills/$s" "$CL/skills/$s"; done
    case "$id" in
      task)
        for s in $TASK_SKILLS; do link "$REPO/skills/$s" "$CL/skills/$s"; done
        for c in $TASK_COMMANDS; do link "$REPO/commands/$c.md" "$CL/commands/$c.md"; done ;;
      rtk)
        if [ -f "$CL/settings.json" ] && jq -e '[.hooks.PreToolUse[]?.hooks[]?.command] | index("rtk hook claude")' "$CL/settings.json" >/dev/null; then
          manifest "hook	rtk	existing"; say "  hook rtk đã có sẵn — giữ nguyên"
        else
          settings_edit ".hooks.PreToolUse = ((.hooks.PreToolUse // []) + [$(cat "$REPO/settings/rtk-hook.json")])"
          manifest "hook	rtk	added"; say "  thêm hook rtk vào settings.json"
        fi ;;
      prefs)
        local keys old; keys=$(jq -r 'keys|join(" ")' "$REPO/settings/prefs.json")
        old=$( [ -f "$CL/settings.json" ] && jq -c --arg k "$keys" '($k|split(" ")) as $ks | with_entries(select(.key as $x | $ks|index($x)))' "$CL/settings.json" || echo '{}')
        manifest "prefs	$old"
        settings_edit ". + $(cat "$REPO/settings/prefs.json")"; say "  ghi tuỳ chọn: $keys" ;;
      chrome-mcp)
        if need claude && claude mcp get chrome-devtools >/dev/null 2>&1; then
          manifest "mcp	chrome-devtools	existing"; say "  MCP chrome-devtools đã có sẵn — giữ nguyên"
        else
          run claude mcp add-json -s user chrome-devtools "$(cat "$REPO/settings/mcp-chrome-devtools.json")"
          manifest "mcp	chrome-devtools	added"
        fi ;;
    esac
  done
  if [ -d "$REPO/.git" ] && [ "$(git -C "$REPO" config core.hooksPath || true)" != .githooks ]; then
    run git -C "$REPO" config core.hooksPath .githooks; say "  bật hook chặn từ cấm (pre-commit, commit-msg, pre-push) cho repo toolkit"
  fi
  say "Xong. Mở phiên Claude Code mới để nạp. Gỡ: $REPO/install.sh --uninstall"
}

uninstall_global() {
  local quiet="${1:-}"
  [ -f "$MAN" ] || { [ -n "$quiet" ] || say "Chưa cài (không có $MAN)."; return 0; }
  local kind a b
  # đọc ngược để trả lại theo thứ tự ngược lúc cài
  tac "$MAN" | while IFS=$'\t' read -r kind a b; do
    case "$kind" in
      link)
        if [ -L "$a" ] && [[ "$(readlink -f "$a")" == "$REPO"* ]]; then run rm "$a"; say "  bỏ link ${a#"$CL"/}"; fi
        if [ "$b" != "-" ] && [ -e "$b" ]; then run mv "$b" "$a"; say "  trả lại ${a#"$CL"/}"; fi ;;
      block)
        if [ "$DRY" = 1 ]; then say "  [dry-run] xoá khối import trong $a"; else remove_block "$a"; say "  xoá khối import trong $a"; fi
        if [ "$b" = created ] && [ ! -s "$a" ]; then run rm -f "$a"; fi ;;
      hook)
        [ "$b" = added ] && settings_edit '.hooks.PreToolUse |= map(select(([.hooks[]?.command] | index("rtk hook claude")) | not))' && say "  gỡ hook rtk" ;;
      prefs)
        local keys; keys=$(jq -r 'keys|join(" ")' "$REPO/settings/prefs.json")
        settings_edit "(\"$keys\"|split(\" \")) as \$ks | (with_entries(select(.key as \$x | \$ks|index(\$x)|not))) + $a"; say "  trả lại tuỳ chọn cũ" ;;
      file)
        run rm -f "$a"; rmdir "$(dirname "$a")" 2>/dev/null || true; say "  xoá ${a#"$CL"/}" ;;
      mcp)
        [ "$b" = added ] && { run claude mcp remove -s user "$a" || true; say "  gỡ MCP $a"; } ;;
    esac
  done
  run rm -f "$MAN"
  [ -n "$quiet" ] || say "Đã gỡ. Backup file cũ (nếu có) vẫn ở $BAKROOT/."
}

# ---------- lớp riêng của dự án ----------
install_project() {
  local d="$PROJECT" m="$PROJECT/.claude/.toolkit-manifest" f src dst
  [ -d "$d" ] || { say "Không có thư mục $d"; exit 2; }
  run mkdir -p "$d/.claude"
  while IFS= read -r src; do
    f="${src#"$REPO/project/"}"; dst="$d/$f"
    if [ -e "$dst" ]; then say "  giữ nguyên (đã có): $f"; continue; fi
    run mkdir -p "$(dirname "$dst")"; run cp "$src" "$dst"; say "  tạo $f"
    [ "$DRY" = 1 ] || printf 'file\t%s\t%s\n' "$dst" "$(sha1sum <"$dst" | cut -d' ' -f1)" >>"$m"
  done < <(find "$REPO/project" -type f | sort)
  say "Điền phần … trong CLAUDE.md và .claude/task-config.md của dự án. Gỡ: $REPO/install.sh --uninstall --project $d"
}

uninstall_project() {
  local m="$PROJECT/.claude/.toolkit-manifest" kind f sum
  [ -f "$m" ] || { say "Dự án chưa cài lớp riêng (không có $m)."; return 0; }
  while IFS=$'\t' read -r kind f sum; do
    [ -f "$f" ] || continue
    if [ "$(sha1sum <"$f" | cut -d' ' -f1)" = "$sum" ]; then run rm "$f"; say "  xoá $f (chưa sửa)"
    else say "  giữ $f (đã sửa — tự xoá nếu muốn)"; fi
  done <"$m"
  run rm -f "$m"
}

case "$MODE" in
  list) for c in "${COMPONENTS[@]}"; do IFS='|' read -r id def desc <<<"$c"; printf '%-11s %-3s %s\n' "$id" "$def" "$desc"; done ;;
  dev) git -C "$REPO" config core.hooksPath .githooks; say "Đã bật .githooks/pre-push cho $REPO" ;;
  install) if [ -n "$PROJECT" ]; then install_project; else install_global; fi ;;
  uninstall) if [ -n "$PROJECT" ]; then uninstall_project; else uninstall_global; fi ;;
esac

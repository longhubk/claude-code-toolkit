# claude-code-toolkit

Bộ luật, skill và script để Claude Code làm việc **gọn token, đúng quy trình, an toàn với secret** — cài được ở mọi máy, mọi dự án.

> **English:** rules, skills and helper scripts for Claude Code — concise output, a `/task` ticket workflow, CI-exact lint before push,
> secret safety, real-browser UI testing, token-saving tools. Run `./install.sh`, tick what you want, **pick your reply language**
> (Vietnamese, English, or type any language), done. `./install.sh --uninstall` reverts everything.
> Rules and skills are written in Vietnamese; Claude follows them and replies in the language you chose. MIT licensed.

## Cài đặt

```bash
git clone git@github.com:longhubk/claude-code-toolkit.git ~/claude-code-toolkit
cd ~/claude-code-toolkit
./install.sh                         # bảng tick chọn: ↑↓ di chuyển · Space tick/bỏ · Enter cài
```

Sau bảng tick là câu hỏi **ngôn ngữ trả lời**: Tiếng Việt / English / Khác (gõ tên ngôn ngữ, vd `日本語`).
Không muốn bảng chọn: `./install.sh --yes --lang en` (mặc định `vi`) hoặc `./install.sh --only rules-core,task --lang vi`.
Ngôn ngữ được ghi vào `~/.claude/toolkit-local/language.md` — ở máy, ngoài repo; đổi thì chạy lại `install.sh`.
Xem trước sẽ làm gì: thêm `--dry-run`.

Mở phiên Claude Code mới là có hiệu lực.

## Gỡ cài đặt

```bash
~/claude-code-toolkit/install.sh --uninstall
```

Gỡ **đúng** những gì toolkit đã cài (ghi trong `~/.claude/.toolkit-manifest`) và trả lại file cũ. Không đụng thứ khác.
File cũ bị thay lúc cài nằm ở `~/.claude/.toolkit-backup/<giờ cài>/`.

## Cập nhật

```bash
cd ~/claude-code-toolkit && git pull
```

Cài bằng symlink nên không phải cài lại. Thêm / bỏ thành phần: chạy lại `./install.sh`.

## Thành phần

| Mã | Mặc định | Gồm gì |
|---|---|---|
| `rules-core` | ✅ | Trả lời ngắn · xin phép trước khi ghi file · giao tiếp (giải thích thuật ngữ, chỉ đường UI, bảo gì làm nấy, tự sửa luật khi bị nhắc) |
| `rules-eng` | ✅ | Luật: security · tiết kiệm token + lệnh nặng qua `safe-run.sh` · code / git / CI · tài liệu · service local · điều tra. Kèm 4 skill nạp khi cần: `local-stack` (gõ terminal VSCode bằng xdotool, debug stack), `ci-lint-ship` (lint đúng CI, dựng lại chuỗi PR), `hand-over-commands` (chạy thử trước khi đưa lệnh), `investigate` (điều tra bằng dữ liệu thật) |
| `rtk` | ✅ | Luật dùng [rtk](https://github.com/rtk-ai/rtk) + hook tự nén output lệnh (giảm 60–90% token) |
| `task` | ✅ | Chuỗi skill `/task <KEY>`: intake → implement → ui-test / api-test → review → ship; lệnh `/bug`, `/env-check`, `/handoff`, `/task-start` |
| `graphify` | ✅ | Luật tra code bằng graph (Graphify) trước khi grep |
| `chrome-mcp` | ⬜ | MCP chrome-devtools nối Chrome cổng 9222 |
| `prefs` | ⬜ | Tuỳ chọn cá nhân: model, effort, theme (ghi đè settings; gỡ thì trả lại giá trị cũ) |

Luật được nạp bằng một khối `@toolkit/rules/...` ở đầu `~/.claude/CLAUDE.md` — phần bạn tự viết trong file đó giữ nguyên.

**3 tầng, để tiết kiệm token:** luật (nạp trọn mọi phiên) chỉ giữ ý chính · skill (mỗi phiên chỉ nạp 1 dòng mô tả, nội dung nạp khi dùng) giữ quy trình chi tiết · memory của Claude chỉ giữ sự thật tạm thời của máy (DB đang dùng, VPN…), không giữ cách làm.

## Lớp riêng cho từng dự án

Luật chung ở `~/.claude`, phần riêng của dự án nằm trong dự án:

```bash
~/claude-code-toolkit/install.sh --project ~/code/my-app
```

Tạo (chỉ khi chưa có): `CLAUDE.md` (bản đồ repo, file mật, luật riêng), `.claude/task-config.md` (nhánh gốc, lệnh build / lint CI / test,
script chạy service, cách query DB — skill `/task` đọc file này), `.claude/settings.json` (quyền allow / deny an toàn), `docs/templates/`.
Gỡ: `install.sh --uninstall --project ~/code/my-app` — chỉ xoá file chưa bị sửa.

**Đừng chép luật chung vào `CLAUDE.md` của dự án** — trùng thì tốn token và dễ mâu thuẫn.

## Script đi kèm (`~/.claude/toolkit/bin/`)

| Script | Làm gì | Cần |
|---|---|---|
| `safe-run.sh` | Chạy build / test trong "lồng" giới hạn RAM / CPU để máy không treo | Linux, systemd |
| `ui-pw.mjs` | Điều khiển Chrome thật bằng Playwright, chọn nút theo tên, mã thoát rõ để biết khi nào fallback | Node ≥ 18, `npm i -g playwright-core` |
| `ui.sh` | Fallback: click / gõ / chụp theo toạ độ bằng xdotool; cũng dùng để gõ lệnh vào terminal VSCode | X11, `xdotool` |
| `postman-run.mjs` | Chạy Postman collection vào API **local** (chặn host khác), in bảng kết quả ngắn | Node |
| `log-grep.sh` | Tóm tắt log service (status, request chậm, lỗi gộp, từ khoá) thay vì đọc cả file | Python 3; `LOG_GREP_DIR` |
| `graphify.sh` | Tra code bằng graph dựng offline, tự cập nhật theo commit | `uv tool install graphifyy` |
| `blocklist-suggest.py` | Gom tên người / công ty / từ lạ của dự án để thêm vào danh sách từ cấm | Python 3 |

Biến môi trường nên đặt trong `"env"` của `.claude/settings.json` dự án: `GRAPHIFY_DEFAULT_REPO`, `GRAPHIFY_CACHE`, `LOG_GREP_DIR`.

## Yêu cầu

`jq` (bắt buộc cho `install.sh`), `whiptail` (bảng chọn — Ubuntu có sẵn; không có thì dùng `--yes` / `--only`).
Các công cụ khác chỉ cần cho thành phần tương ứng — `install.sh` in ra cái còn thiếu.

## Đóng góp — chặn lộ thông tin riêng

`install.sh` tự bật 3 hook cho bản clone toolkit (hoặc `./install.sh --dev`):

| Hook | Chặn khi |
|---|---|
| `pre-commit` | dòng thêm mới hoặc tên file chứa từ cấm |
| `commit-msg` | message commit chứa từ cấm |
| `pre-push` | bất kỳ commit nào trong repo chứa từ cấm |

Danh sách từ cấm nằm **ngoài repo**: `~/.claude/toolkit-blocklist.txt` (hoặc `$TOOLKIT_BLOCKLIST`), mỗi dòng 1 regex, không phân biệt hoa thường —
vì chính nó chứa tên công ty / khách / người cần giấu. Hook chỉ chặn được từ **có trong danh sách**; để tìm từ chưa có:

```bash
~/.claude/toolkit/bin/blocklist-suggest.py ~/code/my-project     # in ứng viên: tác giả commit, domain email/URL, từ lạ lặp nhiều trong docs
```

Script chỉ in ra; duyệt rồi tự thêm dòng vào danh sách. Repo này chỉ chứa phần chung.

## Giấy phép

MIT — xem [LICENSE](LICENSE).

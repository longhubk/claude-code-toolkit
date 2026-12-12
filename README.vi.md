# claude-code-toolkit

### ✨ Sửa một lần, Claude nào cũng giỏi lên.

![claude-code-toolkit: quy trình làm ticket và số token tiết kiệm được](assets/banner.svg)

**Tiếng Việt** · [English](README.md)

Bộ luật, skill và script giúp **Claude Code** làm việc như một dev cẩn thận: trả lời ngắn, tiết kiệm token, làm ticket theo quy trình,
lint đúng như CI trước khi push, không bao giờ làm lộ secret, test trên trình duyệt thật — cài được ở mọi máy, mọi dự án.

> 💡 **Tinh tuý gom về một chỗ.** Luật, skill, script tốt nhất nằm chung trong repo này — mọi máy, mọi dự án chỉ link tới đây, nên
> **sửa một lần, commit, mọi nơi cùng nhận** (`git pull` là cập nhật). Có cải tiến? **Fork, commit rồi mở pull request** — rất hoan nghênh đóng góp.

> **English:** rules, skills and helper scripts for Claude Code — concise output, a `/task` ticket workflow, CI-exact lint before push,
> secret safety, real-browser UI testing, token-saving tools. Run `./install.sh`, tick what you want, **pick your reply language**
> (Vietnamese, English, or type any language), done. `./install.sh --uninstall` reverts everything.
> Rules and skills are written in Vietnamese; Claude follows them and replies in the language you chose. MIT licensed.

### Số đo thật, không phải quảng cáo

| | Kết quả | Nguồn |
|---|---|---|
| **rtk** nén output lệnh | **82,9%** token ít hơn — tiết kiệm 50,3 triệu token qua 16.113 lệnh | `rtk gain`, 2 tháng làm việc hằng ngày |
| **Graphify** + luật tra code của toolkit | đúng **18/18** (không graph: 17/18), **−26%** token, **−11%** tiền, 7 lượt thay vì 10 | 15 phiên chạy không giao diện trên codebase NestJS 1,9 nghìn file |
| Luật gốc của Graphify (để so) | −50% token nhưng chỉ đúng 15,5/18 — đọc lướt nên sót | cùng benchmark |
| Giới hạn tuần | **63%** gói Claude Pro sau cả tuần làm việc với **Opus 5.5 (effort medium–high)**, dự án nhiều repo — [ảnh chụp](assets/weekly-usage.png) | bảng Usage của Claude, 1 ngày trước khi reset |

Cách đo, bảng từng lượt và giới hạn: **[docs/benchmarks.md](docs/benchmarks.md)** (tiếng Anh).

**Mục lục:** [Hệ điều hành](#hệ-điều-hành-hỗ-trợ) · [Cài nhanh](#cài-nhanh) · [Dựng workspace dự án mới](#dựng-workspace-cho-dự-án-mới) · [Script chạy service + log](#chạy-service-và-ghi-log) ·
[Quy trình làm task](#quy-trình-làm-một-task-với-task) · [Bảng tra nhanh](#bảng-tra-nhanh) · [Luật, skill, memory](#luật-skill-memory--ghi-gì-ở-đâu) ·
[Chặn lộ thông tin](#chặn-lộ-thông-tin-khi-đóng-góp)

---

## Hệ điều hành hỗ trợ

**v0.1 chỉ hỗ trợ Ubuntu** — đã kiểm trên **Ubuntu 20.04 LTS, phiên X11** (bash 5, jq, whiptail).

| Hệ điều hành | Trạng thái |
|---|---|
| Ubuntu (X11) | ✅ hỗ trợ, đã kiểm |
| Distro Linux khác | ⚠️ có thể chạy, chưa kiểm — gặp lỗi xin mở issue kèm output |
| Ubuntu dùng Wayland | ⚠️ luật, skill, đa số script chạy được; phần UI dự phòng (`ui.sh`, xdotool) cần X11 (chọn "Ubuntu on Xorg" lúc đăng nhập) |
| macOS | ⏳ sẽ làm sau — luật và skill đã dùng được; `safe-run.sh` (systemd) và `ui.sh` (xdotool) cần bản thay thế |
| Windows (WSL) | ⏳ sẽ làm sau |

`./install.sh --version` in phiên bản đang cài; trình cài sẽ cảnh báo khi chạy trên hệ chưa kiểm.

## Cài nhanh

```bash
git clone git@github.com:longhubk/claude-code-toolkit.git
cd claude-code-toolkit
./install.sh
```

1. **Bảng tick chọn** thành phần: ↑↓ di chuyển · `Space` tick / bỏ tick · `Enter` cài.
2. **Chọn ngôn ngữ trả lời:** Tiếng Việt / English / Khác (gõ tên, vd `日本語`).
3. Mở phiên Claude Code mới → có hiệu lực.

Không cần bảng chọn: `./install.sh --yes --lang en` · chỉ vài phần: `./install.sh --only rules-core,task --lang vi` · xem trước: thêm `--dry-run`.

| Việc | Lệnh |
|---|---|
| Gỡ toàn bộ (trả lại file cũ) | `./install.sh --uninstall` |
| Cập nhật | `git pull` — cài bằng symlink nên không phải cài lại |
| Thêm / bỏ thành phần, đổi ngôn ngữ | chạy lại `./install.sh` |
| Xem danh sách thành phần | `./install.sh --list` |

`install.sh` ghi lại mọi thứ nó đặt vào `~/.claude` (`~/.claude/.toolkit-manifest`); gỡ là gỡ **đúng** những thứ đó.
File cũ bị thay lúc cài nằm ở `~/.claude/.toolkit-backup/<giờ cài>/`.

### Thành phần cài toàn máy

| Mã | Mặc định | Gồm gì |
|---|---|---|
| `rules-core` | ✅ | Trả lời ngắn · xin phép trước khi ghi file · giao tiếp (giải thích thuật ngữ, chỉ đường UI, bảo gì làm nấy, tự sửa luật khi bị nhắc) |
| `rules-eng` | ✅ | Luật security · token · code / git / CI · tài liệu · service local · điều tra; kèm 4 skill: `local-stack`, `ci-lint-ship`, `hand-over-commands`, `investigate` |
| `rtk` | ✅ | [rtk](https://github.com/rtk-ai/rtk): hook tự nén output lệnh (giảm 60–90% token) |
| `task` | ✅ | Chuỗi skill `/task <KEY>` + lệnh `/bug`, `/env-check`, `/handoff` |
| `graphify` | ✅ | Tra code bằng graph (Graphify) trước khi grep |
| `brainstorm` | ✅ | Skill `brainstorming` → `writing-plans` (chỉnh từ [obra/superpowers](https://github.com/obra/superpowers), MIT): hỏi rõ ý định từng câu, so 2–3 hướng làm, chốt design vào `docs/specs/`, rồi lập kế hoạch từng bước vào `docs/plans/` |
| `chrome-mcp` | ⬜ | MCP chrome-devtools nối Chrome cổng 9222 |
| `prefs` | ⬜ | Tuỳ chọn cá nhân: model, effort, theme (gỡ thì trả lại giá trị cũ) |

---

## Dựng workspace cho dự án mới

Một **workspace** = 1 thư mục chứa toolkit + các repo code + tài liệu, log, script chạy của dự án:

```text
my-workspace/
├── claude-code-toolkit/      ← git clone toolkit vào đây (repo riêng)
├── my-api/  my-web/          ← các repo code (repo riêng)
├── CLAUDE.md                 ← luật RIÊNG dự án: bản đồ repo, file mật, luật nghiệp vụ
├── AGENTS.md                 ← bản rút gọn cho AI khác (Cursor, Codex, Copilot)
├── .claude/
│   ├── settings.json         ← quyền allow / deny an toàn + LOG_GREP_DIR
│   └── task-config.md        ← chi tiết cho /task: nhánh gốc, lệnh lint CI, script service, cách query DB
├── docs/
│   ├── srs/                  ← tài liệu yêu cầu khách đưa (SRS, spec, Q&A) — chỉ đọc
│   ├── tasks/<trạng thái>/<KEY>/   ← mỗi ticket 1 thư mục
│   ├── research/  handoffs/
├── scripts/                  ← <service>-up.sh, mỗi service 1 file
├── logs/<service>/           ← log của service (5 file gần nhất)
├── secrets/                  ← (tuỳ chọn) credential khách giao, quyền 700
└── infra/compose/            ← (tuỳ chọn) docker compose DB / cache local
```

**Các bước:**

```bash
mkdir my-workspace && cd my-workspace
git clone git@github.com:longhubk/claude-code-toolkit.git
./claude-code-toolkit/install.sh                    # lần đầu trên máy: cài luật + skill toàn máy
./claude-code-toolkit/install.sh --project .        # dựng khung workspace (bảng tick: base, agents, docs, scripts, logs, gitignore, secrets, infra)
git clone <repo code của bạn>                       # clone các repo vào cùng thư mục
```

Sau đó điền phần `…` trong `CLAUDE.md` (bản đồ repo, file mật) và `.claude/task-config.md` (nhánh gốc, lệnh lint CI, script service).
Không chắc thì cứ chạy `/task <KEY>` — skill sẽ hỏi đúng những ô còn trống rồi ghi vào.

- File đã có thì **giữ nguyên**, không ghi đè. Gỡ: `install.sh --uninstall --project .` — chỉ xoá file chưa sửa, thư mục trống.
- **Đừng chép luật chung vào `CLAUDE.md` của dự án** — trùng thì tốn token và dễ mâu thuẫn.

---

## Chạy service và ghi log

Mỗi service có **1 script** trong `scripts/`. Script gọi `run-logged.sh` để vừa in ra terminal vừa ghi log; Claude đọc log bằng `log-grep.sh`
(bản tóm tắt vài dòng thay vì cả file — tiết kiệm token).

```text
scripts/api-up.sh ──► run-logged.sh api -- npm run start ──► logs/api/api_20261211-093000.log ──► log-grep.sh api
                        (in terminal + ghi file, giữ 5 file, che token)                          (status, request chậm, lỗi gộp, từ khoá)
```

**Tạo script cho 1 service:**

1. Chép mẫu: `cp scripts/example-up.sh scripts/api-up.sh`
2. Sửa khối CẤU HÌNH trong file:
   ```bash
   NAME=api                     # tên service = tên thư mục log: logs/api/
   REPO="$WS/my-api"            # repo của service
   PORT=3001
   CMD=(npm run start)          # lệnh chạy
   ```
3. Chạy trong **terminal VSCode**: `./scripts/api-up.sh`. Script tự chặn nếu port đã có tiến trình (không bật bản thứ hai).
4. Ghi dòng của service vào bảng "Service local" trong `.claude/task-config.md` — Claude sẽ tự bật / tắt / restart bằng cách gõ vào terminal đó
   (skill `local-stack`), bạn không phải làm tay.

**Log:**

| | |
|---|---|
| Ghi ở | `logs/<NAME>/<NAME>_<YYYYmmdd-HHMMSS>.log` |
| Giữ | 5 file mới nhất (`--keep N` hoặc `LOG_KEEP=N`), file cũ hơn tự xoá |
| Che | `Bearer xxx` / `Basic xxx` → `<redacted>` trước khi ghi **và** trước khi in |
| Đọc | `~/.claude/toolkit/bin/log-grep.sh api --since 09:30 -k createOrder` |

Không cần script: `~/.claude/toolkit/bin/run-logged.sh web -- npx next dev -p 3000`.

---

## Quy trình làm một task với `/task`

Gõ trong Claude Code: **`/task PROJ-123`** (hoặc chỉ số `123`). Claude chạy cả vòng, chỉ dừng ở những điểm cần người.

```mermaid
flowchart LR
  A["0 · Kế hoạch<br/>phân loại, chọn bước"] --> B["1 · task-intake<br/>ticket + SRS + code"]
  B --> C["2 · task-implement<br/>nhánh, code, test, lint CI"]
  C --> D{"có màn hình?"}
  D -- có --> E["3 · task-ui-test<br/>Chrome thật"]
  D -- chỉ API --> F["3 · task-api-test<br/>Postman vào API local"]
  E --> G["4 · task-review<br/>/code-review + /simplify"]
  F --> G
  G --> H["5 · task-ship<br/>commit, push, PR, handoff"]
```

**Từng bước, và file sinh ra trong `docs/tasks/<trạng thái>/<KEY>/`:**

| Bước | Claude làm gì | File |
|---|---|---|
| 0 · Kế hoạch | Tìm / tạo thư mục task, phân loại (UI / API / docs), chọn bước chạy, ghi Kế hoạch. **Dừng 1 lần** chờ bạn gật (trừ khi bạn nói "làm luôn") | `notes.md` |
| 1 · Nhận task | Đọc ticket + ảnh / chat bạn dán, tìm đoạn liên quan trong `docs/srs/`, xác định repo + nhánh gốc thật, đọc code đúng chỗ, liệt kê câu hỏi **kèm phương án mặc định** | `notes.md` (Tóm tắt, Câu hỏi) |
| 2 · Code | Tạo nhánh từ nhánh gốc, code + unit test, build, **lint đúng lệnh CI cả repo**, so test với nhánh gốc (worktree riêng), ghi bước làm tay sau deploy | `manual-steps.md` |
| 3 · Test | UI: Playwright trên Chrome thật (fallback xdotool), ảnh before / after. API: chỉnh collection Postman có sẵn, chạy vào API local. Đối chiếu log + DB | `ui-test.md` + `ui-test/*.png` · `api-test.md` |
| 4 · Review | `/code-review` + `/simplify` + checklist chung + checklist riêng trong task-config; sửa xong tự test lại | `notes.md` |
| 5 · Ship | **Chỉ khi bạn bảo "commit / push / ship".** Rebase base mới nhất, lint + test lại, hỏi trước commit, hỏi trước push, viết PR, bàn giao QA | `pr.md` · `docs/handoffs/` |

- **`notes.md` là bảng điều khiển** của task: `📍 Đang ở đâu` + bảng `✅ Tiến độ` + `Việc còn lại / bị chặn`. Chạy lại `/task <KEY>` là tiếp đúng chỗ dừng.
- **Câu hỏi chưa có trả lời không chặn code** — Claude làm theo phương án mặc định. Bạn dán ảnh / tin nhắn trả lời → Claude ghi ngay vào đúng dòng câu hỏi.
- **Chỉ dừng khi:** duyệt Kế hoạch · có câu hỏi mới cần gửi người · nút ghi dữ liệu nằm ngoài Kế hoạch · commit / push.
- **Tài liệu yêu cầu:** bỏ file khách đưa (SRS, spec, Q&A đã chốt) vào `docs/srs/` — không đổi tên. Skill tìm theo từ khoá ticket;
  SRS nói khác ticket thì ghi thành câu hỏi, trích nguyên văn.

---

## Bảng tra nhanh

### Lệnh gõ trong Claude Code

| Gõ | Làm gì |
|---|---|
| `/task PROJ-123` | Chạy cả vòng một ticket (xem trên). `/task 12 13` = nhiều ticket lần lượt |
| `/bug <mô tả>` | Bug report tái hiện được, theo mẫu, đã che dữ liệu nhạy cảm |
| `/handoff <KEY>` | File bàn giao Dev → QA, kèm kết quả test / lint thật |
| `/env-check` | Kiểm stack local (Node, docker, port, nhánh từng repo) — không in secret |
| `/code-review`, `/simplify` | Review diff / dọn code (có sẵn trong Claude Code; `/task` gọi ở bước review) |

### Skill Claude tự dùng khi đúng tình huống

| Skill | Khi nào |
|---|---|
| `task-intake` → `task-implement` → `task-ui-test` / `task-api-test` → `task-review` → `task-ship` | Các bước của `/task`, gọi riêng được ("test UI task này", "review code task") |
| `local-stack` | Bật / tắt / restart service (gõ vào terminal VSCode), debug "chạy không lên" |
| `ci-lint-ship` | Trước commit / push; CI lint trượt; sửa commit giữa chuỗi PR đã push |
| `hand-over-commands` | Trước khi đưa bạn một chuỗi lệnh để tự chạy — tự chạy thử trước |
| `investigate` | "Tại sao…", bug khó hiểu — lấy request / log / DB thật, không đoán |

### Script (`~/.claude/toolkit/bin/`)

| Script | Làm gì | Cần |
|---|---|---|
| `run-logged.sh` | Chạy service, ghi log 5 file gần nhất, che token | bash |
| `log-grep.sh` | Tóm tắt log: status, request chậm, lỗi gộp, từ khoá | Python 3 |
| `safe-run.sh` | Chạy build / test trong "lồng" giới hạn RAM / CPU — máy không treo | Linux, systemd |
| `ui-pw.mjs` | Điều khiển Chrome thật bằng Playwright, chọn nút theo tên, mã thoát rõ để biết khi nào fallback | Node ≥ 18, `npm i -g playwright-core` |
| `ui.sh` | Fallback: click / gõ / chụp theo toạ độ; gõ lệnh vào terminal VSCode | X11, `xdotool` |
| `postman-run.mjs` | Chạy Postman collection vào API **local** (chặn host khác) | Node |
| `graphify.sh` | Tra code bằng graph dựng offline, tự cập nhật theo commit | `uv tool install graphifyy` |
| `blocklist-suggest.py` | Gom tên người / công ty / từ lạ của dự án để thêm vào danh sách từ cấm | Python 3 |

---

## Luật, skill, memory — ghi gì ở đâu

Ba tầng, để **đúng** mà vẫn **rẻ token**:

| Tầng | Nạp vào phiên | Dùng cho |
|---|---|---|
| **Luật** (`rules/*.md`) | Trọn, mọi phiên | Điều cốt lõi phiên nào cũng cần — viết ngắn |
| **Skill** (`skills/*/SKILL.md`) | 1 dòng mô tả; nội dung khi dùng | Quy trình chi tiết theo tình huống |
| **Memory** của Claude | 1 dòng mục lục; nội dung khi cần | Sự thật **tạm thời** của máy (DB đang dùng, VPN đã bật…) |

Khi bạn nhắc lỗi hay dặn điều mới, Claude chọn chỗ ghi theo câu hỏi *"còn đúng sau 3 tháng, ở dự án khác không?"*:
cách làm chung → luật / skill toolkit · cách làm riêng dự án → `CLAUDE.md` / `task-config.md` · sự thật tạm thời → memory. **Cấm ghi cách làm vào memory.**

**Luật đang có:** `output-style` (trả lời ngắn) · `ask-before-write` (xin phép trước khi ghi file) · `communication` · `security` (luật cao nhất) ·
`token-discipline` · `code-git-ci` · `docs` · `local-services` · `investigation` · `code-search` · `rtk`.

---

## Chặn lộ thông tin khi đóng góp

`install.sh` tự bật 3 hook cho bản clone toolkit (hoặc `./install.sh --dev`):

| Hook | Chặn khi |
|---|---|
| `pre-commit` | dòng thêm mới, tên file, hoặc **tên / email người commit** chứa từ cấm |
| `commit-msg` | message commit chứa từ cấm |
| `pre-push` | bất kỳ commit nào trong repo chứa từ cấm |

Danh sách từ cấm nằm **ngoài repo**: `~/.claude/toolkit-blocklist.txt` (hoặc `$TOOLKIT_BLOCKLIST`) — mỗi dòng 1 regex, không phân biệt hoa thường,
vì chính nó chứa tên công ty / khách / người cần giấu. Hook chỉ chặn được từ **có trong danh sách**; tìm từ chưa có:

```bash
~/.claude/toolkit/bin/blocklist-suggest.py ~/my-workspace    # in ứng viên: tác giả commit, domain email / URL, từ lạ lặp nhiều trong docs
```

Script chỉ in ra; duyệt rồi tự thêm dòng vào danh sách. Repo này chỉ chứa phần chung.

## Yêu cầu

`jq` (bắt buộc cho `install.sh`), `whiptail` (bảng chọn — Ubuntu có sẵn; không có thì dùng `--yes` / `--only`).
Công cụ khác chỉ cần cho thành phần tương ứng — `install.sh` in ra cái còn thiếu. Script UI cần Linux X11.

## Giấy phép

MIT — xem [LICENSE](LICENSE).

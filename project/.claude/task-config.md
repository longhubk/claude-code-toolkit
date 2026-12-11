# task-config — phần riêng của dự án cho chuỗi skill `/task`

> Các skill `task*` của toolkit là bản chung. Mọi thứ riêng của dự án nằm ở đây.
> Skill đọc file này ở đầu mỗi bước. Mục nào không có → skill hỏi user 1 câu rồi ghi bổ sung vào đây.

## Ticket
- Mẫu mã ticket: `PROJ-123`
- Thư mục task: `docs/tasks/<trạng thái>/<KEY>/` (trạng thái: `to-do`, `in-progress`, `code-review`, `qa`, `done`)
- Kéo ticket về máy (tuỳ chọn): `<lệnh đồng bộ ticket, vd jira-sync add <KEY>>` — không có thì đọc ticket user dán.
- Tài liệu yêu cầu (SRS, spec, Q&A đã chốt): `docs/srs/`
- Ngôn ngữ: câu hỏi gửi người + PR + `manual-steps.md` + `api-test.md` viết bằng: `English`

## Repo
| Repo | Vai trò | Rules phải đọc | Nhánh gốc | Build | Lint đúng CI (cả repo) | Unit test |
|---|---|---|---|---|---|---|
| `my-api` | Backend | `my-api/CLAUDE.md` | `main` | `npm run build` | `npx prettier@<ver> --list-different "src/**/*.ts"` | Jest: `npx jest <file spec>` |
| `my-web` | Frontend | `my-web/AGENTS.md` | `main` | `npm run build` | `npm run lint` | Vitest: `npx vitest run <file>` |

Skill / quy ước phải nạp thêm khi code repo nào: `my-api` → skill `<tên skill quy ước>`.
Format commit: `<KEY> <mô tả>`.

## Service local
| Việc | Script | Port | Dấu hiệu đã lên |
|---|---|---|---|
| API | `./scripts/api-up.sh` | 3001 | `GET /health` = 200 |
| Web | `./scripts/web-up.sh` | 3000 | trang chủ trả 200 |

Mỗi service 1 script, chép từ `scripts/example-up.sh` (ghi log qua `run-logged.sh`).

Bẫy khởi động đã gặp: …
Log: `logs/<tên service>/` (5 file gần nhất) → `~/.claude/toolkit/bin/log-grep.sh <tên service> --since HH:MM -k <từ khoá>`

## DB local
Cách query không in secret: `<vd docker exec <container> mongosh "$URI" --quiet --eval '...'>` (URI lấy từ `.env` bằng biến shell).

## UI test
- URL local: …
- Đường đi menu đã kiểm: …
- Tài khoản test: lấy từ … (không ghi mật khẩu ở đây)

## API test
- Nguồn collection Postman theo thứ tự ưu tiên: (1) user đưa kèm, (2) task trước cùng chủ đề, (3) mẫu của module ở `…`.
- `base_url`: `http://localhost:3001/api/v1` · Auth: basic `PM_USER`/`PM_PASS` lấy từ …
- Collection chỉ để đọc, **không chạy**: …

## Review — checklist riêng của dự án
- [ ] …

## Bàn giao
- Xin tài khoản test qua: …

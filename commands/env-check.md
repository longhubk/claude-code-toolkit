---
description: Kiểm tra sức khoẻ stack local, không in secret
---
Kiểm tra và báo cáo dạng bảng, **tuyệt đối không in giá trị secret** (chỉ `<redacted>`).
Danh sách service / port lấy từ mục "Service local" trong `.claude/task-config.md` (không có → hỏi 1 câu).

1. `node -v`, `docker compose version` (nếu dự án dùng docker)
2. Container của dự án: `docker ps --format '{{.Names}} {{.Status}}'`
3. Port đang chiếm: `ss -ltnp | grep -E ':(<các port>)\b'`
4. Mỗi repo: `git status --short | head -5` + `git branch --show-current`
5. Repo nào có `.env`: chỉ liệt kê **tên biến** (`grep -oE '^[A-Z_0-9]+'`), không bao giờ in giá trị.

Kết luận: 1 bảng Service | Trạng thái | Việc cần làm. Tối đa 80 từ phần văn xuôi.

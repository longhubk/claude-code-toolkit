---
name: task
description: Lệnh gốc chạy cả vòng một ticket với ít tin nhắn nhất — /task <KEY> làm bước 0 "kiểm tổng quát" (phân loại task, chọn bước nào chạy/bỏ/chỉnh, ghi Kế hoạch vào notes.md, chờ user gật 1 lần), rồi chạy liền task-intake → task-implement → task-ui-test / task-api-test → task-review → task-ship, chỉ dừng ở các điểm cần người. Dùng khi user gõ "/task PROJ-123", "làm tiếp task", "tiếp tục <KEY>".
---

# task

Đầu vào: `<KEY>` (+ ảnh / chat / collection user đưa kèm, nếu có).
**Luôn đọc `.claude/task-config.md` của dự án trước** (mẫu mã ticket, thư mục task, repo, nhánh gốc, lệnh build/lint/test,
script service). Không có file đó → chép mẫu `~/.claude/toolkit/project/.claude/task-config.md` vào dự án, điền phần biết được,
hỏi user đúng những ô còn trống.

## Bước 0 — Kiểm tổng quát (luôn chạy, chỉ 1 lần mỗi task)

0. **Tìm thư mục task ở máy TRƯỚC:** `find <thư mục task> -maxdepth 3 -type d -iname '*<số>*'` (user gõ `123` hay `PROJ-123` đều được).
   - Thấy đúng 1 thư mục → dùng nó.
   - Không thấy → có lệnh kéo ticket trong task-config → **tự chạy, không hỏi**; không có → tạo thư mục từ nội dung user dán.
     Ticket không tồn tại → in các thư mục gần giống và hỏi 1 câu.
1. Chạy `task-intake` (nếu `notes.md` chưa có).
2. Phân loại task, chọn bước — **không sửa file skill**; tinh chỉnh riêng cho task ghi vào `## Kế hoạch` của `notes.md`:

   | Dấu hiệu | Bước test chọn |
   | --- | --- |
   | Có màn hình đổi | `task-ui-test` |
   | Chỉ backend: API, seed, cron, webhook | `task-api-test` |
   | Cả hai | UI cho luồng người dùng, API cho phần UI không với tới |
   | Chỉ docs / config / câu hỏi | bỏ implement-test, chỉ ghi kết luận |
   | Cần hệ thống ngoài (VPN, bên thứ ba) | test tới ranh giới, phần còn lại `Blocked` |

   Bỏ `task-ship` nếu user chưa yêu cầu commit; ghi bước làm tay sau deploy dự kiến.
3. Ghi `notes.md`:
   ```markdown
   ## Kế hoạch (YYYY-MM-DD)
   - Loại task: … · Repo: … · Nhánh gốc: …
   - Chạy: intake ✓ · implement · ui-test | api-test · review · ship(chờ lệnh)
   - Bỏ / chỉnh: … (lý do)
   - Nút ghi dữ liệu được phép bấm khi test: …
   - Dự kiến Blocked: …
   ```
4. **Dừng 1 lần — trừ khi user đã bảo làm luôn**: chat ≤8 dòng = Kế hoạch + câu hỏi cần gửi người (nếu có).
   User gật / sửa → cập nhật Kế hoạch → chạy hết, không hỏi lại.
   **Không dừng** khi lời gọi đã cho phép làm hết ("làm luôn", "làm hết", nhiều KEY một lần, đang tiếp nối task trước):
   ghi Kế hoạch rồi chạy thẳng. Nhiều KEY → xong KEY trước mới sang KEY sau, cuối cùng báo một lần.
   File trong thư mục task (`notes.md`, `api-test.md`, `ui-test.md`, `manual-steps.md`, script truy vấn, mock, collection)
   **không cần xin phép tên file** — ghi thẳng, báo đường dẫn ở tin nhắn cuối.

## notes.md — một file, một khuôn (bắt buộc)

Khuôn: [notes-template.md](notes-template.md). Mọi skill `task-*` đọc/ghi **cùng khuôn này**:

- **Bắt đầu** một bước → dòng của bước trong bảng `✅ Tiến độ` = 🔄 Đang làm.
- **Kết thúc** → cập nhật đúng dòng đó (trạng thái, link kết quả, ngày), cập nhật `📍 Đang ở đâu`, thêm 1 dòng `📜 Nhật ký`.
  Bước 🟡/⛔ → thêm vào `Việc còn lại / bị chặn` (**xong gì · còn gì · chặn vì gì · cần ai · chạy lại khi nào**).
- Chỉ sửa mục của mình; không xoá nội dung cũ (câu hỏi đã trả lời giữ nguyên, thêm cột trả lời).
- Câu ngắn, mỗi ô 1 ý; chi tiết dài để ở file riêng (`ui-test.md`, `api-test.md`, `manual-steps.md`) và chỉ link.

`notes.md` có sẵn nhưng **chưa theo khuôn** → ở bước 0 dựng lại theo khuôn, điền Tiến độ từ nội dung cũ + `git log` + file kết quả,
chuyển nội dung cũ vào đúng mục (không mất chữ nào; phần không xếp được để cuối dưới `## Ghi chú cũ`).

**Bắt nhịp khi chạy lại:** chỉ đọc `📍 Đang ở đâu` + bảng `✅ Tiến độ` + `Việc còn lại` — không đọc lại cả notes, không chạy lại bước ✅.

## Chạy

- Làm bước đầu tiên chưa ✅/➖, nối thẳng bước sau theo Kế hoạch. **🟡 không chặn bước sau**: phần còn thiếu ghi rõ trong PR + handoff.
- Lần chạy lại: với mỗi 🟡/⛔ chỉ làm phần **còn lại** khi điều kiện chặn đã hết. Kết quả **thêm mục mới theo ngày** (không ghi đè).
  Code phải sửa thêm → quay lại `task-implement` cho phần đó, rồi review lại diff mới.
- Điều kiện chặn chưa hết → in 1 dòng `Blocked: …`, dừng.
- User dán câu trả lời → ghi vào `notes.md` trước (theo `task-intake`); lệch phương án mặc định → thêm việc, chạy lại phần bị ảnh hưởng.
- Câu hỏi chưa trả lời **không chặn** implement (làm theo phương án mặc định).

## Chỉ dừng khi

1. Bước 0 (duyệt Kế hoạch) — chỉ khi user chưa bảo làm luôn.
2. Có câu hỏi mới cần gửi người.
3. Nút ghi dữ liệu không có trong Kế hoạch.
4. Commit / push (`task-ship`).

Ngoài các điểm trên: không hỏi "có muốn…", không đề xuất việc thêm. Bật/tắt service local, bật mock, chạy lại test sau khi sửa code
(kể cả sửa do review) **không phải điểm dừng** — tự làm. Mỗi lần dừng: chat ≤5 dòng — đã xong gì, dừng vì gì, user cần làm gì, link `notes.md`.

---
name: task-intake
description: Nhận một ticket và chốt phạm vi trước khi code — kéo ticket (nếu dự án có lệnh), tóm tắt (muốn đổi gì / kỳ vọng / hiện tại), xác định repo + nhánh gốc, đọc code đúng chỗ để biết hiện trạng, liệt kê câu hỏi kèm phương án mặc định, ghi tất cả vào notes.md của thư mục task. Dùng khi user đưa mã/link ticket và bảo "check ticket", "nhận task", "/task".
---

# task-intake

Đầu vào: mã / link ticket + ảnh / chat kèm theo (nếu có). Đọc `.claude/task-config.md` của dự án trước.

## Quy trình

1. **Tìm thư mục task ở máy trước** (`find <thư mục task> -maxdepth 3 -type d -iname '*<số KEY>*'`).
   Có rồi → đọc mọi file trong đó (ảnh ticket, ảnh chat, `.md`, `.json`) — đó là đầu vào, không kéo lại.
   Không có → làm theo bước 0 của skill `task`.
2. **Xác định**: khách / tenant / sản phẩm bị ảnh hưởng, repo (bảng Repo trong task-config), **nhánh gốc thật**
   (kiểm `git merge-base` với các nhánh gốc, đừng mặc định `main`/`dev`). Đọc **1** file rules của repo đó.
3. **Tài liệu yêu cầu**: `rg -l <từ khoá ticket> docs/srs` (SRS, spec, câu trả lời Q&A đã chốt) → đọc đúng đoạn liên quan.
   SRS / Q&A đã chốt nói khác ticket → ghi vào Câu hỏi, trích nguyên văn + đường dẫn.
4. **Hiện trạng trong code**: `rg` đúng từ khoá của ticket (mã, tên field, tên màn) → đọc đoạn liên quan bằng `sed -n`.
   Không đọc cả file lớn. Logic nằm trong package → tìm cả trong `node_modules/<package>`.
5. **Câu hỏi**: chỉ hỏi cái code / ticket không trả lời được. Mỗi câu kèm **phương án mặc định** (làm theo nếu chưa có trả lời)
   + chi phí sửa nếu đoán sai. Cột Câu hỏi + Mặc định viết theo ngôn ngữ trong task-config (copy gửi người được ngay).
6. **Ghi `notes.md`** trong thư mục task theo khuôn `~/.claude/skills/task/notes-template.md` (không hỏi lại):
   Tóm tắt, bảng Câu hỏi (có cột "Mặc định nếu chưa trả lời"), dòng `1 · Nhận task` = ✅, `📍 Đang ở đâu`, 1 dòng Nhật ký.
7. **Trả lời chat** ≤6 dòng: link `notes.md` + tin nhắn hỏi người (nếu có), ≤8 dòng, 1–3 câu.

## Khi user dán câu trả lời (ảnh / chat)
Ghi ngay vào đúng dòng của bảng Câu hỏi: cột Trả lời = ngày giờ · người · nguyên văn, Trạng thái ⏳ → ✅.
So với phương án mặc định: khớp → "khớp mặc định, không sửa"; lệch → thêm vào `Việc còn lại`, đổi dòng Code về 🟡. Thêm 1 dòng Nhật ký.

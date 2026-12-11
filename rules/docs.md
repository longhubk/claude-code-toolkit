# Tài liệu

- Tài liệu AI sinh ra nằm trong `docs/` của workspace, **không** rải vào repo code.
  Task → `docs/tasks/`, tài liệu yêu cầu của khách (SRS, spec, Q&A) → `docs/srs/` (chỉ đọc, không đổi tên), nghiên cứu → `docs/research/`,
  bàn giao → `docs/handoffs/`, bug → `docs/qa/`, quyết định kỹ thuật → ADR trong `docs/decisions/` (thư mục chưa có thì tạo khi cần).
- Mẫu: `docs/templates/<file>` của dự án nếu có, không thì `~/.claude/toolkit/templates/` (`adr.md`, `bug-report.md`, `dev-to-qa-handoff.md`).
- Tên file / thư mục AI tạo: `YYYY-MM-DD-<mô tả>` (file trong thư mục đã có ngày thì thôi). Không đổi tên file người khác đưa;
  đổi tên file đã có → sửa hết chỗ trỏ tới nó.
- **Mọi kết luận phải được ghi lại** (câu trả lời của người khác, quyết định, kết luận điều tra): đề xuất chỗ ghi + chờ gật.
  Trả lời cho câu hỏi đang treo → ghi vào đúng file đã hỏi, mục mới theo ngày, không xoá nội dung cũ.
  User gửi ảnh / tin nhắn chứa câu trả lời → ghi ngay trong lượt (ngày giờ + người + nguyên văn + kết luận), báo đã ghi ở đâu.
- Gói bàn giao nhiều ticket: với mọi KEY có `manual-steps.md` thì phải chép vào gói và liệt kê trong README của gói.

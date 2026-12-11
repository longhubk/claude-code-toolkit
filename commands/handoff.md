---
description: Sinh file bàn giao Dev → QA cho task
---
Task: $ARGUMENTS

1. Lấy diff thật: `rtk git diff` trong repo liên quan. Lấy branch + commit thật.
2. Chạy test/lint của repo đó và ghi **kết quả thật** (fail thì ghi fail kèm output).
3. Tạo `docs/handoffs/<ID>-handoff.md` theo mẫu `dev-to-qa-handoff.md` (dự án có `docs/templates/<file>` thì dùng bản đó, không thì `~/.claude/toolkit/templates/<file>`).
4. **Không** ghi credential — chỉ ghi "xin tài khoản test qua <người phụ trách trong task-config>".
5. Trả lời: link file + 1 dòng nêu vùng dễ regression nhất.
6. Gói nhiều ticket (chuỗi PR): chép `manual-steps.md` của **mọi** KEY (`ls docs/tasks/*/<KEY>/manual-steps.md`), liệt kê từng file trong README của gói (luật tài liệu).

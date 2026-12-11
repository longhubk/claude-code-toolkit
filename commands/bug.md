---
description: Sinh bug report tái hiện được
---
Bug: $ARGUMENTS

Tạo `docs/qa/BUG-<ID>-<slug>.md` theo mẫu `bug-report.md` (dự án có `docs/templates/<file>` thì dùng bản đó, không thì `~/.claude/toolkit/templates/<file>`).
Bắt buộc có: URL/environment, build/commit, browser/device, timestamp + timezone, các bước đánh số, expected vs actual, ảnh hưởng nghiệp vụ.
Evidence phải redact. **Không** đưa dữ liệu khách hàng thật, secret, hay log production vào file.
Phân biệt rõ: Severity = mức ảnh hưởng, Priority = thứ tự xử lý. Cả hai đều ghi "cần task owner xác nhận".

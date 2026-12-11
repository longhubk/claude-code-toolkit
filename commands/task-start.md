---
description: Khởi tạo task record + xác định scope trước khi code
---
Task: $ARGUMENTS

Làm đúng 4 bước, không code:
1. Xác định repo liên quan (bảng Repo trong `.claude/task-config.md` hoặc `CLAUDE.md` dự án) và **chỉ đọc 1 rules file của repo đó**.
2. Nêu 3 câu cần chốt: client/tenant nào? requirement & acceptance ở đâu? ai review?
3. Tạo `docs/tasks/<ID>-<slug>.md` từ `docs/templates/task-record.md`, điền những gì đã biết, phần chưa biết ghi `TODO: hỏi <ai>`.
4. Trả lời: file đã tạo (link) + đúng 3 câu hỏi cần chốt. Không quá 60 từ.

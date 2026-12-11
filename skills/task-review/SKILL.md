---
name: task-review
description: Review diff của một task trước khi ship — chạy /code-review và /simplify trên diff so với nhánh gốc, cộng checklist chung (phạm vi, file dùng chung, comment, test, lint đúng CI cả repo) và checklist riêng của dự án trong task-config. Dùng sau task-implement / task-ui-test, hoặc khi user bảo "review code task".
---

# task-review

Đầu vào: repo + nhánh của task (ghi trong `notes.md`), nhánh gốc, `.claude/task-config.md`.

## Quy trình

1. Diff thật: `git diff origin/<gốc>...HEAD --stat` rồi đọc từng hunk.
2. Skill `code-review` (mức `medium`, target = nhánh hiện tại) → lỗi đúng / sai.
3. Skill `simplify` → code thừa, trùng, khó hiểu; **chỉ áp dụng** sửa nằm trong phạm vi task.
4. Checklist (đánh dấu từng dòng):
   - [ ] Mọi thay đổi nằm trong phạm vi `notes.md`; không "tiện tay dọn".
   - [ ] File dùng chung: rẽ nhánh theo điều kiện, mặc định giữ hành vi cũ.
   - [ ] Comment chỉ giải thích "vì sao", không thuật lại code; không comment cũ sai sự thật.
   - [ ] Test mới kiểm đúng hành vi mới (không chỉ "không lỗi").
   - [ ] Lint đúng phiên bản CI, **nguyên văn lệnh CI trên cả repo**: 0 file; build pass; test fail == nhánh gốc.
   - [ ] Mọi dòng của mục "Review — checklist riêng" trong task-config.
5. Sửa xong → chạy lại bước 5 của `task-implement` (build, lint, test).
   **Sửa đụng vào hành vi đã test bằng API / UI → tự chạy lại test đó ngay, không hỏi:** tự bật service (script trong task-config),
   bật mock, chạy lại kịch bản bị ảnh hưởng trên dữ liệu chưa dùng, ghi mục mới theo ngày vào `api-test.md` / `ui-test.md`, tắt service.
6. Ghi `notes.md`: dòng `4 · Review` (số lỗi đã sửa / bỏ qua kèm lý do), `📍 Đang ở đâu`, 1 dòng Nhật ký.
7. Chat ≤5 dòng.

---
name: task-ship
description: Đóng gói một task đã review — rebase lên nhánh gốc mới nhất, build + lint + test lại, commit, push, soạn mô tả PR, gọi handoff cho QA, kèm manual-steps.md. CHỈ chạy khi user bảo rõ "commit", "push", "tạo PR", "ship". Dừng hỏi trước commit và trước push.
---

# task-ship

Đọc `.claude/task-config.md` (lệnh build / lint / test, format commit, ngôn ngữ PR).

## Quy trình

1. `git fetch origin +refs/heads/<gốc>:refs/remotes/origin/<gốc>`; nhánh chưa nằm trên đầu nhánh gốc → `git rebase origin/<gốc>`
   → chạy lại bước 5 của `task-implement`.
2. `git status`: không có `.env*`, `.npmrc`, `.yarnrc`, `secrets/`, file rác (`*.bak`, dump network / log). Chỉ `git add` đúng file của task.
   - **Chặn nếu lint CI chưa sạch trên cả repo:** trên **từng** nhánh sẽ push, chạy nguyên văn lệnh lint của CI cho cả repo → in số file.
     Khác 0 → không commit / push, xử lý theo luật CI. Chuỗi PR nối tiếp: kiểm **mọi** nhánh trong chuỗi.
     Phải sửa một commit đã nằm dưới commit khác → **dựng lại chuỗi** (nhánh cũ `-old`, commit sửa ngay sau commit lỗi, push đè có hỏi).
     Cấm cherry-pick vá lên đầu từng nhánh.
   - **Chặn nếu thiếu `manual-steps.md`:** mỗi biến môi trường mới trong diff (kể cả các commit chồng nhau) phải có dòng trong
     `manual-steps.md`. Thiếu → viết bổ sung trước.
3. **Hỏi 1 lần**: in danh sách file + message commit dự kiến (format trong task-config, kèm dòng attribution) → chờ gật → commit.
4. **Hỏi 1 lần**: push lên `origin <nhánh>` (không bao giờ push nhánh gốc).
5. Mô tả PR → `<thư mục task>/pr.md`, ngôn ngữ theo task-config (`manual-steps.md`, `api-test.md` cũng vậy — chưa đúng thì dịch trước).
   **Không link ảnh** — mô tả bằng chữ. Nội dung: tóm tắt, file đã đổi, test / lint thật, nhánh gốc + commit, link `ui-test.md`,
   **bước làm tay sau deploy** (từ `manual-steps.md`). Không có `gh` → user tự tạo PR, dán nội dung `pr.md`.
6. Gọi lệnh `/handoff` (QA) với kết quả thật.
7. `notes.md`: dòng `5 · Ship` (commit, nhánh đã push, link `pr.md`), `📍 Đang ở đâu`, 1 dòng Nhật ký.
   Còn 🟡/⛔ ở bước Test → ghi rõ trong PR. Chat ≤4 dòng + link `pr.md`.

---
name: ci-lint-ship
description: Kiểm lint / format đúng như CI trước khi commit hoặc push (nguyên văn lệnh trong workflow, cả repo, đúng phiên bản, trên base mới nhất, mọi nhánh trong chuỗi PR), và sửa một commit nằm giữa chuỗi PR đã push bằng cách dựng lại chuỗi. Dùng trước mọi commit / push, khi CI lint / Prettier trượt, hoặc khi phải sửa commit đã có commit khác chồng lên.
---

# ci-lint-ship

## Lint đúng CI (bắt buộc trước commit / push)
1. `git fetch origin <nhánh gốc>`; nhánh chưa nằm trên đầu nhánh gốc → rebase, build + test lại.
2. Đọc `.github/workflows/*.yml` (hoặc CI tương ứng) của **nhánh gốc** (và nhánh dev nếu PR sẽ đi qua đó). Chạy **nguyên văn** lệnh lint / format,
   **cả repo**, **đúng phiên bản** (vd Prettier lấy version trong lockfile: `npx --yes prettier@<ver> --list-different <glob của CI>`) → phải **0**.
   **Cấm chỉ chạy trên file mình sửa** — CI chạy cả repo, nhánh gốc có thể đang hỏng sẵn (lỗi gốc: 4 PR trượt cùng lúc vì chỉ kiểm file đã sửa).
3. Chuỗi PR nối tiếp: chạy trên **từng** nhánh sẽ push.
4. Có lỗi ở file không phải của mình → chạy cùng lệnh trên `origin/<gốc>` bằng worktree riêng để chứng minh có sẵn:
   - nhánh gốc đã sửa → rebase lấy bản sửa;
   - nhánh gốc **vẫn hỏng** → commit riêng chỉ đổi định dạng, đặt **ngay trên nhánh gốc** (đầu chuỗi), chạy lại = 0, **báo user trước khi push**.
5. Báo cáo: commit gốc đang dựa + nguyên văn lệnh lint + số file.

## Sửa commit giữa chuỗi PR đã push — dựng lại chuỗi, không vá lên đầu
1. Đổi tên mọi nhánh cũ của chuỗi thành `<tên>-old` (`git branch -m`), giữ làm bản lưu, chỉ ở local. Không xoá.
2. Dựng lại từ commit gốc cũ, cherry-pick lại từng commit theo thứ tự, **commit sửa đặt ngay sau commit gây lỗi**
   (lỗi ở nhánh gốc → commit sửa là commit đầu tiên). Mỗi nhánh mới mang đúng tên cũ, trỏ vào commit cuối của ticket đó.
3. Kiểm: `git diff <nhánh> <nhánh>-old` chỉ khác đúng phần sửa; lint CI cả repo trên **từng** nhánh = 0; đổi code thì test lại.
4. Push đè `git push --force-with-lease origin <các nhánh>` — **luôn hỏi user trước**, liệt kê nhánh + commit cũ → mới.
5. Cấm cherry-pick cùng một commit sửa lên đầu từng nhánh.

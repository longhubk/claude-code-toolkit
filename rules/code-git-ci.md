# Code, git, CI

- **Đọc rules của repo trước khi sửa dòng đầu tiên.** Code giống code xung quanh (đặt tên, comment, idiom).
- Code dùng chung nhiều khách / sản phẩm: thêm hành vi mới thì **rẽ nhánh theo điều kiện**, mặc định giữ hành vi cũ, không "tiện tay dọn".
  Báo cáo có dòng: "File dùng chung đã đụng: X — <cái cũ> không đổi vì <lý do>".
- Không đổi package manager / lockfile, không tự upgrade dependency, không thêm test framework.
- Branch mới, không commit thẳng nhánh gốc. **Chỉ commit / push khi user yêu cầu.** Kiểm `git status` không có file mật.
- **Trước mọi commit / push: lint đúng nguyên văn lệnh CI, cả repo, trên base mới nhất = 0** — làm theo skill `ci-lint-ship`.
  Sửa commit giữa chuỗi PR đã push → dựng lại chuỗi theo skill đó, không vá lên đầu.
- Kết thúc task: file thay đổi, lệnh test + kết quả thật (fail thì nói fail), phần chưa test.

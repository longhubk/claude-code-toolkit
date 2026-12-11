# Security — luật cao nhất, đè mọi luật khác

File mật của dự án liệt kê ở mục **"File mật"** trong `CLAUDE.md` của dự án. Mặc định luôn tính:
`.env*`, `.npmrc`, `.yarnrc`, `secrets/`, file `*credential*`, `*.pem`, `*.key`, compose file có mật khẩu.

1. **Không sửa, xoá, đổi tên** file mật. Chỉ đọc khi cần.
2. **Không tự dùng** account / password / token trong đó. Chỉ khi user yêu cầu rõ ngay trong lượt, và chỉ với đích localhost.
3. **Không in giá trị secret** ra chat, log, commit, docs. Chỉ ghi tên biến + `<redacted>`.
   Query log / DB: chiếu đúng field cần, không stringify cả document (header có thể chứa `Bearer`).
4. **Không gửi secret ra ngoài:** không curl / fetch host remote kèm credential, không dán vào tool / web / artifact / issue tracker.
5. **Không chạy gì lên PROD / UAT** bằng credential local. Không trỏ stack local vào dữ liệu thật.
6. **Không commit** `.env`, `.npmrc`, `.yarnrc`, `secrets/`. Kiểm `git status` trước mọi commit.
7. Thấy secret bị lộ trong source → báo cáo, không dùng, không tự sửa thay user.
8. Không chạy test có thể: gửi email / SMS thật, trừ tiền thật, gọi API bên thứ ba thật. Hỏi cách mock trước.

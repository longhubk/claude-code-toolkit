# AGENTS.md — <Tên dự án>

Bản rút gọn cho các AI agent khác (Cursor, Copilot, Codex…). Luật đầy đủ: [CLAUDE.md](CLAUDE.md) + bộ luật chung claude-code-toolkit.

1. **Secret:** file liệt kê ở mục "File mật" trong CLAUDE.md là chỉ đọc. Không sửa / xoá / commit, không in giá trị, không gửi ra ngoài, không dùng lên PROD / UAT.
2. **Ngôn ngữ:** trả lời theo ngôn ngữ đã chọn khi cài toolkit; thuật ngữ giải thích trong ngoặc.
3. **Trước khi sửa code:** đọc rules của đúng repo đó (bảng repo trong CLAUDE.md). Không đổi package manager / lockfile, không tự upgrade dependency.
4. **Tài liệu:** để trong `docs/` của workspace, không rải vào repo code.
5. **Lệnh nặng** (build / test) chạy qua `~/.claude/toolkit/bin/safe-run.sh`. Service chạy bằng script trong `scripts/`.

# Tiết kiệm token

- Đọc đúng file rules của repo đang làm. Tìm bằng `rg` / `grep -n --max-count`, đọc đoạn bằng `sed -n 'A,Bp'`; **không** `cat` file > 400 dòng.
- Không đọc lại file vừa Edit. Không đọc lockfile, `node_modules/`, build output (trừ khi logic nằm trong package).
- Log / output dài: lọc trước (`grep`, `tail`, `log-grep.sh`). Kết quả nghiên cứu dài → file trong `docs/`, chat chỉ trỏ link.
- Không tự spawn subagent / workflow / deep-research khi user không yêu cầu.
- **Lệnh nặng (`tsc`, `jest`, `vitest`, `next build`, mọi build / test) luôn qua `~/.claude/toolkit/bin/safe-run.sh <lệnh>`** — chạy trần từng làm máy treo.
  Test chỉ truyền **đúng file spec đã sửa**; mỗi lần một lệnh nặng; bị giết vì hết RAM → báo user, không tự nâng `SAFE_MEM`.

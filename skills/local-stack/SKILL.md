---
name: local-stack
description: Bật / tắt / restart service dev local (API, web, admin…) bằng cách gõ vào terminal VSCode của user qua xdotool, và debug khi stack local không lên (reload mãi, trắng trang, login lỗi, chậm). Dùng mỗi khi cần chạy, khởi động lại, kiểm hay sửa service local — không bắt user làm tay, không chạy nền.
---

# local-stack

Script: `UI=~/.claude/toolkit/bin/ui.sh`, `LG=~/.claude/toolkit/bin/log-grep.sh`. Script service + port + bẫy riêng: `.claude/task-config.md` của dự án.

## Bật / tắt / restart (AI tự làm, không bắt user gõ)

1. Kiểm port: `ss -ltnp | grep -E ':(<port>)\b'`; có tiến trình → `readlink /proc/<pid>/cwd` + nhánh của nó. **Không bật bản thứ hai** khi port đã có người dùng.
2. Tìm cửa sổ VSCode: `UI_WIN='^<tiền tố tiêu đề>'` — tiêu đề đổi theo tab đang mở, nên dùng **tiền tố**, không khớp nguyên chuỗi.
3. **Kiểm focus trước khi gõ:** terminal đang được chọn (thanh trạng thái không hiện "Ln …, Col …" của editor). User đang thao tác cùng lúc → dừng, đừng gõ — chữ có thể rơi vào file đang mở.
4. Click vào terminal → `$UI key ctrl+c` → chờ port trống → `$UI type '<đúng script trong task-config>'` → `$UI key Return` → kiểm port / HTTP.
5. `ctrl+c` qua xdotool có lúc không tới tiến trình → `kill -INT <pid>` (giống ctrl+c), chờ dấu nhắc `$` rồi mới gõ.
   Gõ mà chữ không hiện → kiểm màn hình khoá (`gdbus call --session --dest org.gnome.ScreenSaver --object-path /org/gnome/ScreenSaver --method org.gnome.ScreenSaver.GetActive`).
6. **Lần bật đầu hay treo:** chờ tối đa 90 s cho 1 API bất kỳ trả HTTP; không được → ctrl+c, chờ cổng trống, gõ lại đúng lệnh cũ. Hai lần vẫn không lên mới đọc log tìm lỗi.
7. Chỉ chạy nền khi không gõ được vào terminal (vd màn hình khoá) và **chỉ để test**, tắt ngay trong lượt.

## Bẫy xdotool đã gặp
- **Nhiều màn hình:** `mousemove --window` có lúc thả chuột vào chỗ không có cửa sổ (`getmouselocation` báo `window:0`) → click / gõ mất. `ui.sh` tính toạ độ tuyệt đối từ vị trí cửa sổ.
- **Bộ gõ tiếng Việt (ibus Bamboo…) đổi chữ** xdotool gõ ("test" → "tét"): `ui.sh type` tạm chuyển sang `xkb:us::eng` rồi trả lại.

## Debug "chạy không lên"
1. Chạy script doctor của dự án nếu có (task-config). **Đọc log trước khi đoán**: `$LG <service> --since HH:MM` — tìm `responseTime` lớn, status ≥ 500. Con số tròn (30 s) = retry / timeout.
2. Không `pkill -f` chung chung — có thể giết tiến trình của user. Kill đúng pid.
3. Sửa xong một lớp → **đo lại cả chuỗi** (vd key → OTP → login → menu), không báo "xong" khi mới qua một lớp.
4. Service chạy từ bản build: sửa source xong build lại, kiểm timestamp file build mới hơn lần sửa.
5. DB local là dump của môi trường khác → key / OTP / mật khẩu / menu có thể không khớp code local: kiểm DB trước khi sửa code.

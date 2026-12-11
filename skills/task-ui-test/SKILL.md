---
name: task-ui-test
description: Test một task trên UI THẬT (Chrome có cửa sổ của user, X11) cho web app local — in kế hoạch màn hình, chạy service bằng script của dự án, khám môi trường, thao tác bằng ui-pw.mjs (Playwright, chọn theo tên nút) và fallback ui.sh (xdotool, toạ độ), lọc log bằng log-grep.sh, đối chiếu DB, ghi ui-test.md + manual-steps.md vào thư mục task. Dùng sau task-implement, hoặc khi user bảo "test UI", "chạy thử trên màn hình", "chỉ đường trên admin". Không dùng trình duyệt headless.
---

# task-ui-test

Đầu vào: mã task. Thư mục task đã có `notes.md`. Đọc `.claude/task-config.md` (mục Service local, DB local, UI test).
Script: `PW="node ~/.claude/toolkit/bin/ui-pw.mjs"`, `UI=~/.claude/toolkit/bin/ui.sh`, `LG=~/.claude/toolkit/bin/log-grep.sh`.

## Luật cứng

- **Chỉ thao tác trên cửa sổ Chrome thật** (profile `~/.config/google-chrome-uipw`, cổng 9222). Đường chính `ui-pw.mjs`,
  fallback `ui.sh` theo mã thoát (bước 3). Không headless.
- **Mọi chỉ dẫn UI phải dựa trên thứ vừa thấy** — dòng `snap` hoặc ảnh vừa chụp. Chưa thấy thì ghi `(chưa kiểm)`.
- **Lệnh chạy service chỉ lấy từ script của dự án** (bảng trong task-config). Không gõ lệnh thô.
- **Không đọc mò.** Không thấy thứ cần tìm sau 1 lần chụp → kiểm DB / code đúng chỗ rồi mới bấm tiếp. Không cuộn / bấm lung tung để "thử".
- **Nút ghi dữ liệu** (Save, Seed, Submit, Confirm, Delete, bật công tắc): chỉ bấm nếu nằm trong danh sách "được phép bấm" đã gật ở bước 1.
  Ngoài danh sách → dừng, hỏi 1 câu.
- Bước gọi ra ngoài (API bên thứ ba, email, SMS, payment thật) → `CHẶN: <lý do>`, đi tiếp bước khác.
- Báo user **đừng đụng chuột** trước khi bắt đầu thao tác.

## Quy trình

### 1. Kế hoạch (1 tin nhắn duy nhất trước khi làm)
≤10 dòng: các màn sẽ đi, kỳ vọng mỗi màn, danh sách **nút ghi dữ liệu xin phép bấm trước**, bước nào sẽ bị chặn.
Chờ user gật 1 lần, sau đó chạy hết không hỏi lại.

### 2. Service + khám môi trường
- Kiểm cái gì đang chạy: `ss -ltnp | grep -E ':(<các port trong task-config>)\b'`, cwd + nhánh của tiến trình
  (`readlink /proc/<pid>/cwd`). **Không bật bản thứ hai** khi port đã có người dùng.
- Thiếu service → tự bật đúng script trong task-config (gõ vào terminal VSCode của user qua xdotool — luật chạy service local).
- Service chạy từ bản build → sửa source phải build lại; kiểm bản build mới (chuỗi mới có trong file build, giờ khởi động > giờ file build).
- **Lần bật đầu bị treo:** chờ tối đa **90 s** cho 1 API bất kỳ trả HTTP. Không được → tự `ctrl+c` (hoặc `kill -INT <pid>`),
  chờ cổng trống, gõ lại đúng lệnh cũ. Hai lần vẫn không lên mới đọc log tìm lỗi.
- Kiểm các "bẫy khởi động đã gặp" ghi trong task-config trước khi mở trình duyệt.

### 3. Thao tác UI

**3a. Đường chính — Playwright (`ui-pw.mjs`).** Cú pháp target + mã thoát: đầu file script. Không cần đọc ảnh để lấy toạ độ → rẻ token.
```bash
S=<thư mục task>/ui-test                            # ảnh bằng chứng, 1 thư mục phẳng
$PW start                                          # mở Chrome profile uipw + cổng 9222 (đã chạy thì bỏ qua)
$PW open http://localhost:<port>/...
$PW snap --grep <từ>                               # liệt kê nút/ô dạng button:Save, tab:Settings
$PW click 'button:Save' --expect 'text~Saved'      # tự chờ mạng yên + chờ kết quả; in lỗi HTTP/console nếu có
$PW click 'button:Edit' --in 'row~INV-002'         # trùng tên → thu hẹp bằng --in (ưu tiên) hoặc @N
$PW fill 'textbox:Email' 'a@b.c' ; $PW check 'switch:Enable' on ; $PW read 'css:table' --max 600
$PW shot $S/row14-list-breadcrumb-2-after-local.png
```
- **Kiểm kết quả bằng `--expect` / `read`, không bằng ảnh.** Chỉ chụp khi cần ảnh bằng chứng.
- `snap` dài → thu hẹp bằng `--in 'dialog:'`, `--grep`; không tăng `--max` vô cớ.
- **Luật fallback theo mã thoát** (không theo cảm giác):
  - `0` OK. `2` sai cú pháp → sửa lệnh. `4` trùng → thêm `--in` / `@N`.
  - `3 EXPECT` = app không ra kết quả chờ → **KẾT QUẢ TEST**, chụp bằng chứng, ghi FAIL. **Cấm fallback** (sẽ che bug).
  - `10` mất kết nối, `11` không thấy (sau 1 lần `snap`), `12` bị che / disabled, `13` đọc lại không khớp → **fallback 3b** cho đúng bước đó.
- **Trước khi fallback một bước có nút ghi dữ liệu:** kiểm DB / màn hình xem lần trước đã ghi chưa. Đã ghi → không bấm lại.
- **Mỗi lần fallback ghi 1 dòng** vào `ui-test.md`, mục `Fallback`: bước, lệnh, dòng `ERR..`, kết quả sau fallback.

**3b. Fallback — xdotool (`ui.sh`)**, cùng cửa sổ Chrome uipw (`UI_WIN=<tiêu đề tab>`, dòng lỗi của ui-pw in sẵn):
```bash
D=$SCRATCH/ui-draft                                # ảnh nháp lấy toạ độ, không lưu lại
$UI shot $D/tmp.png                                # chụp nháp -> Read ảnh -> lấy toạ độ
$UI click X Y ; $UI scroll X Y 6 ; $UI key Escape
```
- Sau mỗi click: chờ 2–8 s rồi chụp lại. Ảnh còn spinner → chờ, chụp lại. Xong bước lỗi → quay lại 3a.

**Ảnh bằng chứng** (bắt buộc): mỗi bước quan trọng 1 ảnh — vào được màn cần test, mở được nút / menu cần bấm, **trước và sau** mỗi nút
ghi dữ liệu, mỗi kết quả kỳ vọng (PASS / FAIL), mỗi chỗ bị CHẶN.
**Tên ảnh — tiếng Anh, theo cặp before / after** (để đính kèm PR, người xem biết ngay ảnh nào trước, nào sau):
- `row<NN>-<case>-1-before-<env>.png` ↔ `row<NN>-<case>-2-after-<env>.png` (`NN` = số dòng trên ticket / sheet, 2 chữ số; `<env>` = `uat` | `local`).
  Thêm ảnh cùng phía → hậu tố: `row02-role-name-1-before-uat-policy-page.png`.
- Bước làm tay: `row<NN>-manual-<env>-step-NN-<verb>-<object>.png`. Không gắn dòng nào: `ref-<mô tả>.png`.
- Chưa có cặp → ghi rõ trong `ui-test.md`, không đặt tên giả. Chữ thường, nối `-`. Ảnh nháp chỉ để trong `$D`.

### 4. Kiểm log + DB (không đọc cả file log)
- `$LG <service> --since HH:MM -k <từ khoá của task>` — chỉ đọc bản tóm tắt.
- DB: theo cách query trong task-config, URI lấy bằng biến shell, **không in ra**. Chỉ query `count` / vài field cần chứng minh.
- Đo thời gian bằng `updatedAt` min / max nếu log không có.

### 5. Ghi kết quả — `<thư mục task>/ui-test.md`
Mỗi lần chạy thêm 1 mục theo ngày giờ (không xoá mục cũ):
- môi trường (nhánh + commit từng repo, DB), bảng `Step | Làm gì (đường đi UI) | Kỳ vọng | PASS/FAIL/CHẶN | Ảnh`, số liệu log / DB, việc còn lại.
  Người khác đọc bảng + ảnh phải làm lại được y hệt.
- **Bắt buộc mục `Cách dựng lại`:** danh sách đánh số mọi tiến trình đã bật để test, **đúng thứ tự** — lệnh / script thật + port + biến môi trường đè
  + dấu hiệu đã lên. File phục vụ test (proxy / mock / data) → tạo trong thư mục task (`ui-test/`), không ở scratchpad / `/tmp`.

### 6. Bước làm tay sau deploy — `<thư mục task>/manual-steps.md`
Ghi mọi thao tác **không đi theo code khi deploy** (bấm seed, bật setting, sửa data, migrate) theo đường đi UI đã kiểm ở bước 3. Không có → `None`.
- Ngôn ngữ theo task-config. Nhãn UI giữ nguyên chữ trên màn + nghĩa trong ngoặc nếu khác ngôn ngữ.
- **Không link / nhúng ảnh:** mô tả bằng chữ đủ để người chưa từng mở màn đó làm theo — mỗi bước một hành động, nút nằm ở đâu, cạnh nút nào, bấm xong thấy gì.
- **Bước nào có bấm Lưu → phải chạy thử trên local trước khi tạo PR:** chụp trước / sau, kiểm DB xem đã lưu thật
  (đóng hộp thoại chưa chắc là đã lưu). Trên UAT chỉ xem đường đi, không bấm lưu.
- Chưa chạy thử được → ghi `(chưa kiểm — lý do)`, báo user; task chưa sẵn sàng tạo PR.

### 7. Cập nhật `notes.md`
Dòng `3 · Test` (✅ / 🟡 / ⛔ + link `ui-test.md`), mỗi bước chưa test được → 1 dòng `Việc còn lại / bị chặn`, `📍 Đang ở đâu`, 1 dòng Nhật ký.
Lần chạy lại chỉ test các dòng trong `Việc còn lại`.

### 8. Trả lời chat
≤5 dòng: PASS / FAIL / CHẶN tổng, link `ui-test.md`, việc cần user làm (nếu có).

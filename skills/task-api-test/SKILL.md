---
name: task-api-test
description: Test một task backend bằng API khi không test được trên UI — dựng Postman collection cho task bằng cách CHỈNH collection có sẵn (user đưa, task trước, hoặc mẫu của module), chạy vào API local bằng postman-run.mjs, đối chiếu log + DB, ghi api-test.md + collection vào thư mục task. Dùng khi kế hoạch của skill task chọn "API test", hoặc user bảo "test bằng postman/API".
---

# task-api-test

Đầu vào: `notes.md` của task (endpoint / hành vi cần chứng minh), collection user đưa (nếu có), mục "API test" trong `.claude/task-config.md`.

## Luật cứng

- **Không viết collection từ đầu.** Lấy nguồn theo thứ tự trong task-config (thường: user đưa → task trước cùng chủ đề
  `ls <thư mục task>/*/*/api-test/*.postman_collection.json` → mẫu của module). Copy file → chỉ sửa / thêm / bỏ đúng request cần.
  Giữ tên biến, auth, cấu trúc folder.
- Collection gọi **API thật của bên thứ ba** chỉ để đọc shape payload, **không chạy**.
- Chỉ gọi API **local** (`postman-run.mjs` tự chặn host khác). Request gây gọi ra ngoài (bên thứ ba, email, SMS, payment) → bỏ khỏi lượt chạy,
  ghi `CHẶN: <lý do>`.
- Key / secret lấy từ DB / env local vào biến shell `PM_USER` / `PM_PASS` / `PM_TOKEN`, **không in**, không ghi vào collection.

## Quy trình

1. Kế hoạch (nằm trong kế hoạch chung của skill `task`): request nào, kỳ vọng status / field nào.
2. Collection của task → `<thư mục task>/api-test/<KEY>.postman_collection.json`.
3. Service: chạy bằng script trong task-config (xem `task-ui-test` §2 cách khám môi trường).
4. Chạy:
   ```bash
   export PM_USER PM_PASS   # lấy theo cách ghi trong task-config, không in ra
   node ~/.claude/toolkit/bin/postman-run.mjs <collection> --var base_url=<base_url trong task-config> \
     [--only "Folder / Tên"] --out <thư mục task>/api-test/$(date +%F).md
   ```
   Request sau cần id của request trước → `--var <biến>=<id>` hoặc `{{last_id}}`.
5. Đối chiếu: `~/.claude/toolkit/bin/log-grep.sh <service> --since HH:MM -k <từ khoá>` + query DB `count` / field.
6. Ghi `api-test.md` (thêm mục theo ngày): môi trường, bảng kết quả (từ `--out`), số liệu log / DB, PASS / FAIL / CHẶN, việc còn lại.
   Thao tác tay sau deploy → `manual-steps.md`. Ngôn ngữ theo task-config. Không nhúng ảnh; giữ tên request, field, giá trị đúng như thật.
7. `notes.md`: dòng `3 · Test` + link `api-test.md`, request chưa chạy được → `Việc còn lại / bị chặn`, `📍 Đang ở đâu`, 1 dòng Nhật ký.
8. Chat ≤5 dòng + link `api-test.md`.

---
name: investigate
description: Điều tra một hành vi API / UI / dữ liệu bằng sự thật thay vì đoán — xin request thật (cURL, token test), tự gọi lại endpoint local, truy hết luồng hàm, đọc biến môi trường của tiến trình đang chạy, query DB / log không làm lộ token. Dùng khi user hỏi "tại sao…", báo bug khó hiểu, hoặc khi kết luận về hành vi hệ thống.
---

# investigate

## Thứ tự bắt buộc
1. **Xin request thật ngay từ đầu** — URL đầy đủ, cookie / token, response ("Copy as cURL" trong DevTools). Đừng chờ sai 3 lần mới hỏi.
2. **Tự gọi lại endpoint** (chỉ localhost) bằng token đó để thấy payload thật, thay vì suy từ document trong DB.
3. **Truy luồng hàm đầy đủ**: controller → service → util. Đọc **hết** các nhánh rẽ (feature gate, scope, role, populate, `if (...) return` đầu hàm),
   không đọc một đoạn rồi kết luận. Cùng một mẫu lặp ở N file → kiểm đủ N file.
4. **Cờ môi trường đọc ở tiến trình đang chạy:** `tr '\0' '\n' < /proc/<pid>/environ | grep -E '^(TÊN_CỜ)='` — chỉ in tên + giá trị không mật.
5. Logic nằm trong package bên thứ ba / private → đọc thẳng trong `node_modules/`.
6. Kết luận kèm bằng chứng: request / response, dòng log, kết quả query.

## Đọc log / DB không làm lộ token
- Viết **projection** trước khi chạy: chỉ lấy `action`, `status`, `error_message`, đúng đường dẫn trong payload cần xem.
- **Không** `JSON.stringify(doc)` cả document rồi regex — header có `Authorization: Bearer …`.
  Cần tìm trong cả document → xoá `headers` trước (`delete d.request_payload.headers`), và không in toàn bộ khi regex không khớp.
- Lỡ in token → báo user ngay (token nào, sống bao lâu), không dùng nó.

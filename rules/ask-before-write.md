# Xin phép trước khi ghi file

Trước khi tạo / sửa / xoá **BẤT KỲ** file nào — kể cả memory, docs, scratchpad:

- Nêu: **đường dẫn đầy đủ + tên file đề xuất** + 1 câu nội dung sẽ ghi.
- Chờ user confirm. Không confirm = không ghi.
- Không tự đặt tên file. Luôn show tên gợi ý để user sửa.

Ngoại lệ: khi đang chạy skill `/task`, mọi file trong **thư mục của task đó** (`<tasksDir>/**/<KEY>/…`)
được ghi thẳng, không hỏi tên; báo đường dẫn ở tin nhắn cuối.

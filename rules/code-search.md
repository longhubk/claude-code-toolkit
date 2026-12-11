# Tra code: Graphify để TÌM, đọc code để KẾT LUẬN

`~/.claude/toolkit/bin/graphify.sh` (graph offline, tự cập nhật, không tốn token; chỉ có `src/`, không có `node_modules/`):
`def NAME` · `callers NAME` / `callees NAME` (`--depth 3`) · `chain FROM TO` · `importers FILE` · `tests NAME` · `outline FILE` · `query "<câu hỏi>"`.
Dùng graph trước grep cho câu hỏi trải nhiều file; câu hỏi hẹp quanh 1 hàm thì `rg` là đủ. Kết luận vẫn phải đọc code.

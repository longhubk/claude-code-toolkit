---
name: hand-over-commands
description: Checklist bắt buộc trước khi đưa user một lệnh hoặc chuỗi lệnh để tự chạy (commit, cherry-pick, switch nhánh, test, install, chạy service) — tự chạy thử những gì chạy được, kiểm mọi điều kiện có thể làm lệnh fail, đưa trọn chuỗi một lần. Dùng mỗi khi sắp viết "bạn chạy lệnh sau…".
---

# hand-over-commands

Lỗi gốc: user chạy lệnh AI đưa thì fail liên tục — terminal chưa nạp nvm (đang Node cũ), hook pre-commit thiếu tool,
file rác làm test resolve sai, test fail sẵn trên base mà không ai nói.

1. **Có script sẵn trong `scripts/` của dự án thì đưa đúng script đó**, không gõ lệnh thô thay thế.
2. **Lệnh mình chạy được** (test, lint, typecheck, build, `git apply --check`) → chạy đúng như user sẽ chạy, **kể cả hook pre-commit**:
   đọc `.husky/*`, `.husky/_/*`, `.git/hooks/*` để biết commit sẽ chạy gì, chạy thử các lệnh đó.
3. **Lệnh bị chặn quyền** (vd `git commit`, `git push`) → kiểm xung quanh nó:
   - file chưa commit có chặn `git switch` không (so file đó giữa 2 nhánh);
   - patch / cherry-pick có áp sạch lên nhánh đích không;
   - test có pass trên nhánh đích không;
   - test fail **sẵn** trên base không → chứng minh bằng worktree riêng trước khi nói "lỗi có sẵn".
4. **Môi trường:** đúng Node (`source ~/.nvm/nvm.sh && nvm use <ver>` nằm trong chuỗi lệnh nếu cần), port / service phụ thuộc đã lên, biến môi trường cần thiết.
5. **Đưa trọn chuỗi một lần**, theo thứ tự, mỗi lệnh có thể copy chạy ngay. Ghi rõ lệnh nào đã chạy thử, lệnh nào chưa chạy được (vì sao).

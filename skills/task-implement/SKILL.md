---
name: task-implement
description: Code một task đã qua task-intake — tạo nhánh từ đúng nhánh gốc, code + unit test theo pattern repo, build, lint đúng phiên bản và nguyên văn lệnh CI trên cả repo, so danh sách test fail với nhánh gốc (worktree riêng, không stash), test API local, viết manual-steps.md. Làm được trước khi câu hỏi có trả lời (theo phương án mặc định trong notes.md). Dùng khi user bảo "làm đi", "code task", "/task" ở bước implement.
---

# task-implement

Đầu vào: `notes.md` của task (tóm tắt, nhánh gốc, phương án mặc định) + `.claude/task-config.md`.
Mọi lệnh build / test nặng chạy qua `~/.claude/toolkit/bin/safe-run.sh`.

## Quy trình

1. **Rules repo**: đọc đúng 1 file rules của repo (task-config); nạp skill quy ước nếu task-config ghi.
2. **Nhánh**: `git fetch origin +refs/heads/<gốc>:refs/remotes/origin/<gốc>` → `git switch -c <feat|fix>/<KEY>-<slug> origin/<gốc>`
   → `git branch --unset-upstream` (tránh push nhầm lên nhánh gốc). Còn file chưa commit của việc khác → dừng, hỏi.
3. **Code**: giống code xung quanh; chỉ sửa trong phạm vi `notes.md`. Sửa file dùng chung → rẽ nhánh theo điều kiện,
   ghi dòng "File dùng chung đã đụng: … — … không đổi vì …".
4. **Unit test**: thêm test cho hành vi mới vào spec đang có của module, đúng framework của repo. Không thêm framework.
5. **Kiểm tra** (đúng Node của repo, nạp nvm nếu có):
   - Build theo task-config (bản build mới cho lần chạy service sau).
   - **Lint đúng CI**: đọc `.github/workflows/*.yml` của nhánh gốc, chạy **nguyên văn lệnh CI trên cả repo, đúng phiên bản** → 0 file / 0 lỗi.
     **Cấm** chỉ chạy trên file đã sửa. Có lỗi lạ → chạy cùng lệnh trên `origin/<gốc>` bằng worktree; hỏng sẵn → xử lý theo luật CI
     (commit riêng chỉ đổi định dạng ngay trên nhánh gốc, báo user). Ghi vào `notes.md`: lệnh đã chạy + số file.
   - Test: chạy đúng file spec đã sửa, log vào scratchpad, chỉ đọc dòng tổng kết / `FAIL`.
   - **So với nhánh gốc** bằng worktree riêng (KHÔNG `git stash`):
     ```bash
     git worktree add --detach $SCRATCH/base origin/<gốc>; ln -s $PWD/node_modules $SCRATCH/base/
     (cd $SCRATCH/base && safe-run.sh <lệnh test> <phạm vi> > $SCRATCH/test.base.log 2>&1)
     diff <(PASS/FAIL nhánh gốc) <(PASS/FAIL sau sửa); git worktree remove --force $SCRATCH/base
     ```
     Kết luận hợp lệ: cùng bộ fail, số pass tăng đúng bằng test mới.
   - Repo không có lint config / commit hook → ghi rõ "không có", không bịa.
6. **API test** (nếu task đổi API / seed): chạy service bằng script trong task-config; gọi API localhost bằng key lấy từ DB / env local,
   không in key; kiểm kết quả bằng query DB `count` / đúng field.
7. **`manual-steps.md` — bắt buộc, ngay trong bước này.** Diff có thêm / đổi **bất kỳ** thứ nào sau → ghi ngay vào
   `<thư mục task>/manual-steps.md` (ngôn ngữ theo task-config):
   - biến môi trường mới (`rtk proxy git diff <gốc> -- src | grep -oE 'process\.env\.[A-Z0-9_]+' | sort -u` — dùng `rtk proxy` nếu có rtk,
     vì hook rtk rút gọn `git diff` làm grep ra rỗng): tên biến, định dạng, bắt buộc hay không, **thiếu thì hỏng gì**, mặc định;
   - setting / seed / migrate / index, quyền, cron bật tay, cấu hình bên thứ ba;
   - mục **Check after restart** + **Rollback**.
   Không có gì → vẫn tạo file với dòng `None`. Thiếu file này = dòng `2 · Code` chưa được ✅.
8. **Cập nhật `notes.md`**: dòng `2 · Code`, mục `🔧 Code & kiểm tra` (nhánh, commit gốc, file đã sửa, kết quả test thật),
   `📍 Đang ở đâu`, 1 dòng Nhật ký.
9. **Chat** ≤6 dòng: file đã sửa (link), test / lint thật, phần chưa test. Không commit.

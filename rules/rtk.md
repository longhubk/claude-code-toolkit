# RTK (Rust Token Killer)

Hook tự viết lại lệnh git / grep / ls / cat… thành `rtk …` để nén output (tiết kiệm 60–90% token). Không cần gõ `rtk` tay.
Cần output gốc không lọc (vd `git diff` để grep, so từng byte) → `rtk proxy <lệnh>`. Thống kê: `rtk gain`.

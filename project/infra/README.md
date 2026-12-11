# infra/

Hạ tầng chạy local của workspace (không phải code sản phẩm):

- `compose/<dịch vụ>.yml` — docker compose cho DB / cache / queue local, mỗi dịch vụ 1 file
  (vd `compose/mongo.yml`, `compose/redis.yml`). Chạy: `docker compose -f infra/compose/mongo.yml up -d`.
- Script dựng / sửa dữ liệu local (seed, đặt mật khẩu local, tắt kết nối ra ngoài…), tên theo việc: `seed-<gì>.sh`, `fix-<gì>-local.sh`.

Mật khẩu trong compose: lấy từ biến môi trường / `secrets/`, không ghi thẳng vào file. Chỉ trỏ vào dữ liệu local.

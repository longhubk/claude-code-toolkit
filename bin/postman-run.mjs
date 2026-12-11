#!/usr/bin/env node
// Chạy request trong 1 Postman collection vào API LOCAL, in kết quả ngắn (tiết kiệm token).
// Thay newman (máy không có). Chỉ gọi localhost / 127.0.0.1 — host khác là dừng.
//
//   node postman-run.mjs <collection.json> [--only "Thư mục/Tên"]... [--var k=v]... [--out kq.md]
//
//   --only   chạy request có đường dẫn "Folder / Name" chứa chuỗi này (lặp được). Không có = chạy hết.
//   --var    ghi đè biến collection, vd --var base_url=http://localhost:3001/api/v1
//   --out    ghi bảng kết quả markdown vào file (vd thư mục task/api-test/<ngày>.md)
// Auth basic: lấy từ env PM_USER / PM_PASS (lấy từ DB/env local, KHÔNG in ra).
// Bearer: env PM_TOKEN. Biến {{x}} còn trống -> báo thiếu, không gửi.
// Response JSON có `_id`/`id` -> tự gán vào biến `last_id` cho request sau.
import fs from "node:fs";

const argv = process.argv.slice(2);
if (!argv[0] || argv[0] === "-h") {
  console.log(fs.readFileSync(new URL(import.meta.url)).toString().split("\n").slice(1, 12).join("\n"));
  process.exit(2);
}
const col = JSON.parse(fs.readFileSync(argv[0], "utf8"));
const only = [], vars = {};
let out = null;
for (const v of col.variable ?? []) vars[v.key] = v.value ?? "";
for (let i = 1; i < argv.length; i++) {
  if (argv[i] === "--only") only.push(argv[++i]);
  else if (argv[i] === "--var") { const [k, ...r] = argv[++i].split("="); vars[k] = r.join("="); }
  else if (argv[i] === "--out") out = argv[++i];
  else { console.error("tham số lạ:", argv[i]); process.exit(2); }
}
const flat = (items, p = "") => items.flatMap(it => (it.item ? flat(it.item, `${p}${it.name} / `) : [{ path: p + it.name, req: it.request }]));
const sub = s => String(s ?? "").replace(/\{\{(\w+)\}\}/g, (_, k) => (vars[k] !== undefined && vars[k] !== "" ? vars[k] : `{{${k}}}`));
const rows = [];
for (const { path, req } of flat(col.item ?? [])) {
  if (only.length && !only.some(o => path.includes(o))) continue;
  const url = sub(typeof req.url === "string" ? req.url : req.url?.raw);
  const missing = url.match(/\{\{\w+\}\}/g);
  if (missing) { rows.push([path, req.method, "-", "-", `thiếu biến ${missing.join(",")}`]); continue; }
  const host = new URL(url).hostname;
  if (!["localhost", "127.0.0.1"].includes(host)) { console.error(`DỪNG: ${path} gọi ${host} — chỉ cho phép localhost`); process.exit(1); }
  const headers = Object.fromEntries((req.header ?? []).filter(h => !h.disabled).map(h => [h.key, sub(h.value)]));
  if (process.env.PM_TOKEN) headers.Authorization = `Bearer ${process.env.PM_TOKEN}`;
  else if (process.env.PM_USER) headers.Authorization = "Basic " + Buffer.from(`${process.env.PM_USER}:${process.env.PM_PASS ?? ""}`).toString("base64");
  const body = req.body?.mode === "raw" ? sub(req.body.raw) : undefined;
  if (body && !headers["Content-Type"]) headers["Content-Type"] = "application/json";
  const t0 = Date.now();
  let status = "ERR", text = "";
  try {
    const r = await fetch(url, { method: req.method, headers, body: ["GET", "HEAD"].includes(req.method) ? undefined : body });
    status = r.status; text = await r.text();
    try { const j = JSON.parse(text); const id = j?._id ?? j?.id ?? j?.data?._id ?? j?.data?.id; if (id) vars.last_id = id; } catch {}
  } catch (e) { text = e.message; }
  rows.push([path, req.method, status, `${Date.now() - t0}ms`, text.replace(/\s+/g, " ").slice(0, 200)]);
}
const md = ["| Request | Method | Status | Time | Response (200 ký tự) |", "|---|---|---|---|---|",
  ...rows.map(r => `| ${r.map(c => String(c).replace(/\|/g, "\\|")).join(" | ")} |`)].join("\n");
console.log(md);
if (out) { fs.mkdirSync(out.replace(/\/[^/]*$/, ""), { recursive: true }); fs.writeFileSync(out, md + "\n"); console.log("ghi:", out); }
process.exit(rows.some(r => typeof r[2] === "number" && r[2] >= 400) ? 1 : 0);

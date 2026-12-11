#!/usr/bin/env python3
"""Gom các tên "lạ" của dự án (người, công ty, đối tác, nghiệp vụ) để bạn duyệt rồi thêm vào danh sách từ cấm.

Hook của toolkit chỉ chặn được từ CÓ trong danh sách. Script này tìm ứng viên chưa có:
  - tên + domain email tác giả commit của mọi repo git trong thư mục dự án
  - tên trong file CONTRIBUTORS
  - domain trong URL ở docs / CLAUDE.md
  - từ viết hoa / viết tắt lặp nhiều trong docs, không có trong từ điển tiếng Anh

Chỉ IN RA, không ghi gì. Duyệt xong thì tự thêm dòng vào danh sách (mỗi dòng 1 regex, không phân biệt hoa thường).

  blocklist-suggest.py <thư mục dự án>... [--min 5] [--top 60] [--blocklist FILE]
"""
import argparse
import collections
import os
import re
import subprocess
import sys

p = argparse.ArgumentParser()
p.add_argument("dirs", nargs="+")
p.add_argument("--min", type=int, default=5, help="số lần xuất hiện tối thiểu cho từ trong docs")
p.add_argument("--top", type=int, default=60)
p.add_argument("--blocklist", default=os.environ.get("TOOLKIT_BLOCKLIST", os.path.expanduser("~/.claude/toolkit-blocklist.txt")))
a = p.parse_args()

pats = []
if os.path.exists(a.blocklist):
    for line in open(a.blocklist, encoding="utf-8"):
        line = line.strip()
        if line:
            try:
                pats.append(re.compile(line, re.I))
            except re.error:
                pass
blocked = lambda w: any(x.search(w) for x in pats)

dictionary = set()
if os.path.exists("/usr/share/dict/words"):
    dictionary = {w.strip().lower() for w in open("/usr/share/dict/words", encoding="utf-8", errors="ignore")}
COMMON = set("""api url http https json yaml html css id ui ux qa uat prod dev pr ci cd db sql jwt otp sms pdf csv todo
readme claude agent skill skills docs node npm jest vitest nextjs next react nestjs mongodb redis docker git github vscode
chrome playwright postman jira slack lark google gmail outlook microsoft linux ubuntu macos windows typescript javascript
python bash shell rtk graphify neo4j tsc eslint prettier webpack vite tailwind nextui recoil antd openai anthropic
admin repo backend frontend dropdown metadata endpoint webhook filename env const tls hmac smtp ttl utc vpn poc srs app
pre yyyy eng mongo okta undefine behaviour generalise utf ascii regex cron oauth saml sso cdn dns ssl ssh tcp udp aws gcp
config setting settings popup modal tooltip checkbox textbox navbar sidebar footer header layout dashboard login logout
signup timeout payload callback middleware runtime refactor localhost hotfix rollback roadmap sprint backlog changelog
""".split())
# Từ tiếng Việt không dấu hay gặp trong docs (không phải tên riêng).
VI = set("""anh chi cho chua con cua dang den duoc gi giu hai hay hoi khi khong lai lam len mot moi mong nay neu nhu nhung
phai qua roi sau sua tai thay the theo thi tra trang trong tu van viec voi xem xong danh ghi tha bao cung dung gom luon
nhan nhat thu tren duoi ngay gio""".split())
COMMON |= VI
COMMON_DOMAINS = {"github", "google", "googleapis", "gstatic", "localhost", "npmjs", "nodejs", "microsoft", "mozilla",
                  "w3", "example", "gravatar", "cloudfront", "amazonaws", "atl-paas", "youtube", "wikipedia", "anthropic",
                  "claude", "gmail", "outlook", "yahoo", "hotmail", "users", "noreply", "stackoverflow", "medium"}

hits = collections.Counter()
src = collections.defaultdict(set)


def add(term, where, n=1):
    t = term.strip().strip(".,;:()[]{}<>\"'`").lower()
    if len(t) < 3 or t in COMMON or t.isdigit() or blocked(t):
        return
    hits[t] += n
    src[t].add(where)


def repos(root):
    for dp, dn, _ in os.walk(root):
        if ".git" in dn:
            yield dp
        dn[:] = [d for d in dn if d not in (".git", "node_modules", "dist", ".next")]
        if dp.count(os.sep) - root.count(os.sep) >= 2:
            dn[:] = []


for root in map(os.path.abspath, a.dirs):
    for r in repos(root):
        out = subprocess.run(["git", "-C", r, "log", "--all", "--format=%an|%ae", "-n", "3000"],
                             capture_output=True, text=True).stdout
        for line in set(out.splitlines()):
            name, _, mail = line.partition("|")
            for part in re.split(r"[\s._-]+", name):
                if part and part.lower() not in dictionary:
                    add(part, "git author")
            dom = mail.split("@")[-1].split(".")[0] if "@" in mail else ""
            if dom and dom.lower() not in COMMON_DOMAINS:
                add(dom, "email domain")
    for dp, dn, fn in os.walk(root):
        dn[:] = [d for d in dn if d not in (".git", "node_modules", "dist", ".next", "_outdated")]
        for f in fn:
            path = os.path.join(dp, f)
            if f == "CONTRIBUTORS":
                for line in open(path, encoding="utf-8", errors="ignore"):
                    add(line.strip(), "CONTRIBUTORS")
            if not (f.endswith(".md") and ("/docs" in dp or f in ("CLAUDE.md", "AGENTS.md"))):
                continue
            try:
                text = open(path, encoding="utf-8", errors="ignore").read()
            except OSError:
                continue
            for host in re.findall(r"https?://([a-z0-9.-]+)", text, re.I):
                for label in host.lower().split(".")[:-1]:
                    if label not in COMMON_DOMAINS and label not in ("www", "api", "uat", "dev", "staging", "app"):
                        add(label, "url")
            for w in re.findall(r"\b([A-Z][a-z]{2,}|[A-Z]{3,}[0-9]*)\b", text):
                if w.lower() not in dictionary:
                    add(w, "docs")

STRONG = {"git author", "email domain", "CONTRIBUTORS"}
groups = [("Người / công ty (độ tin cao)", lambda t: src[t] & STRONG),
          ("Domain trong URL", lambda t: not src[t] & STRONG and "url" in src[t]),
          ("Từ lạ lặp nhiều trong docs", lambda t: src[t] == {"docs"} and hits[t] >= a.min)]
total = 0
for title, keep in groups:
    rows = sorted(((n, t) for t, n in hits.items() if keep(t)), reverse=True)[: a.top]
    if not rows:
        continue
    total += len(rows)
    print(f"\n## {title} — {len(rows)}")
    for n, t in rows:
        print(f"  {t:<28} x{n:<5} {', '.join(sorted(src[t]))}")
print(f"\n{total} ứng viên chưa có trong {a.blocklist}. Chỉ in ra, không ghi gì — duyệt rồi tự thêm dòng vào danh sách."
      if total else "Không có ứng viên mới.")

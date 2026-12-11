"""Đẩy graph.json của Graphify vào Neo4j local (xoá sạch rồi nạp lại theo lô).

Gọi qua: graphify.sh [--repo DIR] neo4j   (đừng gọi trực tiếp)
Nhãn node: File / Class / Method / Function / Symbol (+ Code chung). Thuộc tính: name, file, line, module, community.
"""
import json
import sys
import time

from neo4j import GraphDatabase

graph_path, uri, repo = sys.argv[1], sys.argv[2], sys.argv[3]
BATCH = 5000


def kind(n):
    label = n.get("label", "")
    if label.endswith((".ts", ".tsx", ".js", ".jsx", ".json")):
        return "File"
    if n.get("_callable_class"):
        return "Class"
    if label.startswith(".") and label.endswith("()"):
        return "Method"
    if label.endswith("()"):
        return "Function"
    return "Symbol"


def module_of(path):
    parts = (path or "").split("/")
    return parts[1] if len(parts) > 1 and parts[0] == "modules" else parts[0]


g = json.load(open(graph_path))
nodes = {k: [] for k in ("File", "Class", "Method", "Function", "Symbol")}
for n in g["nodes"]:
    loc = n.get("source_location") or ""
    nodes[kind(n)].append({
        "id": n["id"],
        "name": n.get("label", n["id"]),
        "file": n.get("source_file"),
        "line": int(loc[1:]) if loc[1:].isdigit() else None,
        "module": module_of(n.get("source_file")),
        "community": n.get("community"),
    })

edges = {}
for e in g["links"]:
    rel = "".join(c if c.isalnum() else "_" for c in (e.get("relation") or "related")).upper()
    edges.setdefault(rel, []).append({
        "s": e.get("_src") or e["source"],
        "t": e.get("_tgt") or e["target"],
        "file": e.get("source_file"),
        "loc": e.get("source_location"),
        "confidence": e.get("confidence"),
    })

t0 = time.time()
with GraphDatabase.driver(uri, auth=("neo4j", "unused")) as drv, drv.session() as s:
    while s.run("MATCH (n) WITH n LIMIT 20000 DETACH DELETE n RETURN count(n) AS c").single()["c"]:
        pass
    s.run("CREATE INDEX code_id IF NOT EXISTS FOR (n:Code) ON (n.id)")
    s.run("CREATE INDEX code_name IF NOT EXISTS FOR (n:Code) ON (n.name)")
    for k, rows in nodes.items():
        for i in range(0, len(rows), BATCH):
            s.run(f"UNWIND $rows AS r CREATE (n:Code:{k}) SET n = r, n.repo = $repo",
                  rows=rows[i:i + BATCH], repo=repo)
    for rel, rows in edges.items():
        for i in range(0, len(rows), BATCH):
            s.run(f"UNWIND $rows AS r MATCH (a:Code {{id: r.s}}) MATCH (b:Code {{id: r.t}}) "
                  f"CREATE (a)-[x:{rel}]->(b) SET x.file = r.file, x.loc = r.loc, x.confidence = r.confidence",
                  rows=rows[i:i + BATCH])
    nc = s.run("MATCH (n) RETURN count(n) AS c").single()["c"]
    ec = s.run("MATCH ()-[r]->() RETURN count(r) AS c").single()["c"]
print(f"[graphify-neo4j] {repo}: {nc} node, {ec} cạnh, {time.time() - t0:.0f}s → http://localhost:7474")

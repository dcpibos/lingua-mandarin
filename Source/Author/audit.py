"""Independent release audit. Standard Python 3 only. Use --sample to print the inspection set."""
import collections
import hashlib
import json
import re
import sys
import unicodedata
from pathlib import Path

if not __debug__:
    raise RuntimeError("Use Python without optimization so all assertions run.")
src = Path(__file__).resolve().parent.parent
data = src / "Data"
def lines(file):
    return (data / file).read_text(encoding="utf-8").splitlines()
def load(name):
    rows = json.loads((data / (name + ".json")).read_text(encoding="utf-8"))
    index = {e["id"]: e for e in rows}
    assert len(index) == len(rows) and all(index), name
    return index
def source(name, sha):
    records = [r.split("\t") for r in lines(name + ".tsv")]
    assert [int(r[1]) for r in records] == list(range(1, 1001)), name
    forms = [r[0] for r in records]
    raw = ("\n".join(forms) + "\n").encode()
    assert hashlib.sha256(raw).hexdigest() == sha, name
    print(name, len(records), len(set(forms)), sha)
    return records, forms

hs, h = source("hsk", "05f24309ecf036681f68d8ea9fd5bfe337cfdcd181419973a87f4d14883909ae")
_, f = source("rank", "7f7bf768aa269405b31cd4a5a72a93210027f849973e1ae2176a8315aeb83446")
assert len(set(f)) == 1000 and len(set(h)) == 988
assert len(set(f) & set(h)) == 525 and len(set(f + h)) == 1463
legacy = lines("vocab.txt")
original = [line.split()[0] for line in legacy if line != "+"]
business = [line.split()[0] for line in legacy[legacy.index("+")+1:]]
old_hsk = set(" ".join(lines("hsk.txt")).split())
assert len(set(original)) == 257 and len(business) == 50 and len(old_hsk) == 153
assert f[:100] == " ".join(lines("freq.txt")).split() and len(set(f[:100]) & old_hsk) == 46
assert len(set(original) - set(f + h)) == 39
assert len(lines("usage.txt")) == 23
for file in ("usage.txt", "freq.txt", "hsk.txt", "vocab.txt"):
    assert (src / file).read_bytes() == (data / file).read_bytes()
w, l, r, t, s = map(load, ("words", "lessons", "rules", "talks", "stories"))
assert len(w) == 1514 and {a["h"] for a in w.values()} == set(f + h + original)
assert len({a["ex"][0] for a in w.values()}) == len(w)
assert sum(a["row"] > 0 for a in w.values()) == len(h)
assert len({e["title"] for e in t.values()}) == len(t)
def line(triple):
    assert len(triple) == 3 and all(v.strip() and "�" not in v for v in triple), triple
    assert re.search("[一-鿿]", triple[0]) and re.search("[A-Za-z]", triple[2]), triple
    assert not re.search("[一-鿿0-9]", triple[1]), triple
    assert unicodedata.normalize("NFC", triple[1]) == triple[1], triple
def compact(text):
    return re.sub("[^一-鿿]", "", text)
readings = [x.split("\t") for x in (src / "Author/readings.tsv").read_text().splitlines()]
assert len(readings) == len(hs)
for n, row in enumerate(hs, 1):
    item = w["h"+str(n)]
    assert item["row"] == n and item["level"] == int(row[2][0]) == 1 + (n > 300) + (n > 500)
    assert item["h"] == row[0] and readings[n-1] == [item["h"],item["py"],item["pos"]], row
for a in w.values():
    z = a["h"]
    assert z == compact(z) and z in a["ex"][0]
    assert a["rank"] == (f.index(z)+1 if z in f else 0)
    assert (a["biz"], a["old"], a["legacy"]) == (z in business, z in original, z in old_hsk)
    assert all(a[k].strip() for k in ("en", "pos", "py", "numeric"))
    assert re.fullmatch("[a-zA-Z1-5]+", a["numeric"]), a
    line(a["ex"])
path = [i for lesson in l.values() for i in lesson["words"]]
assert len(path) == len(set(path)) == len(w) and set(path) == set(w)
for lesson in l.values():
    assert 1 <= len(lesson["words"]) <= 5 and lesson["drill"] in r
    assert all(w[i]["level"] == {"H1":1, "H2":2, "H3":3}.get(lesson["group"],0) for i in lesson["words"])
    if lesson["group"] in ("H3", "F", "B"):
        example = r[lesson["drill"]]["model"][0]
        assert any(w[i]["h"] in example or (w[i]["h"]=="洗澡" and "洗完澡" in example) for i in lesson["words"])
for exercise in r.values():
    line(exercise["model"])
    assert exercise["why"] and "".join(exercise["chunks"]) == compact(exercise["model"][0])
    assert 2 <= len(exercise["chunks"]) <= 9
    assert sum(len(c) - c.endswith("儿") for c in exercise["chunks"]) == len(exercise["model"][1].split())
    if exercise["style"] == 5:
        line(exercise["extra"])
    if exercise["style"] == 3:
        assert exercise["extra"][0] not in exercise["accept"]
for row in lines("syllabus.tsv"):
    page, level, title, ids = row.split("|")
    assert (int(page) - 383)//3 + 1 == int(level) and title
    assert set(ids.split()) <= set(r) and ids
for talk in t.values():
    turns = talk["turns"] + talk["branch"]
    assert len(talk["turns"]) >= 3 and bool(talk["choice"]) == bool(talk["branch"])
    assert len(set(x["id"] for x in turns)) == len(turns)
    for turn in turns:
        line(turn["q"])
        line(turn["a"])
        assert turn["cue"]
assert set(s) == set("H1 H2 H3 F100 F250 F500 F750 F1000 B".split())
for story in s.values():
    line(story["model"])
    assert len(set(story["opts"])) == 3 and story["q"]
print("Path", dict(collections.Counter(lesson["group"] for lesson in l.values())))
print("Senses", len(w), "forms", len(set(a["h"] for a in w.values())), "classifiers supplied",sum(bool(a["cl"]) for a in w.values()))
print("Drills",len(r),"syllabus groups",len(lines("syllabus.tsv")),"stories",len(s))
print("Dialogues",len(t),"business",sum(a["biz"] for a in t.values()),"turns",sum(len(a["turns"])+len(a["branch"]) for a in t.values()))
if "--sample" in sys.argv:
    ranks = {1,47,100,101,150,200,201,249,300,301,350,400,401,450,500,501,550,600,601,650,700,701,750,800,801,850,900,901,950,1000}
    for a in sorted(w.values(),key=lambda e:e["rank"]):
        if a["row"] in {1,150,300,301,400,500,501,750,1000} or a["rank"] in ranks or h.count(a["h"])>1:
            print(a["row"],a["rank"],a["h"],a["py"],a["en"],*a["ex"])
print("PASS independent content audit")

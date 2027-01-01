"""From Source run python3 Author/coursemap.py to regenerate the teacher index."""
import json
from pathlib import Path
rules = {r["id"]: r for r in json.loads(Path('Data/rules.json').read_text())}
scenes = {t["title"] for t in json.loads(Path('Data/talks.json').read_text())}
tasks = [s.split("|") for s in Path("Author/taskmap").read_text().splitlines()]
points = [s.split("|") for s in Path("Data/syllabus.tsv").read_text().splitlines()]
out = ["# Course map", "",
       "The [November 2025 syllabus](https://download.chinesetest.cn/newhsk-site/Syllabus/H_DG_1110.pdf) supplies the reference categories. Printed pages 2–17 describe tasks, 56–62 describe topics and 383–391 describe grammar. The group names here are English teaching summaries. The rows below give practice routes. A single dialogue can practise several tasks. Some examples preview later language. Use each line’s meaning and pronunciation for support.", "",
       "Open **Conversations** for the named scenes. Listen, answer before looking at the model and try the changed follow-up. For a written extension, cover the model and write your own two-line ending. The app does not score handwriting or free composition.", "",
       "Open **Sentence Builder → Syllabus** and choose a level. Each group launches the listed drills. Try building without the model, then compare the explanation. The grouping can bring back skills from a preceding level. Drill names followed by a Mandarin example identify what you will practise. Additional exercises are available under the four family tabs.", ""]
for level,total in zip("123",[15,17,22]):
    out += ["## Level "+level+(" bridge" if level=="3" else ""), "", "### Tasks and topics", "",
            "| Task | Practice focus | Conversation |","|---|---|---|"]
    n = 0
    for lv, label, names in tasks:
        if lv != level: continue
        n += 1
        assert set(names.split(" / ")) <= scenes, names
        out.append(f"| {n} | {label} | {names} |")
    assert n == total
    out += ["", "### Grammar and assessment", "", "| Page | Syllabus group | Guided practice |", "|---|---|---|"]
    for page, lv, label, ids in points:
        if lv != level: continue
        examples = [rules[k]["title"]+" · "+rules[k]["model"][0] for k in ids.split()]
        out.append(f"| {page} | {label} | {' / '.join(examples)} |")
    out.append("")
Path("../COURSE-MAP.md").write_text("\n".join(out).rstrip()+"\n")

# One exported row per teaching sense in path order. Empty cells mean outside that list.
import csv
words = {x["id"]: x for x in json.loads(Path('Data/words.json').read_text())}
lessons = json.loads(Path('Data/lessons.json').read_text())
with Path("../COVERAGE.tsv").open("w",encoding="utf-8",newline="") as f:
    writer = csv.writer(f,delimiter="\t",lineterminator="\n")
    writer.writerow(["Order","Lesson ID","Lesson","Exercise ID","Sense ID","Hanzi","Pinyin","Contextual meaning","HSK row","Level","Subtitle rank","Business","Legacy HSK","Original"])
    i=0
    for lesson in lessons:
        for key in lesson["words"]:
            i+=1
            w=words[key]
            writer.writerow([i,lesson["id"],lesson["title"],lesson["drill"],key,w["h"],w["py"],w["en"],w["row"] or "",w["level"] or "",w["rank"] or "",w["biz"],w["legacy"],w["old"]])
    assert i==len(words)

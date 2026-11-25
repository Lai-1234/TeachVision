"""Independent structural/source-code and arithmetic checks of the received report.

Read-only against the Obsidian vault and the received files. This does not run the
report author's scripts, call an AI model, or validate language/classroom quality.
Run with the project's Python environment (PyMuPDF is used for source inspection).
"""

import hashlib
import json
import re
import sys
from datetime import datetime
from fractions import Fraction as F
from pathlib import Path
from statistics import mean, median

import pymupdf


ROOT = Path(__file__).resolve().parent
RECEIVED = ROOT / "received"
checks = []
observations = []


def check(name, condition, detail=None):
    checks.append({"check": name, "passed": bool(condition), "detail": detail})


def load(path):
    return json.loads(path.read_text(encoding="utf-8-sig"))


manifest = load(ROOT / "manifest.json")
data = load(RECEIVED / "curriculum-map.json")
logged = load(RECEIVED / "validation-results.json")
vault = Path(manifest["original_vault"])

for entry in manifest["files"]:
    blob = (RECEIVED / entry["name"]).read_bytes()
    check(f"Archive hash: {entry['name']}",
          hashlib.sha256(blob).hexdigest() == entry["sha256"])
    text = blob.decode("utf-8")
    check(f"UTF-8 without replacement glyph: {entry['name']}", "\ufffd" not in text)

topics = data["topics"]
subtopics = [s for t in topics for s in t["subtopics"]]
skills = [s for sub in subtopics for s in sub["skills"]]
records = topics + subtopics + skills
ids = [x["id"] for x in records]
codes = {x["standard_pembelajaran"] for x in skills}
check("Topic/SK/SP counts", (len(topics), len(subtopics), len(skills)) == (8, 25, 38))
check("Declared counts match JSON data", (
    data["topic_count"], data["content_standard_count"], data["learning_standard_count"]
) == (len(topics), len(subtopics), len(skills)))
check("All 71 IDs unique", len(ids) == len(set(ids)) == 71)
check("SP codes unique", len(codes) == len(skills))
markdown = (RECEIVED / "01-Curriculum-map.md").read_text(encoding="utf-8")
markdown_ids = set(re.findall(r"MY-MATH-Y6-KSSR2017-(?:T\d+|SK\d\.\d|SP\d\.\d\.\d)", markdown))
check("Markdown and JSON ID sets agree", markdown_ids == set(ids))
check("Exactly three missing Tamil labels", sum(
    x.get("labels", {}).get("ta") is None for x in topics + subtopics
) == 3)
for topic in topics:
    for sub in topic["subtopics"]:
        check(f"SK parent: {sub['id']}",
              sub["standard_kandungan"].split(".")[0] == topic["official_topic_code"].split(".")[0])
        for skill in sub["skills"]:
            check(f"SP parent and inheritance: {skill['id']}",
                  skill["standard_pembelajaran"].rsplit(".", 1)[0] == sub["standard_kandungan"]
                  and skill["representations_inherit_from"] == sub["id"])
            for lang, ref in skill["source_pages"].items():
                check(f"Printed/PDF page offset: {lang}/{skill['id']}",
                      ref["pdf_1_based"] == ref["printed"] + 12)

for lang, fingerprint in logged["source_fingerprints"].items():
    source = vault / fingerprint["vault_relative_path"]
    if not source.exists():
        check(f"Source available: {lang}", False, str(source))
        continue
    check(f"Source SHA-256: {lang}",
          hashlib.sha256(source.read_bytes()).hexdigest() == fingerprint["sha256"])
    with pymupdf.open(source) as pdf:
        check(f"Source page count: {lang}", len(pdf) == fingerprint["pages"])
        pages = {s["source_pages"][lang]["pdf_1_based"] for s in skills}
        page_text = {n: pdf[n - 1].get_text() for n in pages}
        observed = set(re.findall(r"(?<!\d)\d\.\d\.\d(?!\d)", "\n".join(page_text.values())))
        check(f"Complete source-table SP code set: {lang}", observed == codes,
              {"missing": sorted(codes - observed), "unexpected": sorted(observed - codes)})
        for skill in skills:
            page = skill["source_pages"][lang]["pdf_1_based"]
            code = re.escape(skill["standard_pembelajaran"])
            check(f"SP on declared source page: {lang}/{skill['id']}",
                  re.search(rf"(?<!\d){code}(?!\d)", page_text[page]) is not None)

check("Received validation record count", logged["test_count"] == len(logged["tests"]) == 264)
check("Received validation flags internally agree", logged["all_passed"] is True
      and all(t["passed"] is True for t in logged["tests"]))
validation_time = datetime.fromisoformat(logged["validated_at"])
later_files = []
for entry in manifest["files"]:
    if entry["name"] == "validation-results.json":
        continue
    modified = datetime.fromisoformat(entry["source_last_write_utc"].replace("Z", "+00:00"))
    if modified > validation_time:
        later_files.append({"name": entry["name"], "modified_at": modified.astimezone(validation_time.tzinfo).isoformat()})
if later_files:
    observations.append({"issue": "Source file modification after received validation timestamp",
                         "validation_timestamp": logged["validated_at"], "files": later_files,
                         "action": "Regenerate a hash-bound validation record for the final bundle; do not assume modifications were substantive."})

# Independent spot checks of the actual numeric examples read in pack Markdown.
# These are not an automatic parser of every statement or a pedagogy/language audit.
arithmetic = [
    ("F worked", F(3, 4) / F(1, 8), 6),
    ("F1", F(1, 2) / F(1, 8), 4),
    ("F2", F(3, 5) / F(1, 10), 6),
    ("F3", F(3, 2) / F(1, 4), 6),
    ("F4", 2 / F(2, 5), 5),
    ("F5", F(2, 3) / F(1, 6), 4),
    ("F-U1", F(5, 8) / F(1, 8), 5),
    ("F-U2", F(5, 4) / F(1, 4), 5),
    ("F-U3", F(1, 2) / F(1, 4), 2),
    ("C worked", F(125, 100) * F("2.4"), F("3.0")),
    ("C reverse", F("3.0") / F("2.4") * 100, 125),
    ("C1", F("1.4") * 100, 140),
    ("C2", F(175, 100), F("1.75")),
    ("C3", F(150, 100) * F("1.6"), F("2.4")),
    ("C4", F("3.0") / F("2.4") * 100, 125),
    ("C5", 135 - 25, 110),
    ("C6", F(125, 100) * F("3.2"), 4),
    ("C-U1", F(175, 100) * F("1.2"), F("2.1")),
    ("C-U2", F("2.6") / 2 * 100, 130),
    ("C-U3", F("1.35") * 100, 135),
    ("E worked red", 40 / F(5) * 2, 16),
    ("E worked blue", 40 / F(5) * 3, 24),
    ("E1", F(12, 20), F(3, 5)),
    ("E2 red", 64 / F(8) * 3, 24),
    ("E2 blue", 64 / F(8) * 5, 40),
    ("E3", 30 / F(5) * 3, 18),
    ("E-U2 red", 42 / F(7) * 4, 24),
    ("E-U2 blue", 42 / F(7) * 3, 18),
]
for label, value, expected in arithmetic:
    check(f"Pack arithmetic: {label}", value == expected, str(value))
check("F5 MCQ unique key C", [F(1, 9), F(2), F(4), F(12)].count(F(4)) == 1)
check("C6 MCQ unique key C", [F("0.8"), F("3.2"), F("4.0"), F("4.45")].count(F(4)) == 1)
check("E4 MCQ unique key B", [F(6, 8), F(9, 15), F(12, 15), F(3, 8)].count(F(3, 5)) == 1)
packs = min(23 // 3, 37 // 5)
check("Extension complete packs and leftovers", (packs, 23 - packs * 3, 37 - packs * 5) == (7, 2, 2))
extra = next((n * 3 - 23, n * 5 - 37) for n in range(100) if n * 3 >= 23 and n * 5 >= 37)
check("Extension minimum additions", extra == (1, 3))
packs = min(31 // 4, 24 // 3)
check("Extension follow-up packs/leftovers", (packs, 31 - packs * 4, 24 - packs * 3) == (7, 3, 3))
percentages = [F(m, 50) * 100 for m in [0, 10, 19, 20, 25, 34, 35, 40, 45, 50]]
check("Synthetic report mean/median", mean(percentages) == F("55.6") and median(percentages) == 59)
check("Synthetic report bands", (
    sum(p < 40 for p in percentages), sum(40 <= p < 70 for p in percentages),
    sum(70 <= p <= 100 for p in percentages)
) == (3, 3, 4))

observations.extend([
    {"issue": "Content collection gap", "detail": "JSON holds a curriculum map; no structured error catalogue, teaching packs, question bank or follow-up dataset."},
    {"issue": "Coverage gap", "detail": "Three BM/English prototypes, Chinese/Tamil draft samples; not a complete four-language library."},
    {"issue": "Semantic scope", "detail": "Source code/page checks do not certify all outcome paraphrases, translations, curriculum currency or instructional effectiveness."},
    {"issue": "Portability", "detail": "Received Obsidian links and vault_path fields require the original vault or a project-side reference resolver."},
])

result = {
    "audit_date": "2026-10-22",
    "timezone": "Asia/Kuala_Lumpur",
    "scope": "Independent archive/JSON/source-code-and-page checks and arithmetic spot checks only; not app, AI, qualified-language or classroom validation.",
    "received_file_hashes": {f["name"]: f["sha256"] for f in manifest["files"]},
    "checks_passed": sum(c["passed"] for c in checks),
    "checks_total": len(checks),
    "all_checks_passed": all(c["passed"] for c in checks),
    "checks": checks,
    "observations": observations,
}
(ROOT / "independent-audit.json").write_text(json.dumps(result, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
print(f"Independent checks: {result['checks_passed']}/{result['checks_total']} passed.")
for c in checks:
    if not c["passed"]:
        print("FAILED:", c["check"], c["detail"])
for item in observations:
    print("OBSERVATION:", item["issue"])
sys.exit(0 if result["all_checks_passed"] else 1)

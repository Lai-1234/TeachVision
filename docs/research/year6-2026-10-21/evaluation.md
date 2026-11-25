# Evaluation of the supplied TeachVision Year 6 research

Date: 22 October 2026. Evaluation against the agreed
[assessment-support requirements](../../specs/2026-10-21-assessment-support-workflow.md)
and [research brief](../year6-mathematics-research-prompt.md).

## Decision

**A useful foundation for building the agreed assessment-to-support workflow;
incomplete as a deployable multilingual teaching and diagnostic knowledge base.**

The report preserves the user's required below-40 scanning rule, covers the other
bands through remarks/optional scans, separates school type from teaching language,
and connects findings to temporary groups, materials and follow-up. Its distinction
between documented policy, original teaching examples and unvalidated claims is a
strength. Use these requirements and the source-linked curriculum map in the next
build. Do not label the full app or all four language libraries as validated.

No app code was changed as part of this save-and-evaluate task.

## What was checked independently

- All eight supplied files were archived without edits; SHA-256 hashes match the
  Obsidian originals. The [manifest](manifest.json) records the source paths,
  sizes, modification times and fingerprints.
- JSON contains 8 topics, 25 SK, 38 SP and 71 unique topic/SK/SP IDs. The Markdown
  and JSON ID sets agree; parent links and representation inheritance are coherent.
- All four referenced source PDFs exist in the original vault and match the
  report's declared hashes and page counts: BM 82, English 80, Chinese 80, Tamil 84.
- The 38 numeric SP codes match the curriculum-table code sets in all four PDFs.
  Every declared SP page contains the corresponding code. This checks codes and
  locations, not complete semantic equivalence or translation quality.
- Visually inspected BM printed pp.36 and 56 and English pp.32 and 56 for selected
  fraction, ratio and likelihood targets; observed the English likelihood-wording
  issue already disclosed in the report. Did not certify Tamil language meaning.
- Recalculated the prototype's fraction/percentage/ratio examples, MCQ answer
  uniqueness, whole-pack constraints and synthetic report mean/median/band counts.
  These numerical spot checks passed; they are not a full pedagogical audit.
- Reopened KPM's PBS hub and official 2025 UASA format; inspected mathematics p.6.
  Its written restricted/open-response format supports the report's warning that
  formative MCQs should not be described as the official UASA mathematics format.
- Reopened the official 2024 DLP guidance and visually checked the archived copy's
  printed p.7, including its bilingual-assessment provision. This supports separate
  instructional-language and assessment-language fields. It does not verify an
  individual school's programme approval or every later policy update.

[Independent audit](independent-audit.json): 439 checks passed, including repeated
per-skill/per-language reference checks. The count is not 439 independent studies
or a quality score. The author's supplied log contains 264 passed records; those
were inspected, not blindly treated as app tests or rerun through unreviewed code.

## Readiness by area

| Area | Assessment | Appropriate use now |
| --- | --- | --- |
| Curriculum taxonomy | Structurally consistent, source-linked | Stage topic/skill IDs and source metadata for import; retain review flags. |
| Bands, imports and scan-review workflow | Closely matches the agreed requirements | Convert to implementation contracts and acceptance checks. |
| Analysis and study groups | Sensible evidence/coverage rules | Implement score summaries first; then reviewed findings and teacher-confirmed groups. |
| BM/English teaching examples | Three substantial prototypes; numeric spot checks pass | Convert into editable, versioned pack records for teacher review. |
| Chinese/Tamil material coverage | Draft samples only; incomplete | Complete and review full variants before selecting them as classroom-ready. |
| Common-error knowledge base | Examples exist, comprehensive catalogue absent | Commission/author the missing structured records and supporting research. |
| Evidence of teacher demand/time savings | Explicitly not established | Run teacher observation/interviews and a measured workflow pilot. |
| AI and application readiness | Not tested by this report | Validate actual scans, persistence, imports, access and full UI separately. |

## Findings to address

### 1. High priority: the common-error catalogue is missing

The research brief requested a catalogue across important subskills, with stable
error IDs, observable working, alternative explanations, a diagnostic check,
teaching response, follow-up and research evidence. The report gives useful error
contrasts in three packs and one workflow example, but not that collection.
`curriculum-map.json` contains only curriculum metadata/topics/subtopics/skills.

This matters to the core feature: AI grouping and teaching-pack recommendations
need a defensible link from observed working to a particular learning target.
Curriculum codes alone cannot supply that reasoning. The source register is mostly
curriculum/policy/resource evidence, not a primary-research catalogue of learning
misconceptions. This is missing scope, not evidence that the authored examples are
wrong; the report appropriately avoids prevalence claims.

**Action:** add source-reviewed records such as `error_id, skill_id, subskill_id,
observable_step, example_working, alternatives, suggested_check, teaching_response,
follow_up_id, evidence_status, source_ids`. Keep proposed hypotheses distinct from
research-supported findings. Do not infer a specific error from a total score.

### 2. High priority: all-school settings are not all-language content readiness

The report identifies sources for SK/SJK(C)/SJK(T), but supplies three complete
BM/English prototypes and only Chinese/Tamil task samples. It explicitly leaves
full variants, qualified-language review, three Tamil labels and selected editorial
issues unresolved. English 8.2.1 and Tamil 2.2.2 need the review already noted.

**Action:** retain all agreed school settings in the design, build an explicit
school/language/skill/pack coverage matrix, and complete/review the full Chinese
and Tamil explanations, activities, diagrams, questions, keys and follow-ups.
Track each variant separately. An interface translation or source label must not
unlock an unreviewed teaching pack. Do not silently substitute BM/English content.

### 3. High priority: the app-ready content package is incomplete

The JSON is a useful map, not an importable catalogue of packs, items, answer keys,
misconceptions, prerequisite relationships and follow-ups. Examples remain in
Markdown. Source fingerprints are in a separate validation log; vault paths and
Obsidian links assume the original directory structure. Workflow language `ms`
also needs a deliberate mapping from the map's `bm` key.

**Action:** create schemas for source, skill/subskill, prerequisite, error, pack,
item, answer, follow-up and language variant. Use stable references, version/review
states, source page/hash, school compatibility and checked language tags. Preserve
one-to-many skill mappings. Add validation for accepted equivalent answers, units,
diagrams and MCQ uniqueness. Treat current files as staging inputs, not production
data loaded directly into the existing UI.

### 4. Medium priority: regenerate a final hash-bound validation record

The received log says it ran at **10:46:42 MYT on 22 October**. The source file
metadata records `01-Curriculum-map.md` modified at **11:00:04 MYT** that day.
Therefore the log predates the final received copy of at least that document.
The modification may be editorial; this timing alone is not evidence of an error.

**Action:** rerun the original research validation against the final bundle and
include hashes of every validated output, script/version and source. Our separate
audit binds its results to the eight archived input hashes, but its narrower scope
does not replace every original manual or semantic check.

### 5. Medium priority: define the minimum required scan scope operationally

The report correctly distinguishes uploaded, analysed and teacher-reviewed work.
It permits a completed review with no established learning need, which is more
honest than forcing AI to produce a diagnosis. However, implementation still needs
an exam-level rule defining the pages/questions required for a below-40 review.

**Action:** persist the declared scope, required pages and exam/scheme versions;
show partial reviews explicitly. Define what happens after corrected marks,
question-paper changes, missing pages, retries and teacher rejection of AI findings.
Keep the user's mandatory rule and preserve other class tasks while it is pending.

### 6. Medium priority: complete the practical evaluation plan

The problem statement is careful and suitable as a design proposal. Its ten items
are candidate problems/data risks, not ten independently demonstrated national
problems. The report itself states this limitation.

**Action:** establish which issues teachers actually encounter. Measure mark-entry
and import effort, scan/review time, queue completion, unsupported AI findings,
teacher corrections, group usefulness and time to prepare suitable materials.
Include classes with different proportions below 40: selective scanning does not
guarantee a small workload when many pupils fall below the threshold. Evaluate
actual handwriting, annotation styles, languages and diagrams separately from
mocked UI tests. Preserve the user's required scanning policy while testing its
practical cost; do not claim time savings or attainment gains before measuring.

## Consequences for the existing app

1. The current starter packs for adding/comparing fractions and comparing decimals
   can remain useful **prerequisite support**. They must not be presented as full
   coverage of the report's Year 6 fraction-division and decimal-operation targets.
   Percentage materials likewise need explicit item-level alignment. Preserve
   useful content and label its purpose accurately rather than deleting it.
2. Import the eight-topic/38-SP taxonomy as source-linked staging data and link AI
   findings to reviewed evidence, subskills and curriculum IDs. An unconstrained
   generic Year 6 prompt is not sufficient grounding for reliable group selection.
3. Support mathematical diagrams and Unicode fonts in UI/PDF output before claiming
   four-language printing. The present prototype's Latin-oriented PDF generation
   cannot be assumed to render complete Chinese/Tamil packs correctly.
4. Build the agreed operational core before adding more generic resource screens:
   school/class settings -> roster/marks -> required scan queue and remarks ->
   evidence review -> analysis and approved groups -> suitable materials -> follow-up.
5. Give Today real tasks/counts from those records. Keep score summaries distinct
   from selected-scan coverage and keep original exam marks separate from follow-up.

## Source and scope notes

The archived report files are linked in [README](README.md). The four source PDF
fingerprints/locations are recorded in the received validation file and verified
by the independent audit. They remain in the user's original Obsidian vault.

Official web sources checked in this evaluation:

- [KPM PBS hub](https://www.moe.gov.my/pentaksiran-berasaskan-sekolah).
- [KPM/LP 2025 UASA primary format](https://www.moe.gov.my/storage/files/shares/pentaksiran-berasaskan-sekolah/7.%20Format%20Instrumen%20UASA%20Tahap%20Dua%20Sekolah%20Rendah%202025.pdf), mathematics p.6.
- [KPM 2024 DLP guidance](https://www.moe.gov.my/storage/files/shares/pekeliling_dan_garis_panduan/ikhtisas/2024/SPI%20KPM%20Bil.%205%20Tahun%202024%20Garis%20Panduan%20Pelaksanaan%20Dual%20Language%20Programme%20Kementerian%20Pendidikan%20Malaysia%20Tahun%202024..pdf), guidance printed p.7 / PDF p.12.

This evaluation is not a fresh exhaustive search for every later policy change,
a complete semantic verification of all four editions, a translation certificate,
a textbook-rights review, an app implementation audit or a classroom effectiveness
study. The archived author flags and the independent findings remain visible.

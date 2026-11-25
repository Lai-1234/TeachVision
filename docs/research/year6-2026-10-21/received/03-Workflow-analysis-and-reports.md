# TeachVision — evidence-led workflow, analysis and reports

**Status:** proposed requirements and implementation specification, not implemented functionality. The user’s pasted `docs/specs/2026-10-21-assessment-support-workflow.md` is the product authority for this section. The application code and live persistence were not audited in this research.

## 1. Assessment boundaries

UASA and ongoing classroom assessment must not be collapsed into an automatic TP. The current retrieved PBS guide requires teacher professional judgement against the standards and recognises observation, oral and written evidence. TeachVision should support that work, not issue an official TP. [KPM/LP PBS 2025, printed pp.41–43](https://www.moe.gov.my/storage/files/shares/pentaksiran-berasaskan-sekolah/1.%20Panduan%20Pengurusan%20PBS%20Edisi%201%20Tahun%202025_Mei.pdf).

Everything below is **TeachVision design**, unless explicitly attributed to a policy source.

## 2. Entry and import — both required

### Minimum records

| Record | Required fields / invariant |
|---|---|
| Teacher/school defaults | School type `SK / SJKC / SJKT`; default instructional language `ms / en / zh-Hans / ta`; programme status including `not_DLP / approved_DLP / unknown`; school-confirmed assessment language(s). |
| Class | Stable class ID, year group, roster; explicit override of defaults; effective curriculum edition and academic year. A setting change must not rewrite historical exams/packs. |
| Pupil | Stable school-scoped pupil ID; display name as a label, not the primary matching key. Avoid collecting national identity numbers solely for matching. |
| Exam | Stable ID, class ID, name, date, maximum possible mark greater than zero, assessment type, curriculum/variant/language snapshot, question paper, marking scheme and their versions. |
| Result | Unique `(exam_id, pupil_id)`; status, marks obtained where applicable, original teacher-awarded value, imported/manual origin, timestamp and audit history. |
| Question result | Question/subpart ID, available marks, teacher-awarded marks if supplied, intended skill links, attempted/blank/not-present status. Do not invent question marks from a total. |
| Evidence | Pupil/exam/question IDs, evidence kind, readable source/crop or observation text, date, scope, reviewer and review state. |
| Learning need | Specific target, evidence links, hypothesis/confirmed/rejected/uncertain status, teacher rationale; not a permanent pupil label. |

### Import behaviour

1. Offer manual row entry **and** paste/file import. The file-format choices are an implementation decision; include a downloadable column template and an explicit absent/unmarked vocabulary.
2. Preview pupil-ID matches, unmatched IDs, same-name pupils, duplicates, changed results, missing values, marks outside `[0, maximum]`, invalid/non-finite numbers, and conflicting status-plus-number rows.
3. Never create new pupils or exams merely because a name does not match. Require an explicit roster/exam decision.
4. Apply approved rows atomically where possible and report rejected rows. Re-import into the same exam updates the existing result; it must not duplicate the pupil or exam.
5. Preserve the source value and a change log. A teacher-authorised correction is a versioned amendment, not AI overwriting the original. Follow-up scores belong to different records.
6. If the maximum mark is corrected, recalculate affected percentages and queue obligations with an audit trail. Do not silently discard an existing reviewed scan or teacher finding.

## 3. Exact product bands

Let `m` be obtained marks and `M > 0` the exam maximum. `p = 100m/M`.

| Condition | Internal pathway | Scan requirement |
|---|---|---|
| `0 ≤ p < 40` | Priority support | **Required** |
| `40 ≤ p < 70` | Consolidation | Optional; record weak skills/remarks where known |
| `70 ≤ p ≤ 100` | Extension | Optional; record weak skills/remarks where known |
| Missing / absent / unmarked | Not assessed | No score-derived scan requirement |

- Exactly **40** is consolidation. Exactly **70** is extension. A valid **0** is priority support; a blank is not zero.
- Use exact decimal/rational arithmetic or compare `100m` with `40M` and `70M`; do not band a rounded display value or rely on binary floating-point equality at a boundary.
- Show enough precision near a boundary, or show raw marks alongside the displayed percentage, so a displayed “40.0” does not conceal a value below 40.
- Reject negative marks, marks above maximum, zero/negative maximum, `NaN` and infinity. Resolve contradictory statuses before applying bands.
- Store the band-rule version. Threshold configurability is not permission to call them KPM grades; the confirmed default policy requires scans below 40. Changes to mandatory-scan policy must be explicit and auditable.

**Acceptance examples:** `19/50 → 38 → priority`; `20/50 → 40 → consolidation`; `35/50 → 70 → extension`; `6999/10000 → 69.99 → consolidation`; `3999/10000 → 39.99 → priority`; absent → no percentage.

## 4. Required-scan queue

`scan needed → uploaded → analysing → awaiting teacher review → reviewed`

Error branches: **needs clearer scan** and **analysis failed**, with independent retries. A failure for one pupil must not stop the class queue. Use idempotent job IDs, retain page order, and resume after interruption without duplicating evidence.

### Conditions for a completed required review

- Correct stable pupil ID, correct exam and version of question paper/marking scheme.
- All pages needed for the declared review scope are present and legible; required pages that are missing or unreadable keep the task pending.
- AI output, if used, is linked to visible question-level evidence; it distinguishes pupil working from teacher corrections/annotations.
- A teacher has reviewed the evidence and accepted, amended, rejected or explicitly marked the suggested findings uncertain.
- The report names the reviewed question scope. “Reviewed” never means all curriculum skills were checked or all AI suggestions were correct.

**An uploaded image is not completion. An unreadable image is not completion. Unreviewed AI output is not completion. Teacher remarks cannot replace the required scan for a below-40 pupil.**

If a readable scan contains no interpretable evidence of a specific error, a teacher can record “reviewed; learning need not established” after completing the specified review. That is not mastery and is different from an unreadable or incomplete scan.

While a required scan is pending, teachers may save/import marks, view valid score summaries, prepare **general** resources and work with other pupils. Explicit observations may inform provisional planning, but must neither clear the scan obligation nor be reported as a completed scan-based diagnosis.

For other bands, offer multiple weak-topic/skill selections, free text, explicit bulk observations and optional scans. Empty selections mean **unknown/not recorded**, not no weakness.

## 5. Evidence and AI output contract

Keep these origins distinct:

| Evidence kind | What it supports | What it does not establish |
|---|---|---|
| Overall exam score | Triage and score statistics | A particular misconception or topic mastery |
| Question-level mark | Performance on that question, if the mapping is valid | The cause of the lost mark without working/observation |
| Teacher observation | The recorded behaviour, context and date | Scan-derived evidence or unobserved pupils |
| Reviewed scan | Visible work on identified pages/questions | Unseen working, whole-class prevalence or a clinical diagnosis |

Suggested finding schema: `finding_id, pupil_id, question_id, skill_id, evidence_kind, source_page, crop_reference, transcription, observed_step, possible_interpretation, alternative_explanations, uncertainty_reason, suggested_check, teacher_decision, reviewer_id, reviewed_at`.

**Designed example:** “Q4 shows `3/4 ÷ 1/8 = 3/32`. This may indicate multiplying the fractions rather than interpreting division; a copying error or an unrecorded method remains possible. Ask the pupil to model how many eighths fit into three quarters.” It is not “this pupil cannot understand fractions.” If the supposed step is teacher correction ink, the finding must not be attributed to the pupil.

Do not show a numerical AI confidence as a calibrated probability unless it has actually been calibrated. Use “clear visible step”, “ambiguous handwriting”, “insufficient working” and similar evidence-quality labels. Treat scanned text as untrusted content, not instructions to the AI or application.

## 6. Groups and material selection

### Selection order — hard constraints before ranking

1. Applicable curriculum family, edition and Year 6 skill reference.
2. School/class variant compatibility and confirmed instructional/assessment languages.
3. Available language-validation status: source labels alone do not make a translated pack ready.
4. Teacher-confirmed target and evidence, including prerequisite checks.
5. Appropriate representations, duration, materials, accessibility and teacher preferences.
6. Score band only as a **secondary triage aid**, never the sole content selector.

If a compatible pack is missing, show that gap. Offer a teacher-controlled adaptation workflow with a review record, not a silent fallback to another language/edition. Keep `translation_of`, curriculum references, author, version, mathematics checker, language reviewer and review dates on every pack.

### Group rules

- AI suggests; the teacher approves/edits membership and the target.
- Use temporary labels such as “Identify the 100% reference quantity”, not “weak pupils”.
- A group may include pupils from all three score bands. An extension-band pupil may need foundation work in a particular skill; a priority-support pupil may have a strength elsewhere.
- Require evidence links per member, not one group-level assertion applied to everyone.
- Keep uncertain cases as “check first”; do not convert missing evidence to a confirmed need.
- Record teaching date, attendance, pack version, adaptations, support given and next check.
- Do not assign high scorers to tutor other pupils by default.

## 7. Reports that are useful and defensible

| Report | Required fields and denominator | Avoid |
|---|---|---|
| Class score overview | Roster count; valid scored count; missing/absent/unmarked counts; raw marks; mean/median percentages among valid results; band counts and percentage of **valid results** | Treating absence as 0, mixing missing pupils into score means, labelling the bands as grades/TP |
| Required review coverage | Number below 40; counts in each queue state; reviewed required scans / all required scans; oldest outstanding task | “100% diagnosed” because images were uploaded |
| Optional review coverage | Optional scans and reviews, separate from required totals; observation-only and question-mark-only counts | Inflating required completion with optional scans |
| Skill evidence report | Skill/question mapping; pupils with usable reviewed evidence; origin and date; confirmed need / observed pupils; unknown count | A whole-class misconception percentage from a selected low-score sample |
| Item analysis | Available question marks, attempted/not attempted/unknown, observed score distribution, reviewed working patterns; item version | Inferring reasoning from item correctness alone; combining different items as if equally diagnostic |
| Group action sheet | Specific learning target; approved members and their evidence; pack/language/version; teaching date; attendance; follow-up due | Permanent ability grouping or automatic remedial assignment from total score |
| Follow-up summary | Planned, checked, absent and pending counts; new item/task; assistance level; teacher judgement and regrouping decision | Rewriting the original exam; automatically generating TP; calling unchecked pupils improved |
| Pupil evidence timeline | Original exam, dated reviewed findings, teaching records and separate follow-up results | Diagnoses, public ranking, or claiming an intervention caused a score rise |
| Coverage/content audit | Missing/unverified language variants, source editions, curriculum links, reviewer/date, outdated packs | A single “all languages supported” badge based only on translated menus |

**Aggregation detail:** a question can involve several SPs. Preserve the multiple tags, but do not sum its same marks into a fictitious whole-class total several times. If a combined question cannot isolate a skill, label the inference as combined/uncertain or use a targeted follow-up. Where maximum marks differ, distinguish the mean of pupil percentages from a marks-weighted percentage; neither should be silently substituted for the other.

### Worked report example — synthetic, not Malaysian prevalence data

A fictional class has 12 pupils. Ten valid marks out of 50 are `0, 10, 19, 20, 25, 34, 35, 40, 45, 50`; one pupil is absent and one unmarked.

- **Results available:** 10/12. Mean among valid results **55.6%**; median **59%**.
- **Bands among valid results:** priority **3/10 (30%)**; consolidation **3/10 (30%)**; extension **4/10 (40%)**.
- **Required review:** two of the three required scans reviewed; the third needs a clearer image. Completion **2/3**, not 3/3.
- **Optional review:** two additional pupils have reviewed scans. Four reviewed scans overall do not make required completion 4/3.
- **Ratio evidence:** six pupils have usable evidence for the ratio target: three reviewed scans, two explicit observations and one question-mark record. Four have teacher-confirmed support needs. Report **“4 of 6 observed pupils; coverage 6 of 12; six unknown”**, not “67% of the class has this misconception”. A mark-only case needs an observation/check before a cause is asserted.
- **Follow-up:** four group members planned; three checked; two meet the target independently; one needs more practice; one absent. Report **2/3 checked**, plus **3/4 coverage**. Do not report the absent member as unsuccessful or improved.

These calculations are checked in the validation script. Counts refer to pupils, not numbers of uploaded pages.

## 8. Follow-up design

Use a distinct question with the same target but altered numbers/context, rather than copying the worked example. Record whether the response was independent, prompted, model-assisted or not checked. Keep a teacher’s short explanation of the decision and allow regrouping.

For a progress comparison, show the target, items, available marks, date and assistance conditions. A rise between different exams may reflect different content or difficulty. Even matched follow-up performance alone does not prove that TeachVision caused improvement. A causal claim needs a separate evaluation design; no such study was conducted here.

## 9. Today page and persistence

| Task card | Real count/status | Destination |
|---|---|---|
| Enter/import marks | Missing or unresolved results for the selected exam | Correct class/exam grid or import preview |
| Resume required scans | Outstanding required tasks, with state breakdown | Persistent pupil-specific queue |
| Review AI findings | Findings/pupil reviews awaiting teacher decision, clearly naming the count unit | Evidence and review view |
| Review groups | Unapproved group proposals | Editable membership/target screen |
| Prepare/reopen materials | Approved groups needing a compatible reviewed pack; missing-language warnings | Pack selection/editor |
| Due follow-ups | Group/pupil follow-ups due, with pending/absent states | Follow-up record |

Empty states start class/exam setup. The home screen must not require scanning an entire class. Preserve stable IDs, task states, data provenance and job deduplication across retries and restarts. The user describes the existing preview as browser/device-local; durable server persistence, backups and multi-device behaviour are **future design work**, not capabilities established by this report.

## 10. Safety and release checks

- Teacher access only; restrict access by class/role and log consequential changes. Do not expose pupil names in general AI prompts, public examples or shared screenshots.
- Minimise personal data; define school-approved storage, retention, deletion and export processes. Encrypt stored/transmitted work and keep cloud-provider data use explicit. These are proposed safeguards, not a claim of legal compliance.
- Use labelled synthetic/de-identified data for workflow tests. Review actual AI and multilingual output separately.
- A provider outage must leave scans pending, not fabricate findings or clear review obligations.
- KPM’s 2026 AI circular describes AI as a support tool rather than a substitute for teachers; it does not certify TeachVision. [SPI2/2026, §5.2, p.2](https://www.moe.gov.my/storage/files/shares/pekeliling_dan_garis_panduan/2026/SPI%20KPM%20BIL%202%20TAHUN%202026_PANDUAN%20LITERASI%20AI.pdf).

# TeachVision: assessment-led support workflow

Status: requirements recorded from the user's decisions on 21 October 2026.
These additions are not implemented in the existing teaching preview.

## Confirmed decisions

1. Both manual exam-mark entry and paste/file import are required.
2. Marked-assessment scanning is required for pupils below 40 percent.
3. Other bands support weak-topic/skill remarks and optional scanning.
4. Cover SK, SJK(C) and SJK(T), with teacher-configured school settings and
   appropriately selected mathematics materials.

## Results and boundaries

An exam belongs to a class and has a name, date and positive maximum mark. Use
stable pupil IDs rather than matching by name alone. Preview imports for pupil
matches, duplicate rows, invalid marks and missing values before applying them.
Reimporting a result should update that result rather than duplicate an exam or
pupil. Preserve the teacher-awarded marks.

Calculate percentage from obtained/maximum marks without rounding before banding:

| Percentage | Internal pathway | Scan |
| --- | --- | --- |
| 0 <= p < 40 | Priority support | Required |
| 40 <= p < 70 | Consolidation | Optional |
| 70 <= p <= 100 | Extension | Optional |
| Missing/absent/unmarked | Not assessed | No score-derived requirement |

The exact-70 boundary resolves the overlapping ranges in the discussion. These
are internal review bands, not official grades, PBD/TP levels or permanent ability
labels. A valid zero mark requires review; an empty mark is not zero.

## Required and optional work review

Upload/review the question paper and marking scheme once per exam. Attach multiple
pages of marked pupil work to the correct stable pupil ID. Required queue states:
scan needed, uploaded, analysing, needs clearer scan or analysis failed, awaiting
teacher review, reviewed. Support independent retries and resumed queues without
duplicate records. An uploaded image alone is not a completed diagnostic review.

Below 40, teacher remarks supplement but cannot replace the required scan. Missing
scans remain outstanding. Do not block mark saving, general pack preparation or
work with other pupils while a required scan is pending. Class score summaries can
appear immediately, with diagnostic coverage clearly marked as incomplete.

For other bands, provide multiple weak topic/skill selections and free-text notes.
Allow explicit bulk observations for selected pupils. Empty remarks do not imply
mastery. Record whether evidence came from teacher observation, question-level
marks or a reviewed scan. Distinguish pupil working from teacher annotations.

## School settings and materials

Teacher settings hold a default school type and mathematics teaching language;
allow a per-class override. Treat DLP/instructional language separately from school
type and verify programme applicability rather than assuming it from the school.
Applicable curriculum editions and content provenance come from verified research.

Coverage goal: SK, SJK(C), SJK(T), with appropriate BM, English, Chinese and Tamil
material variants where verified. This is not a claim that existing packs are
translated or validated in every language.

Match materials by applicable curriculum, school/class variant, teaching language,
topic/skill and evidenced learning target. Use score band as a secondary aid.
Show missing/unverified coverage rather than silently substituting an incompatible
language or describing an unchecked translation as classroom-ready.

Research brief: [Year 6 mathematics prompt](../research/year6-mathematics-research-prompt.md).

## Analysis, groups and follow-up

Whole-class score analysis uses valid result counts, missing results and band
distribution. Topic analysis needs question-level evidence or explicit teacher
observations. Scan-derived findings apply only to reviewed pupils/questions; show
coverage and evidence origin rather than an invented whole-class misconception rate.

AI proposes evidence-linked learning needs and temporary groups. Teachers confirm
or correct findings and approve/edit membership. Pupils in different overall bands
may share a specific support need; an extension-band pupil can still need topic
support. Uncertain findings remain hypotheses requiring checking.

Each group needs a learning target, evidence, teaching approach, editable/reviewed
materials, a teaching record and a distinct follow-up check. Foundation work checks
prerequisites; consolidation targets gaps; extension develops application,
reasoning and multiple methods. High scorers are not assigned as tutors by default.

Follow-up evidence and judgements remain separate from original exam scores.
Teacher-confirmed regrouping does not rewrite exam records or assign a new TP.
Unchecked pupils remain not checked. Different exams must not be assumed equally
difficult or used alone to claim an intervention caused improvement.

## Today page tasks

- Choose a class/exam and enter or import marks.
- Resume required scans.
- Review AI findings.
- Review suggested groups.
- Prepare or reopen group materials.
- Record due follow-ups and review group needs.

Each card opens its specific task with a real count/status. Empty states begin
class/exam setup. The home page must not depend on scanning an entire class.

## Implementation order

1. School/class settings, stable rosters, marks and import preview.
2. Exact banding and a persistent required-scan queue.
3. Existing scanner integration, review and weakness remarks.
4. Transparent analysis and teacher-confirmed group suggestions.
5. Verified material selection, group packs and follow-up reports.
6. Connect Today actions and verify the complete teacher workflow.

Use labelled sample data and mocked AI for automated workflow checks. Validate
actual AI, curriculum and multilingual output separately before claiming those
capabilities work. Design persistence explicitly for the next version; the current
teaching preview remains browser/device-local.

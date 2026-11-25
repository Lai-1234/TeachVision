# TeachVision — problem statement and ten problems to investigate

## Proposed problem statement

Malaysian Year 6 mathematics assessment support needs to connect recorded results with evidence of specific learning needs, appropriate teaching and subsequent checks. A total mark alone cannot show which mathematical step a pupil misunderstood. PBD also relies on teacher professional judgement and more than one form of evidence, so an application must not convert an exam percentage directly into a misconception or Tahap Penguasaan. [KPM/LP, PBS 2025, printed pp.41–43](https://www.moe.gov.my/storage/files/shares/pentaksiran-berasaskan-sekolah/1.%20Panduan%20Pengurusan%20PBS%20Edisi%201%20Tahun%202025_Mei.pdf).

**TeachVision’s proposed design problem** is therefore to provide teachers with a traceable workflow from manual/imported already-marked results, through required or optional work review, to teacher-confirmed temporary learning groups, compatible teaching packs and separate follow-up evidence. It must preserve marks, distinguish absent/unmarked results, retain uncertain findings, and select content using the applicable curriculum, school/class setting and teaching language. The project covers SK, SJK(C) and SJK(T), while treating DLP separately.

This is a defensible **design problem statement**, not yet evidence that all Malaysian teachers experience the same workflow failure. Interviews, observation and a pilot should establish which difficulties occur, how often, and whether the proposed system improves them. The ten items below are candidate problems/risks and plausible mechanisms, **not ten proven national causes**.

## Ten problems, why they can happen, and how to verify them

| # | Problem / risk | Why it can happen — mechanism, not an assumed national prevalence | Consequence for TeachVision | Evidence needed |
|---|---|---|---|---|
| 1 | **An overall mark is mistaken for a diagnosis.** | Many combinations of question successes and errors can produce the same total. The total loses information about the pupil’s working. | A band may prioritise review, but a skill finding needs question-level work or an explicit observation. | Compare equal-total scripts and interview teachers about the evidence they actually use. |
| 2 | **Some required work reviews never reach completion.** | Scanning has several steps: obtaining pages, matching pupils, ensuring readability, analysis and teacher review. Uploading is easier to count than completing the review. | Persist the below-40 queue; missing, unreadable and unreviewed scans stay outstanding. Remarks cannot clear it. | Observe completion rates and time in each queue state using a pilot, without conflating upload with diagnosis. |
| 3 | **Missing results become zeros, or imports attach marks to the wrong pupil.** | Blank cells, status codes, name-only matching, duplicate rows and reimports are ambiguous without validation. | Stable IDs, explicit statuses, import preview and idempotent updates are essential. | Test duplicate names, absent pupils, blank rows, invalid marks and corrected/repeated imports. |
| 4 | **Boundary scores are placed in inconsistent groups.** | Overlapping written ranges and rounding can turn a value just below a boundary into the displayed boundary. | Use non-overlapping exact comparisons; 40 is consolidation and 70 extension under this proposal. Version the rule. | Automated edge tests plus teacher comprehension testing of near-boundary displays. |
| 5 | **AI attributes a teacher correction to the pupil or overstates a cause.** | Marked papers mix handwriting, ticks, crossed-out work, annotations and sometimes incomplete reasoning. Image quality adds ambiguity. | Preserve image evidence and original marks; show alternatives and require teacher confirmation. | Language/handwriting-stratified annotated scripts; measure false attribution and unsupported findings. |
| 6 | **Temporary review bands become permanent ability labels.** | A convenient whole-exam category can be reused for every topic even when a pupil’s skill profile differs. | Group by specific need; allow cross-band membership and regroup after checks. | Follow pupils across several topics and examine whether proposed groups match teacher-reviewed evidence. |
| 7 | **A selected scan sample is reported as a whole-class weakness rate.** | Priority scanning deliberately oversamples lower scores; unchecked pupils have unknown needs. | Display evidence coverage and the observed-pupil denominator, including missing/unknown states. | Audit report denominators and compare the selected sample with an independently checked class-wide task. |
| 8 | **Materials use the wrong edition, school variant or language.** | Similar filenames and “Year 6” labels can conceal different publications; translation and programme status are separate. This research actually found a misleading DLP download label. | Filter by verified edition, variant, class language and target; display gaps instead of silent substitution. | Source/cover checks, qualified Chinese/Tamil review and school/class confirmation. See the source register for the rejected draft. |
| 9 | **The workflow stops at identifying an error rather than teaching and checking it.** | Findings, resources, teaching records and follow-ups can exist as disconnected tasks; an uploaded report alone does not document instruction. | Each approved group needs a learning target, pack, teaching record and distinct follow-up with assistance level. | Observe whether teachers can complete that sequence and whether follow-up evidence informs regrouping. |
| 10 | **Progress is overstated or official records are altered.** | Reusing the same questions, comparing unequal exams, ignoring absent pupils or replacing the original score can create apparent improvement. | Keep exam and follow-up records separate; show matched target/item conditions; do not claim causation or assign TP automatically. | Audit unchanged original marks, fresh checks, coverage and comparison conditions; evaluate effectiveness with a separate study design. |

## Why these are suitable for an FYP proposal

They can be converted into testable requirements without claiming that AI can read minds or replace teacher judgement. Some are mathematical/data-integrity properties that can be tested deterministically; others need teacher research, language review or a real-AI evaluation.

Suggested evaluation categories:

- **Functional correctness:** exact boundaries, missing statuses, import idempotency, scan queue persistence and preservation of original marks.
- **Evidence fidelity:** correct pupil/question linkage, clear origin, supported interpretation and teacher correction rate.
- **Curriculum/content quality:** all expected codes present, correct edition, correct arithmetic/units, valid diagrams and unique MCQ keys.
- **Language/variant quality:** qualified review of full packs in the intended Malaysian classroom language, not only translated titles.
- **Teacher usefulness:** task completion, preparation/review time, clarity of reports and willingness to use the workflow. Do not claim time savings until measured.
- **Learning evidence:** performance on distinct matched-target checks, with coverage and assistance recorded. This is not by itself a causal effectiveness study.

## Suggested concise research objective

> Design and evaluate a teacher-only Year 6 mathematics support workflow that preserves assessment records, links teacher-reviewed evidence to specific curriculum skills, proposes editable temporary learning groups and compatible teaching materials, and records transparent follow-up outcomes across SK, SJK(C) and SJK(T) settings.

For an achievable first implementation, distinguish **coverage of all school settings in the data model/research** from **classroom-ready content availability**. Full Chinese/Tamil pack validation remains a real work item; it cannot be replaced by an “all schools” claim.

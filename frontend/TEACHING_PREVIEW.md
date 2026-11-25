# TeachVision review version — 24 November 2026

The five pages are **Assessments, Analysis, Class & Group, Discover and Profile**.
They use plain bold titles, the flat TeachVision wordmark, white backgrounds,
matte titanium accents, steel-blue actions and white content cards. The old app screens and their
entry points have been removed. Existing local records and remote records have
not been deleted.

## Working flow

1. **Class & Group:** create a class and paste/import its roster. A class is the
   full roster; a study group is a selected set of pupils within one class.
2. **Assessments → Create assessment:** complete four separate pages:
   details/class/maximum mark/due date, question paper, answer scheme, then review.
   The question and answer pages accept typed/pasted text, files or photos.
   The top-left arrow returns one stage. Save & close preserves the draft stage.
3. The final action opens a confirmation dialog. Confirming locks the class,
   roster, question paper, answer scheme and maximum mark. Results, pupil reviews
   and due date remain editable. Confirmed assessments cannot be reopened as drafts.
   Existing completed records without a due date show **Set due date**; no date is
   invented for them.
4. Open a completed assessment and choose **Enter / edit results**. Select manual
   marks or paste/import on the separate results-method page. Review identity
   matches and validation errors before applying an import. Missing/absent is not zero.
5. Open pupil work from either Assessments or Analysis to attach marked work,
   run AI review and save the teacher's decision on the same screen. Below 40%
   requires a scan of marked work and teacher review. From 40% to below
   70%, use consolidation needs; from 70% use extension needs. Scanning is optional
   for these two bands and teachers can enter weakness remarks. AI suggestions
   require confirmation against readable work and mapped curriculum skills.
6. **Analysis:** choose Assessment, Class or Study group. The dashboard remains
   visible without results: missing values show a dash. Scope, review coverage
   and the next action appear before recorded learning needs. Expand **Score
   charts and trends** or **Learning-needs heatmap and evidence** for secondary
   detail; empty charts and grey cells do not imply mastery. Confirmed assessments
   can be selected before marks are entered; drafts are excluded. View score-band charts,
   latest available scored result per pupil, and recorded learning needs. Class
   and group views combine only members' available results, normalised as percentages;
   the trend shows each assessment's available-result mean, not a matched gain.
   The main page includes a pupil/topic heatmap with learning-needs and follow-up
   views. Choose a topic to reveal its individual learning standards; tap recorded
   cells for evidence. Open an assessment for its pupil reports, detailed heatmaps,
   review coverage and suggested groups. Group drill-down filters to group members.
   Recorded-need rows open their pupil evidence. Teacher-recorded TP is labelled
   as latest judgements across assessments for the selected pupils, not an
   assessment TP or an average. Missing judgements differ from explicitly saved
   **Not yet determined**. Multi-topic assessment entry requires a TP topic choice.
7. Review the reasons and members before saving a suggested group. An overall
   mark alone does not identify a learning need. Pupils below 40% are excluded
   from group suggestions until their required scan is reviewed.
8. **Discover:** expand one of eight topics, then open a standard (for example
   3.1.1). All 38 standards have English and Bahasa Melayu content, with separate
   Teaching materials and Questions views. Teaching focus includes explanations,
   worked examples and classroom/problem-solving activities. Each standard has
   two short questions, one longer contextual question and a distinct follow-up.
   Materials are original TeachVision content mapped to the preserved curriculum
   research, not reproduced or ministry-approved textbook questions.
9. The top **Generate new worksheet** action compiles a draft from the Year 6
   question bank. Choose standards, language, question count and optionally a class
   or study group. It includes at least one question per chosen standard; it does
   not call an AI worksheet generator. Review/edit the draft before use.
10. Use the icon-only bookmark beside that action to open saved materials and
    individual questions. Material/question bookmark icons are on their detail
    pages. Assign a whole pack or a specific question to an entire class or a
    study group, with a confirmation dialog. Assigned work snapshots the actual
    recipients, questions and skill links.
11. Open a teaching plan, mark it taught, set a due date and record follow-up
    outcomes only for pupils checked. A whole-pack observation is not automatically
    applied to every skill. Historical assignments preserve recipients after group
    membership changes.
12. **Profile:** edit teacher details, choose school/language settings, open teaching
    records or the six-step, skippable tutorial. A guide offer appears until
    opened or skipped in the local workspace, and the guide is always reopenable
    from Profile. Its version is displayed for consistent study delivery.
    Guest users can sign up/sign in here.
    Account creation is explicit and separate from sign-in; password reset sends a
    real Firebase email when the service is configured.

## AI review status and recovery

The pupil screen shows preparation, sending/waiting, checking and saving. It
does not estimate provider progress or promise a completion time. Ready for
teacher review means the response has been checked and saved locally.

One request per pupil is shared across screens in the same workspace. A changed
input invalidates an older response. If AI responds but saving fails, keep the
workspace open and use **Retry saving results** without another provider call.
After a timeout or app restart, saved evidence is available for explicit retry;
an earlier server request may still be processing. This is not a durable server
job or a cross-tab/server-restart duplicate-request guarantee.

Stage timing logs contain metadata rather than work content or credentials.
Image-selection timing includes time in the picker. Client round-trip time is
not isolated upload or provider time. Live latency and teacher-labelled review
quality still require fictional-data evaluation; no speed improvement is claimed.

A subsequent bounded live synthetic smoke run is documented in
`docs/plans/teachvision-pilot-live-baseline.md` at the repository root. It is not
teacher-labelled accuracy validation. AI summaries are explicitly labelled as
drafts, and optional scans retain their teacher-review status.

## Home sections and dates

Home section titles expand/collapse their own rows in place, without right-arrow
buttons. Empty sections show a dash. Useful sections are My assessments, Needs
attention, Teaching plans, Due work and Assessment drafts. The saved scan section
and teaching-pack draft list are removed. Every assessment shows its original
creation date/time and its due date. The assessment due date is the teacher's
deadline to finish review and support. The due work section lists planned
follow-up checks with deadlines.

## Teacher-recorded TP — 15 November 2026

Assessment setup now lets teachers select topics, Standard Kandungan and Standard
Pembelajaran, with performance-descriptor references. In a pupil's work page,
choose **Review and record TP**, or open **Class & Group → class →
Teacher-recorded TP → pupil**. The Analysis dashboard shows TP separately from
marks and learning needs. Follow-up teaching records also provide TP review access.

Record TP1–TP6 or **Not yet determined**, with scope, curriculum reference,
descriptor, selected evidence, teacher, reason and date. Dated oral observations,
projects and other evidence can supplement saved work and checked follow-ups.
Topic/skill-group judgements and overall mathematics judgements stay separate.
Overall judgement requires the teacher to consider content, mathematical processes,
attitudes and values across learning, rather than use one test or average topic TPs.

Every reconsideration adds a history record. Marks, scan requirements and previous
judgements are preserved. The app never derives TP from percentages or AI findings.
These are local teacher records, not an official KPM reporting/submission system.
See [TP design and sources](../docs/specs/2026-11-15-teacher-tp-recording.md).

## Storage and limits

Teaching data is saved in this browser, separately for guest and each account.
Files use local binary storage. Signing in does not move guest work or provide
cross-device sync. Continue using the same address/browser to see existing work.
Old remote records remain untouched but their old UI is no longer exposed.
English and Bahasa Melayu materials work; Chinese/Tamil packs are not implemented.
AI scan review needs the running backend and internet/provider access. Teacher
confirmation is required for findings and teaching materials. No claim is made
that the prototype saves time or improves learning.

## Validation

Automated checks cover draft resume/back navigation, locked setup, exact score
bands, import validation, required reviews, scoped analysis, heatmaps, bookmarks,
question/whole-class/group assignments, follow-up snapshots and PDF exports.
Widget previews cover 320px and 390px phones and desktop layouts. These checks do
not substitute for live iPhone camera, Firebase account or AI-provider testing.

# TeachVision review version — 13 December 2026

The workspace has Assessments, Analysis, Classes, Discover and Profile. It keeps the TeachVision wordmark alone, compact headings, neutral cards and internal labelled status dots. The latest [implementation record](../docs/plans/teachvision-unified-marking-2026-12-13.md) identifies the build, actual checks and pending manual tests. Earlier assessment/HCI records describe historical builds.

## Accounts and saving

Teacher sign-in is required. Firebase Authentication preserves existing teacher identities. The local preview now stores private workspace snapshots and evidence in Supabase through the authenticated backend. Real synthetic-account save/photo/privacy checks passed before switching. Cloudflare/Render public hosting is still pending. See the [migration and cutover record](../docs/plans/teachvision-supabase-migration-2026-12-14.md). The footer reports Saving online / Saved online or failure. It opens storage details; it is not a manual Save button.

On first sign-in, this browser’s matching local account data and an unclaimed guest workspace are archived, available attachments copied, and teacher-created records migrated. Fictional examples and retired overall TP records stay outside the working data. Another account’s cache is not imported. Profile → Saved archives provides a read-only recent archive view. Original browser/origin data must be available to migrate; missing files cannot be recreated from metadata.

Reopen the workspace to load updates from another device. Conflicting revisions are rejected and local recovery copies retained. Offline editing and automatic archive restoration are not completed features. The app/API are still served locally; Supabase persistence does not publicly host the backend.

## Working flow

1. In **Classes**, create a roster and optionally study groups. A group contains pupils from its parent class.
2. In **Assessments → New**, complete Audience → Questions & answers → Review. Choose a class or study group, name, due date and topic/skills. The pupil audience is snapshotted. Add typed text, files or photos for the paper and scheme on the same page. Final confirmation locks setup. Older assessments with no skills have a one-time scope repair; saved skills do not need selecting again per pupil.
3. The optional **AI draft** creates new questions from the teacher’s description and confirmed recorded needs. Default ten; objective, subjective or mixed. Inspect and explicitly apply the draft; generation alone does not replace existing materials. This is separate from Discover’s existing question-bank compilation.
4. Open the assessment and **Mark pupil work**, or choose a pupil from its list. One form contains an AI assessment summary, one or two brief teacher checks, the teacher’s observations, marks/partial credit, correct-answer selection, question count and work photos. At below 40%, a photo is required; at/above 40%, optional. Absent and unmarked remain separate. Bulk class marks/import remains a secondary action.
5. **Save judgement** stores inputs before AI processing and opens the assessment’s Analysis page. The draft proposes one TP for its combined saved skill group and potential learning needs. It never automatically confirms TP or changes marks. A percentage, correct count or Yes answer does not establish TP6.
6. In Analysis, check the notes/work and AI draft, change TP/reason if needed, select supported misconception-book entries and **Confirm judgement**. Unselected suggestions are not published as confirmed needs. Unreadable work cannot be confirmed as a supported TP judgement. Source references and evidence snapshots are attached automatically; no repeated edition/page or separate evidence form is required.
7. Analysis retains scoped scores, evidence, heatmaps and historical TP records. No recorded need does not imply mastery, and missing/absent marks are not zero. Detailed methodology remains available without a long introductory warning.
8. At the bottom of **Classes → class details**, select an assessment to open that assessment’s Analysis. Whole-class and study-group assignments remain associated with the parent class.
9. Assessments uses search, status/class/group filters and sorting. Wide rows show metadata horizontally; phone rows wrap. **My assessments · Due soon N** counts incomplete assessments due within seven days. **What to do next** lists pending actions. Standalone Teaching plans and Due work sections are hidden pending further research; historical records remain stored.
10. Discover retains bilingual curriculum materials, bookmarks and worksheet compilation. Profile contains teacher details, account actions, settings, the short guide and saved archives. Blank accounts no longer receive a fictional default teacher identity.

## Testing boundaries

Use fictional records for evaluation. Automated tests verify software behaviour, not teacher usability, TP validity or AI accuracy. Actual teacher/browser sign-in and migration, iPhone upload/camera/preview/zoom, screen readers, source readability and teacher judgement quality still need manual checks. Free-text de-identification is best effort; photos can contain identifiers. Existing PDF font warnings require export inspection.

Firestore is used for bounded chunks because the configured storage bucket does not exist. Workspace snapshots are limited to 8,000,000 UTF-8 bytes, individual files to 10 MiB, and AI requests to eight pupil images / 25 MiB total attachments. School-scale capacity, retention and cost have not been validated. No public hosting or billing configuration was changed.

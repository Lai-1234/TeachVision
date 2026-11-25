# TeachVision: improve the original app incrementally

User direction: "i dont want all of it changed ... improved based on the old app".
This supersedes the earlier preview navigation. Keep the established app structure
and functional entry points, then add the agreed marks-to-support workflow.

Later layout refinement: keep the Snap main page as clickable record/task
sections. Remove the promotional hero, repeated information buttons and long
empty-state prompts; an empty section displays a dash. Keep **Create assessment**
visible beside **My assessments** rather than hiding all primary actions in a
menu. Original scanner/worksheet access and sample-data actions remain in the
secondary **+** app-bar menu. Section headers open their full list even when empty.
The main overview uses no right-arrow icons on headings or record rows; the text
and row remain clickable, and the visible Create assessment action is retained.
Keep the five original sections and all existing workflows. Saved cloud scans
reuse the original live read-only query and open the original pupil result list.

## Feature continuity

| Original section | Retained functionality | Added improvement |
| --- | --- | --- |
| Snap | Original assessment scanner, saved scan assessment list, AI worksheet generator | Original-style educator hub with manual/CSV marks, selected work review, outstanding tasks, My assessments |
| Analysis | Existing overall/per-assessment student performance, topic comparison, question difficulty and question heatmap | Evidence-linked skill heatmap, teacher decisions, review coverage, groups and follow-up outcomes |
| Class | Saved class/pupil management and existing-class import | Local teaching rosters, school/language overrides and temporary skill-based groups |
| Discover | Original searchable/filterable question bank and teaching strategies | English/Malay editable research packs, answer keys and follow-up slips |
| Profile | Teacher identity and sign-out | School/material-language settings, records export, storage information and teaching records |

The five bottom tabs now match the original order: Snap, Analysis, Class, Discover,
Profile. The original full app shell remains available through the menu. Account
email is retained in the new Profile. Original nonfunctional profile settings are
not being represented as newly implemented preferences.

## Corrections made during review

- Restored direct access to the original tools within their familiar sections,
  instead of requiring navigation through a previous-workflow page.
- Original question heatmap now uses explicit recorded answer results. Missing,
  malformed and conflicting results stay unknown/grey, rather than defaulting to
  green. Correct and incorrect retain their familiar colours.
- Original Discover filters wrap on a 320px phone instead of overflowing.
- The assessment list now has a back button when opened from Snap.
- The offline original resource bank is available in the guest Safari preview.
  Its existing English content is identified as English in the Malay entry point.

## Data boundaries and remaining work

Existing saved scans/classes continue using their original Firebase paths and
authentication. New marks, evidence, groups and teaching records still use the
device-local prototype storage. Source labels distinguish these views; existing
scan records are not automatically mixed into the new assessment overview.
Class import copies stable pupil IDs for use in the local workflow; it is not
two-way class synchronisation. No cloud records were written/deleted by this review.

Keep teacher marks, reviewed needs and follow-up outcomes distinct. Unknown cells
must stay unknown. Grouping is teacher-confirmed and internal percentage bands
are not official grades or TP. A high overall mark does not establish mastery of
every skill. A multi-skill pack follow-up is not evidence for every pack skill.

A unified longitudinal pupil dashboard, cloud synchronisation and the full Year 6
pack/content library remain unfinished. The existing English bank has not been
reclassified as a fully research-validated bilingual curriculum library. This
review verifies continuity and workflow behaviour; it is not a classroom efficacy
study or a sign-off of every legacy content item.

## Verification

Flutter analysis is clean and all 30 app tests pass. Tests include the original
tab order; scanner, saved-assessment, analysis, class and worksheet entry-point
navigation; original offline bank on a 320px phone; honest question-grid states;
and the complete marks/review/group/teach/follow-up path in English and Malay.
Cloud entry-point routing is exercised with stand-in pages, without making live
Firestore writes. Existing cloud scanner/class CRUD is retained, not represented
as revalidated against a live signed-in account during this review.

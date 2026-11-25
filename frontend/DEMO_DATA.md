# TeachVision demo workspace

The app now adds a fictional workspace once per local teacher workspace. Refresh
the running preview to load it. Existing classes, assessments, settings, profile,
bookmarks and teaching records are preserved. Demo classes and assessments have
`Demo` in their names; the header says `Demo data included`.

## Contents

- Three SK Year 6 classes: 6 Amanah, 6 Bestari and 6 Cemerlang; 20 fictional pupils
  each. Bestari uses Malay materials; the other two use English.
- Nine assessments: six with results, one confirmed and awaiting results, and two
  resumable drafts at different setup stages. Confirmed setup remains locked.
- The six scored assessments contain 111 marks, six absent records and three
  unmarked records. They include genuine zero, full marks, exactly 40% and 70%,
  and different maximum marks. Missing results never become zero.
- Recorded learning needs across all eight curriculum topics, including teacher
  remarks, pending scan suggestions and teacher-confirmed findings.
- 27 openable marked-work references, using eight synthetic English/Malay image
  samples. Examples cover fraction division, percentages, coordinate scales and
  an intentionally pale page that needs replacement. These are selected-question
  extracts, not complete pupil scripts.
- Twelve temporary study groups, each linked to a class, assessment and specific
  learning standard. Members below 40% in the linked assessment have a dated,
  completed sample scan review. Other below-40 pupils remain pending.
- Eighteen teaching assignments: twelve to groups and six to whole classes.
  Both complete packs and individual questions are represented, with unstarted,
  taught, partially checked and checked work.
- Twelve dated follow-up checks containing mixed support, improving and ready
  observations. Some pupils are checked again; a partial check does not erase
  other pupils' earlier records.
- Twelve reviewed demo material packs, six bookmarks (materials and questions),
  and a detailed fictional teacher profile. Discover retains its existing English
  and Malay materials for all 38 standards.

Dates are relative to the day of first installation and are then saved. There
are past deadlines, today's deadlines and upcoming deadlines. Refreshing does
not shift the dates, duplicate records or reset edits made to demo records.

## Explore it

1. **Assessments:** open an assessment or resume one of the two drafts. Expand
   Needs attention, Teaching plans and Due work to see pending tasks.
2. **Analysis:** switch Assessment, Class and Study group. Class views combine
   available marks from both scored assessments. Scroll to the heatmap, switch
   Learning needs / Follow-up, select a topic and open a recorded cell.
3. **Class & Group:** switch Classes / Study groups and open a target to see its
   pupils and assignments. Assign another material or individual question.
4. **Discover:** browse standards in either language or open the bookmark symbol.
5. **Profile:** inspect or edit the fictional teacher details.

All marks, pupils, findings and outcomes are invented. Scan findings are
prewritten examples; installation makes no AI request. Follow-up observations
and assessment means demonstrate the interface and do not establish learning
improvement or time savings. Data and sample files are stored on the current
device/browser under its workspace; they are not uploaded to Firebase.

## Verification

`flutter test test/demo_data_test.dart` checks links, score bands, scan/group rules,
chronology, file bytes, scope isolation, preservation of existing work, one-time
installation, failed-save retry and navigation through all five tabs in English
and Malay at phone and desktop widths. Preview screenshots are written to
`build/demo-preview/`.

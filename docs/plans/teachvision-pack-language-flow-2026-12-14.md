# Teaching pack language, pupil pages and access — 14 December 2026

The imported library mixed English tasks with BM summaries and hid the lesson
behind preparation panels and eight collapsed components. Teachers had to find
and understand “Review and mark ready” before an assignment button appeared.

The working flow is now:

1. Discover → Browse teaching packs → choose a Year 6 lesson.
2. Use with my class → select a whole class or study group → confirm the content
   check. This saves an assignment snapshot and creates its assessment together.
3. Start lesson opens a pupil view: Learn → See examples → Practise → Check
   understanding. It contains illustrated explanations, worked steps and paper
   tasks. Teacher answer keys, preparation and marking actions are excluded.
4. Finish lesson returns to the teacher page. Check pupil work opens the linked
   assessment for marks, working and teacher-confirmed judgement.
5. Pupil progress and Next steps support targeted help and a fresh reassessment.
   Marks do not automatically establish mastery or TP.
6. Assessments now has an Applied packs shortcut near the top. It opens the class
   assignments directly, with a separate Opened tab and access to the library.

Pupil use is teacher-led in class, by projection or through printed/PDF pages.
This change does not create student sign-in, independent online submissions or
automatic marking of the practice worksheet.

## Language and content

- All 38 standards have separate bundled English and BM editions in
  `frontend/assets/teaching_packs/year6/editions.json`, each with 380 question
  prompts. The Settings language selects one edition throughout the module.
- Pack generation also uses Settings. The second language dropdown in Discover
  and the pack form was removed.
- Original Obsidian files and all 47 preserved source files remain unchanged.
  The original English questions/answers remain in `library.json`. New pupil
  explanations, worked steps and BM translations are AI-assisted drafts.
- New native diagrams cover place value, fraction bars, number lines, comparisons,
  method steps, circles, polygons, coordinates and pie charts. Their labels use
  the selected language, including PDF exports; English text embedded in old
  illustrations is not reused in the BM reader.
- A learning goal and reminder accompany the lesson. Numbered question cards and
  worked steps replace a page of closed text sections. The teacher guide retains
  editable material, source notes and separate answer keys.
- Existing saved assignments and results are not overwritten when changing
  languages. Older, edited or AI packs can be translated using the authenticated
  `/translate-teaching-pack/` endpoint. It accepts teaching strings only, checks
  output counts and numerical tokens, and rejects incomplete translations. A
  language failure offers Retry instead of displaying mixed-language fallback.
- Translation is a display copy until explicitly used in a new assignment or edit.
  Bundled library editions need no live AI request to open.

## Principal files

- `pack_module_page.dart`, `pack_lesson_reader.dart`, `pack_flow_guide.dart`: class
  action, pupil-only lesson view, simple stage navigation and teacher workflow.
- `pack_library.dart`, `pack_language.dart`, `pack_module_form.dart`,
  `year6_discover.dart`: single Settings language, library loading and safe display
  copies for saved packs.
- `pack_visual.dart`, `pack_diagram.dart`, `pack_module_pdf.dart`: responsive native
  diagrams and language-specific printed pupil pages.
- `assessment_home.dart`, `pack_activity.dart`: upper Applied packs shortcut and
  full assignment listing.
- `backend/teaching_pack_translation.py`, `backend/main.py`: authenticated
  translation endpoint; `render.yaml` release `teaching-packs-v3`.
- `scripts/prepare_pack_editions.py`: cached offline drafting, separate editions,
  arithmetic and structural checks. The checked-in editions are the release data;
  rerunning AI generation is not guaranteed to reproduce wording exactly.

## Verification and limits

Flutter checks cover both languages, all 38 paired packs, question numbers and
marks, assignment snapshots, live language switching without altering records,
the direct class action, pupil-only lesson completion, top shortcut navigation,
and 320 px at 200% text, 390 px and 1440 px layouts. Readable-font screenshots
were inspected. BM PDFs for place value, fractions, polygons, circles, coordinates
and pie charts were rendered and inspected. Sources were compared by SHA-256.

Backend checks cover authentication, bounds, incomplete translation, numerical
drift and the existing generation and workspace contracts. Deployment identifiers
and final actual test results are recorded below after verification.

Automated checks establish behaviour and catch some mathematical errors; they do
not establish teacher usability, translation fluency, AI accuracy or curriculum
approval. A Year 6 teacher should review the wording, model explanations, accepted
methods and suitability for the particular class before using a pack. Physical
iPhone/Safari, projector use, printing and screen-reader behaviour still need
manual classroom/device testing. Mastery and TP remain teacher-confirmed.

Final local results: Flutter analyzer reported no issues; the full Flutter suite
passed 138/138 tests; `python -m pytest backend -q` from the repository root passed
96/96 tests. The expanded seven-test language/flow suite also passed with real
font screenshots. The production web build succeeded with SHA-256
`7a12bb0817d8e035314dd92238d97e4ec1149a27736c7426a50593dc6879f6ba`.
Secret checks found no configured private keys in 538 source/build files and no
matches in the final 79 deployment files. All 47 original/preserved source hashes
matched. The obsolete PWA flag produced a Flutter deprecation warning; it did not
prevent a successful build.

Published source commit: `18c23bd`. Cloudflare deployment:
`58908424-3f60-4c0b-b42a-0c7a30257d49` at
https://teachvision.teachvision-deployment.workers.dev.
Live `version.json` and downloaded JavaScript matched the build above, and the
deployed language asset matched the local release bytes (38 EN and 38 BM packs).
Render reported `teaching-packs-v3`. An authenticated live translation returned
HTTP 200, retained the supplied numerical tokens, and returned BM wording. The
unsigned request returned 401 and the frontend CORS preflight returned 200.
Verification used a synthetic account which was removed afterward; it performed
zero workspace writes. No real teaching records were modified by the live check.

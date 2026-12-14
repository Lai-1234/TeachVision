# Full lesson content and visual audit — 14 December 2026

The teacher plan already allocated 60 minutes, but the four-stage pupil reader
exposed only a short explanation, examples and a few questions. Its place-value
cards also had different heights. The visible content did not adequately explain
how to teach a full lesson from the pack.

## Resulting lesson

All 38 library packs, in English and BM, now expose seven stages with a suggested
pace:

| Stage | Minutes | Pupil activity |
| --- | ---: | --- |
| Warm up | 5 | Existing diagnostic questions and an explanation to a partner |
| Learn | 10 | Visual model, three exploration steps and two concept checks |
| Guided practice | 10 | Two worked examples, two new attempts and a support hint |
| Partner activity | 12 | Alternating roles, three practical steps, a deliverable and two checks |
| Independent practice | 13 | Core worksheet, with optional extra practice and a reasoning challenge |
| Check understanding | 7 | Existing independent assessment and working |
| Exit check | 3 | One new question and two reflection prompts |
| Total | 60 | Suggested teaching pace |

There are 380 additional question prompts per language across the library, with
teacher answers. New activities are AI-assisted drafts with structural, numerical
consistency and some exact-arithmetic checks. The original assessed questions,
marks, pupil records and separate reassessment questions are preserved. Supplemental
activities carry no new assessment marks. Existing assignments keep their stored
snapshots; unedited library display copies can use the expanded pupil reader.

The duration is labelled “Approx. 60 minutes”. Teachers can choose fewer tasks or
allow extra time. The timing includes discussion, practical work, independent
responses and feedback. Actual pacing remains to be measured with a Year 6 class.

## Layout and all nine visual types

- Place value: one table with shared header and digit rows, equal columns and
  aligned borders; a two-column place/digit table on narrow screens and at large
  text sizes. The first lesson includes the ten-millions position and a check on
  writing 10 000 000.
- Fraction bars: equally sized wholes, clear equal-part guidance, and reduced
  duplicate labels.
- Number lines: marker centres align with the mathematical range; repeated numeric
  labels are removed. Endpoint labels use proper PDF layout.
- Comparison bars: quantitative bars and an explicit common zero range replace
  progress indicators.
- Method steps: numbered, readable methods within the shared visual card style.
- Circles: centre O, radius r and diameter d labels, matching legends and a
  construction/scale note.
- Regular polygons: a side-count annotation, regular geometry and a scale note.
- Coordinates: numbered axes, axis names, point letters and an orthogonal route;
  the screen and PDF use the same annotation data.
- Pie charts: proportional sectors, letter references and quantity/percentage
  legends that do not depend solely on colour.

Stage cards have shared dimensions on desktop and short labels that avoid broken
words. A compact schedule menu replaces a grid of crowded buttons on phones and
at larger text sizes. Main page spacing, typography and Back/Next placement are
consistent between stages. Teacher answers remain outside the pupil-only view.
Each stage can be printed with its suggested time; assessment marks appear on
the assessment stage, while teaching tasks remain ungraded.

## Files and checks

The principal changes are `pack_lesson_reader.dart`, `pack_lesson_plan.dart`,
`pack_lesson_timeline.dart`, `pack_place_value.dart`, `pack_visual.dart`,
`pack_visual_labels.dart`, `pack_diagram.dart`, `pack_module_pdf.dart`,
`pack_module_page.dart`, `pack_library.dart`, `pack_language.dart`, the bundled
`editions.json` and the offline authoring tool `scripts/expand_pack_lessons.py`.
No database migration is required.

Verification covers all 38 language pairs, preservation of original question and
mark data, seven-stage navigation, suggested durations summing to 60, supplementary
answer keys, and printed teaching/assessment separation. All nine visual types
were rendered in both languages at 320 px with 200% text, 390 px and 1440 px.
Chart checks also cover uniform table columns and digit-row alignment, correct
number-line marker position, regular polygon side lengths, and coordinate/pie
annotations. Eighteen PDF visual variants and bilingual activity answer keys
were exported; rendered PDF and screen samples were inspected.

The full Flutter suite passed 196 tests. The backend suite passed 99 tests,
including all-library supplement integrity and rejection of changed translation
numbers and incorrect unit-bearing arithmetic. Analyzer reported no issues.
The final focused rendering/flow suite was rerun after the label refinements.

These checks do not establish usability, language fluency, mathematical or AI
accuracy for every response, or curriculum approval. A teacher should review the
drafts and trial the lesson pace. Physical iPhone/Safari, screen-reader use,
projector readability, tools for geometric construction and actual classroom
printing still require manual testing. Final deployment identifiers follow once
the hosted files have been verified.

Final focused results: 65 rendering/flow/PDF tests passed after the compact-label
and chart-label refinements. All 380 supplementary prompts were compared with
their pack's existing questions; there were no identical prompt repeats.
The final production build succeeded with JavaScript SHA-256
`6999517f88d2696b63348da632835a5883406782a83db53ae937608e82c25b78`.
Source secret scanning covered 469 files with no matches; the original and
preserved sets of 47 source files still match their recorded SHA-256 digests.

Published code commit: `f78089f`. Cloudflare deployment:
`38293de7-8c17-444a-a45d-1a6b4ee5ad73` at
https://teachvision.teachvision-deployment.workers.dev.
Live verification confirmed that `version.json`, the downloaded JavaScript hash
and the expanded library bytes match the local production build. Both deployed
language editions contain all 38 expanded lessons, each with a suggested timeline
totalling 60 minutes. Verification performed zero workspace writes. Final build
asset scanning covered 79 files and found no configured private keys. No backend
behaviour or database schema change was required for this release.

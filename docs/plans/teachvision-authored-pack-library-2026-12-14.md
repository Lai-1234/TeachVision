# Authored Year 6 library import

The requested Obsidian folder was copied intact into
`resources/teaching_packs/year6`. All 47 files match the original SHA-256 values.
The source build script is preserved for provenance and was not executed.

`scripts/import_year6_teaching_library.py` structurally converts the source JSON
and lesson metadata into `frontend/assets/teaching_packs/year6/library.json`.
Coverage matches the project's 38 Year 6 learning-standard IDs. The imported
questions and answers remain verbatim, including all 380 prompts. Five original
illustrations are bundled alongside the catalogue. Source Markdown, source code
and the supplied validation report remain in the preserved resource folder.

Discover offers Browse teaching packs with topic groups and search by title or
SP code. Opening a pack saves a personal working copy and records it on
Assessments. Existing opened copies are reused so teacher edits survive reopening.
The same teaching-pack workspace supports editing, teacher review, assignment,
marking, skill-specific progress, targeted support and reassessment. Assignment
uses the source's two-item assessment and four-mark suggested scheme. AI
regeneration asks for a class or group if the imported lesson has no audience.

The library is labelled as English teaching tasks with short BM explanations.
Source scope and preparation are retained, including the 8.2.1 interpretation
caution. Lesson activities total 60 minutes and reassessment is explicitly later.
A complete lesson is a teaching draft and requires teacher checks for accuracy,
pacing, language and classroom suitability. The supplied report's automated
checks are preserved as source evidence, without claiming classroom validation.

Verification includes all 38 packs loading, preserving exact question/answer
pairs, round-trip save/reload of 38 assignments and assessments, four-mark totals,
search/reopen at phone and desktop widths and an exported PDF containing the
source fraction-bar illustration. All 131 Flutter tests passed before publication.
The import-specific Python check passed. Physical iPhone sharing/printing and
classroom evaluation remain manual checks.

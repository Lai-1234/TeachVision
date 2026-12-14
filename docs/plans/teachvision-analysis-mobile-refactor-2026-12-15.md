# Analysis mobile refactor
15 December 2026

## Delivered
Completed assessments is centred immediately below the current assessment list. Show more remains available for additional current assessments.

Analysis follows the supplied layout. The selector shows assessment title above class and study group. The three analysis scopes use a segmented control with a vertical layout for enlarged text. One overview card contains average score, marked pupils, priority support and pending reviews. Priority support uses the existing below-40% rule. Pending reviews counts pieces of work, while the review destination also reports distinct pupils.

The completeness row opens automatically when unmarked work, missing required photos or pending reviews exist. Absences have a separate destination. A completion message requires existing work and no outstanding required records.

AI teaching summary retains generation, refresh, loading, error, retry, generated text, pupil evidence and group suggestions. Duplicate marks and missing-record information moved into the overview. Its attention filter remains the existing combined filter. The label is now ?Pupils to follow up?.

Learning needs displays skill code, description and distinct pupils over the actual scoped roster. The proportion describes recorded needs. All additional skills and their source evidence remain accessible.

Detailed analysis groups the existing heatmap, score charts and trends, teacher-recorded TP and assessment detail routes. Understanding these results opens contextual help with score interpretation, counting, photo requirements and the distinction between needs and mastery.

## Files
- frontend/lib/features/assessment/analysis_overview.dart
- frontend/lib/features/assessment/analysis_records.dart
- frontend/lib/features/assessment/analysis_ai_summary.dart
- frontend/lib/features/assessment/assessment_home.dart
- frontend/lib/features/mastery/tp_pages.dart
- frontend/lib/features/teaching/teaching_widgets.dart
- frontend/test/analysis_mobile_refactor_test.dart
- frontend/test/analysis_overview_test.dart
- frontend/test/assessment_setup_test.dart
- frontend/test/hci_layout_test.dart
- frontend/test/pilot_improvements_test.dart

The shared page body returns to its ordinary scrolling list after the assessment footer was moved into the list. TP embedding is optional and retains the existing panel for other callers.

## Verification
- Existing Flutter suite passed all 197 tests after fixing the enlarged-text segmented layout.
- Additional 17 tests passed. They exercise 320, 375, 390, 430, 768, 1024 and 1440 CSS-pixel widths in English and BM, all three scopes, unchanged serialized assessment records, missing work, missing photos, absences, complete records and centred completion navigation.
- Existing AI summary test exercised mocked failure, retry, loading and generated structured text.
- Backend suite passed 99 tests.
- Flutter analyzer reported no issues.
- Actual headless Chrome rendered seven after screenshots and two before screenshots with the same existing fictional fixture. Browser pages had no uncaught runtime exceptions.
- AI input, generation and pupil/group navigation methods were compared with the previous Git version and matched exactly.
- No backend, API, database, curriculum asset or teaching pack content files changed. Tests use local fixtures and have no production record writes.
- Production Flutter web build and Cloudflare verification are recorded below after publication.

## Screenshots
Actual Chrome screenshots are in output/analysis-mobile-2026-12-15.
- before-390.png and before-1440.png
- after-320.png, after-375.png, after-390.png, after-430.png, after-768.png, after-1024.png and after-1440.png

The screenshots use the existing complete fictional fixture in a local preview. They are not screenshots of a teacher account.

## Remaining manual checks
Physical iPhone Safari, VoiceOver, keyboard and zoom combinations need manual checks. Teacher task testing is needed to evaluate usability. Automated tests and these screenshots do not establish AI accuracy or classroom usability. Live AI generation was not invoked for this presentation change.

## Published release
Implementation commit is 09111ba on GitHub main.
Cloudflare version is a3c5c4ea-59fd-45b6-b452-e3bef02a5a1b.
Production JavaScript SHA256 is d30bde0f6fbc306cd03fb60b91c721ddcba3aaa3180fd5d47117b40e8b37bc5a.
The live version manifest and downloaded JavaScript matched the local production build using a fresh release query. The initial unqualified manifest request returned the prior cached release.
The public site is https://teachvision.teachvision-deployment.workers.dev.
Render continues hosting the existing API. This release contains frontend changes.

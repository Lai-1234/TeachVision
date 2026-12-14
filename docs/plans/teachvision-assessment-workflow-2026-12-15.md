# Assessment workflow release
15 December 2026

## Agreed behaviour
View results opens Pupil results. View analysis is an explicit separate action.
Save pupil record persists the record and stays on the pupil while the existing AI process runs. Previous pupil, Next pupil and View results require an explicit teacher action. Unsaved edits require confirmation before leaving. TP descriptors open from a question-mark control at TP judgement. Website addresses and source-reference details have been removed from the TP interface.

## Delivered components
- Assessment details shows one assessment name, class/group and pupil information, available structured question count, maximum marks and editable due date. Creation date and curriculum metadata are inside Assessment information. Assessment setup is collapsed. Marking is primary while pupils remain unmarked. Results is primary once marking is recorded, with marking still available. Absent pupils retain separate status.
- Marking reference opens a mobile bottom sheet or desktop side dialog over the form. It provides Questions only and With answers, original material access, options, question marks, answers, explanations and any explicit marking criteria. Existing PDF and image evidence can be viewed. Supported delimited TeX uses mathematical rendering.
- Structured questions are used only when the stored generated draft or teaching-pack assignment matches the saved question paper and scheme exactly. Edited or unstructured materials retain their original text and files. Independent text blocks are not paired by position.
- Explicit identical marking criteria are consolidated. Distinct criteria remain with each question. Generated answer explanations retain their own text and are not relabelled as marking criteria. Question-mark totals that differ from the configured maximum produce a warning.
- Marking shows marks and correct-answer counts before observations and remarks. Decimal marks and partial credit remain supported. Original observation wording and all three response values remain. Save stays visible, guards concurrent clicks and confirms success after persistence.
- Work evidence retains camera, upload, preview and removal. Retake and Replace actions retain the old attachment until its replacement saves. The interface distinguishes uploading, attached, optional, required missing and failure states.
- Pupil results shows every pupil in the original order with marks visible while collapsed. Expanded rows retain observations, remarks, evidence, processing/error status, AI suggestions and teacher TP confirmation. Filenames remain in photo details. Analysis retains existing charts, heatmaps, reports, learning needs and suggested-group functionality.
- Educational content, stored records, grading rules, AI prompts, API contracts and database schemas were preserved. No production pupil data was used for testing.

## Changed files
Core presentation:
- frontend/lib/features/assessment/assessment_pages.dart
- frontend/lib/features/assessment/assessment_marking_page.dart
- frontend/lib/features/assessment/combined_review_card.dart
- frontend/lib/features/mastery/tp_widgets.dart

New shared views:
- frontend/lib/features/assessment/assessment_reference.dart
- frontend/lib/features/assessment/pupil_results_page.dart

Tests:
- frontend/test/assessment_flow_refactor_test.dart
- frontend/test/assessment_workspace_test.dart
- frontend/test/demo_data_test.dart
- frontend/test/hci_dashboard_test.dart
- frontend/test/tp_workflow_test.dart
- frontend/test/unified_marking_test.dart

## Verification
All 226 Flutter tests passed. The new checks cover preserving unsaved fields while opening/closing the reference, protecting edits before pupil navigation, explicit next-pupil navigation during AI processing, preventing duplicate saving, safe structured-content matching and stale-content fallback, shared/distinct marking criteria and original data preservation.
The existing tests cover import/manual marks, absent/unmarked status, decimal and zero marks, evidence requirements, persistence failures, AI retry and teacher confirmation, scoped Analysis and teaching groups.
All 99 backend tests passed.
Actual headless Chrome rendered Assessment details, Mark pupil work and Pupil results at 320, 375, 390, 430, 768, 1024 and 1440 pixels. All 21 captures completed without uncaught browser runtime exceptions. English/BM and enlarged marking layouts are also exercised by the existing widget tests.
Screenshots are in output/assessment-flow-2026-12-15, named details-WIDTH.png, marking-WIDTH.png and results-WIDTH.png. These use the existing complete fictional fixture in a local preview. No new reference mockups are presented as live teacher-account screenshots.
The analyzer and production build are recorded below after the final check.

## Remaining verification
Physical iPhone Safari keyboard/safe-area behaviour, real camera/file picking, live cloud upload failures, VoiceOver and teacher task timing need manual testing. PDF previews depend on the platform renderer. Unstructured historical papers remain readable original documents rather than reconstructed question-answer pairs.
Automated success does not establish classroom usability or AI accuracy. Live AI content generation was not required for this UI release.

Final static analysis reported no issues. After the 226-test full run, all 13 focused workflow tests passed, including an additional TP help test verifying TP1?TP6 remain accessible and website addresses are absent.

## Published build
Implementation commit 608de61 is pushed to GitHub main.
Cloudflare deployment eaa5450f-9359-49a0-b196-28ed297de22e completed successfully.
Production JavaScript SHA256 is 03a82a8d5335b057ec6a31d8a9e584568b256ebc6292310c89b76f7f6602231a.
The live manifest and downloaded JavaScript matched the local release build.
Public app https://teachvision.teachvision-deployment.workers.dev
The existing Render backend continues serving the API.

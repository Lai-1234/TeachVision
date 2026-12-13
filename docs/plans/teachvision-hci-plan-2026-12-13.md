# TeachVision HCI improvement plan

Status: implemented with manual/device checks pending; see [actual results](teachvision-hci-results-2026-12-13.md). Prepared 13 December 2026 after source inspection. The user's scores are heuristic observations, not measured baseline results or verified WCAG failures. The uncommitted 12 December assessment refresh and its evidence record are preserved. Subsequent user instructions supersede the original visual defaults: wordmark only, no coloured side strips, internal labelled status dots, 22px page headings, and bottom-centred local-save feedback.

## Goal and boundaries

Help a returning teacher see performance, outstanding work and the next action with less reading and scrolling. Retain the brand, useful visual symbols, three-stage setup, class/group audience, teacher-reviewed question generation and existing functions. Use compact task-based layouts rather than large decorative introductions on frequently visited pages.

Preserve exact marks, absent/unmarked states, scan thresholds, teacher confirmation, confirmed needs, TP descriptors/evidence/history and unchecked follow-up pupils. Do not introduce automatic TP, cloud sync, invented trends, AI accuracy claims or questionnaire/interview changes. Test with fictional data.

## Findings confirmed in source

- `teaching_workspace.dart` renders branding, onboarding offer, then a separate storage/demo row before page content; Classes has a two-line mobile label.
- `teaching_widgets.dart` uses 20px page padding, 22px after headings and 90px bottom padding, plus nested card padding. Review the actual safe-area need before reducing bottom space.
- `assessment_home.dart` adds a large workflow hero and a separate creation row; list rows prioritise creation timestamps and place due dates on a second row below 650px. Rows already respond to taps but lack a trailing affordance/progress.
- `analysis_overview.dart` puts a long interpretation card before the metrics; `_stat` uses constrained widths inside a Wrap. Charts, trends and detail disclosures already exist: refine their hierarchy rather than duplicate them.
- `ScopedAnalysis` averages the latest available scored result per pupil; those scores may come from different assessments. Historical confirmed needs may persist. Missing marks are not zero. Current required-review counts are pupil-assessment work items, not necessarily unique pupils.
- `ClassAssessment.completedAt` is set when setup is confirmed. It does not mean grading or review is complete. Never use it to label an assessment Completed.
- `TeachingStore` persists to scoped browser/device preferences. Demo records and teacher-created records can coexist. No cloud synchronisation status is justified.

## Implementation sequence

### P0: shared layout, truthful feedback and hierarchy

1. Establish spacing/type/component tokens in `app_theme.dart` and reusable `teaching_widgets.dart`: 4/8/12/16/24/32 spacing; 16px mobile page padding; headings 24–28px, sections 18–20px, body 14–16px, supporting text 12–14px; 12–16px card radii; 48px default touch controls. Compact appearance must not reduce hit areas or cap text scaling. Migrate shared chrome first, then apply consistently to assessment, class/group, Discover and Profile pages.
2. Use one compact workspace toolbar: small existing logo, page identity and a labelled storage affordance. Avoid duplicate page headings. Normal state is Saved locally; saving is Saving locally…; failures stay prominent with Retry and readable details. Explain in an accessible sheet that data is in this browser/device and is not backed up/synced. Do not infer Offline from local saving or display Synced. For AI/network requests report the actual request outcome, timeout and explicit retry; keep existing work on failure, with no fake percent or automatic retries.
3. Move the optional guide offer to a dismissible, compact invitation; keep the tutorial reachable in Profile. Replace the recurring home hero with a compact actionable summary. Keep large illustrations for onboarding/empty states where they aid understanding.
4. Keep five destinations with labels Assessments, Analysis, Classes, Discover, Profile (and tested Malay equivalents). Study groups remain within Classes with a clear internal entry. Target 64–72px navigation before OS safe-area inset, adjusted for text size. Preserve labels, icon/shape selected states and tab position; use a rail on sufficiently wide layouts. At narrow widths/large text, allow a taller accessible layout instead of clipping labels or forcing tiny fonts.
5. Label demo state truthfully: Demo records present in mixed workspaces, Demo mode only when showing exclusively fictional records. Add a clear demo/teacher-record view selector to Assessments and Analysis and visibly tag examples. Default to teacher records when they exist, otherwise examples with an explicit label; never delete records or silently combine demo data into teacher analytics. Explain the distinction in the status sheet.

### P0: Analysis as an actionable dashboard

Order: compact scope selector → result metrics → concise review alert/action → most common recorded support needs → expandable charts/evidence/method.

- Equal-width responsive metric tiles: Average score, Pupils with marks, Pupils needing review, Pupils in the priority support band. Use two columns when content fits, four on wide screens, one at narrow/large-text layouts; no rigid card heights.
- Average score: retain current calculation, name the selected scope, show sample size and latest available marks when aggregating across assessments. Details explain that latest means the current existing creation-date ordering, not a new claim about when each pupil was tested.
- Marks coverage: X/Y pupils with marks; absent/unmarked shown separately in details. This is marks coverage, not AI completeness or mastery.
- Review workload: N unique pupils need review, M pieces of work. Include required below-40 work and already-produced AI drafts awaiting review; do not imply optional unscanned work above the threshold is mandatory. Separate those categories in details and route to the relevant filtered review list.
- Support count: explicitly based on the existing priority score band, separate from teacher-confirmed learning needs and TP. Tapping opens those pupils/evidence; it is not a diagnosis.
- Always-visible short caution when relevant: Some pupil work has not been reviewed. Learning analysis may be incomplete. Keep the review count/action beside it; put full scope/method limitations under About these results. With no required review backlog, still distinguish optional/unreviewed coverage and absence of recorded needs from mastery.
- Show up to three Common recorded learning needs, ranked by distinct pupil count, with an evidence link and View all. Do not rename all recorded needs as misconceptions unless the underlying teacher-confirmed evidence establishes a misconception. Historical records do not imply a current unresolved diagnosis.
- Reuse existing trend charts under details. Label scores across assessments and per-assessment sample sizes; do not imply comparable difficulty, matched cohorts or learning gains. Show insufficient data when appropriate.
- No-data and partial-data states explain what is missing and offer Record marks or Review work without fabricating numbers.

### P1: assessment list and scalable access

- Header row: Assessments and + New; wrap when needed. Search under the header; status chips All/In progress/Completed, class/group and sort controls in a compact expandable filter area with active count and Clear. Search/sort/filter combine, preserve state on return, have useful zero-results feedback, and are tested with dozens of fictional records. Sort options: latest created, due soon and name; missing dates sort consistently after dated work.
- Tappable card: assessment name; parent class and saved group; explicit status; Marked X/Y and a labelled progress bar; separate required-review count; short due date and chevron. Keep creation timestamp and exact due time in details, and a deliberate due-date edit action there. Avoid nested overlapping tap targets.
- Draft: setup stage N/3, no misleading grading bar. Ready: setup confirmed with no marks. In progress: some marks/unfinished mandatory reviews. Completed: every pupil has a valid mark or explicit absent outcome, no unmarked pupils, and all required and awaiting reviews resolved. Display absent counts separately; a marked bar can be below 100% for an assessment completed with absences. Document/filter these derived states; completed does not mean all pupils achieved mastery or follow-up is finished. Handle empty rosters without division by zero.
- Card states include keyboard focus, hover, press, semantic action label, textual status and numerical progress; colour is supplemental. Keep existing home tasks (attention, plans, due work, drafts) reachable through compact counted sections rather than removing them.

### P1: responsive and accessibility verification throughout

- Verify at 320/360/390/430px, tablet and desktop widths, portrait/landscape, EN/MS, long class/group names, keyboard-open layouts, safe areas and browser text/zoom controls. 200% text must remain operable; standard pages must reflow at 320 CSS px without unintended horizontal scrolling. Necessary two-dimensional charts/tables need a contained scroll area and accessible text/list alternative.
- Measure actual foreground/background pairs, including selected chips, warning labels, inputs, focus and progress graphics. Target 4.5:1 normal text, 3:1 qualifying large text, and 3:1 meaningful UI/graphic cues against adjacent colours. Light decorative borders are not automatically failures; check their role.
- Use 44–48px or larger mobile touch areas as a project preference; verify WCAG's 24px pointer minimum/spacing exceptions on the actual rendered web app. Flutter logical dimensions alone do not establish browser conformance.
- Test keyboard order/activation, focus visibility and obstruction, screen-reader names/headings/selected states and meaningful progress/status announcements without repeatedly announcing every rebuild. Test VoiceOver on iPhone and one desktop screen reader. Do not claim WCAG conformance from screenshots or widget tests.

### P2: final interaction refinement

Preserve scroll/filter/tab state; polish empty/loading/error/saved states and low-key transitions. Respect reduced-motion preferences. Keep error recovery obvious and AI waiting cancellable where actually supported; describe a dismissed wait honestly if the backend call cannot be cancelled. Search/filter/sort are delivered with the P1 assessment component to avoid a second redesign.

## Files and validation

Primary files: `frontend/lib/theme/app_theme.dart`; teaching `teaching_workspace.dart`, `teaching_widgets.dart`, `workflow_visuals.dart`, `teaching_store.dart`; assessment `assessment_home.dart`, `analysis_overview.dart`, `scoped_analysis.dart`, `assessment_models.dart`, `assessment_pages.dart`. Extend shared components rather than scattering local sizes. Backend/model prompts need no changes for this layout plan. Data-calculation changes, if required for honest counts, must have regression tests and keep persisted evidence intact.

Before changes, capture a fictional baseline at the same sizes and record header/content height, scroll distance and task paths. Acceptance targets:

- At 390×844, default text and guide dismissed: Assessments shows New, search and at least one assessment's progress without scrolling; Analysis shows scope, first metric row and the review alert/action without scrolling. Treat these as targets to verify, not achieved results. At large text prioritise readable reflow over fitting above the fold.
- Measure and report header/intro height and scroll reductions against that baseline; do not invent a percentage saving in advance.
- Each metric/progress fixture covers empty, marked, absent, unmarked, mixed assessment history, required/optional review, duplicate pupil work and demo/teacher separation.
- Run focused widget/semantics/layout tests, the full existing Flutter suite, static analysis and release build. Run backend checks if backend is changed; do not alter AI behaviour merely to improve test scores.
- Manual checks: real Safari/iPhone, desktop keyboard and screen readers, actual contrast/zoom and upload/photo workflow. Keep any blocked checks explicitly pending.
- Teacher walkthrough with fictional tasks: locate an assessment, interpret its progress, identify pupils needing review/support, explain an incomplete result, and resume a draft. Record task completion, errors, time and scrolling; retain approved questionnaire/interview content. A successful build or automated test does not demonstrate usability or AI accuracy. Re-score HCI criteria only after observed evidence.

Deliver in reviewable stages: shared shell/tokens; Analysis hierarchy; assessment cards/filters; remaining shared-page consistency; device/accessibility verification and report. Update the implementation record with changed files, exact commit/build hash, screenshots, actual tests/results and remaining limitations. This plan itself changes documentation only.

## Accessibility references

- [W3C contrast minimum](https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum.html)
- [W3C non-text contrast](https://www.w3.org/WAI/WCAG22/Understanding/non-text-contrast.html)
- [W3C pointer target minimum](https://www.w3.org/WAI/WCAG22/Understanding/target-size-minimum.html)
- [W3C resize text](https://www.w3.org/WAI/WCAG22/Understanding/resize-text.html)
- [W3C reflow](https://www.w3.org/WAI/WCAG22/Understanding/reflow.html)
- [W3C focus not obscured](https://www.w3.org/WAI/WCAG22/Understanding/focus-not-obscured-minimum.html)

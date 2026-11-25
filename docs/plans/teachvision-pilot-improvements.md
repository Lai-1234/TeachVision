# TeachVision pilot improvements — approved implementation plan

Approved in conversation on 24 November 2026. Inspect the current local build, not historical proposals. Base commit: `418e187`, with existing uncommitted implementation retained. Teachers tested this build. No participant quotations, ratings, latency measurements or successful teacher rechecks are inferred.

## A. Findings

- `assessment_api.dart` calls the implemented `/review-assessment/` route in `backend/assessment_review.py`. This reviews already-marked work for tentative learning needs, not marks or TP. The active route has no separate OCR service.
- `PupilReviewPage` saves work from Assessments but restricts AI/review controls to Analysis. Results entry adds a method dropdown and Next step.
- TP forms, evidence selection, confirmation and append-only history already exist. Multi-topic entry selects only the first topic; Analysis does not explicitly distinguish roster filtering from cross-assessment TP scope; absent and saved-undetermined judgements have identical summary labels.
- The existing seven-card tutorial is reopenable from Profile, opens broad tabs and omits TP.
- Analysis shows charts and repeated summaries before review actions. Preserve its evidence, uncertainty and diagnostic-coverage safeguards.
- Lifecycle: picking/resizing → local storage → token/attachment reads → multipart request → backend validation/input preparation → provider → JSON/schema/reference validation → local save → teacher review. No stage baseline exists. Separate client send/body timeouts are not a completion target.

## B. Issue register

| Issue | Feedback and suspected cause | Smallest approved change | Priority / estimate | Dependencies and risk |
|---|---|---|---|---|
| PF01 | Teachers 1–2: inconsistent TP; scope and unset-state presentation vary. | Consistent labels, explicit roster/cross-assessment scope, no-record versus saved-undetermined, explicit topic choice for multi-topic entry. | P1; 1–2 engineering days | Shared wording; avoid implying overall or assessment TP. |
| PF02 | Teachers 1–2: confusing journey; review requires changing route. | Shared pupil review from both routes, direct manual/import actions, state-based next action. | P1; 1–2 days | PF04 coordination; preserve context and review gates. |
| PF03 | Teachers 3–4: need brief guidance; existing guide is lengthy and broad. | Six-step skippable/reopenable guide, once-per-workspace offer and contextual task help in English/Malay. | P1; 1–2 days | Final labels; avoid stale instructions and intrusive prompts. |
| PF04 | Teacher 5: long AI wait; bottleneck unknown. | Stage measurements, honest loading/errors, workspace single-flight requests, safe saving and explicit retry. | P1; 2–3 days | Mocked failures, later fictional live baseline; server may continue after timeout. |
| PF05 | Teacher 5: confusing, dense Analysis. | Scope, coverage and next action first; compact needs; expandable charts, heatmaps, TP and reports. | P1; 1–2 days | PF01/PF02; keep evidence and uncertainty accessible. |

## C. Order and interfaces

1. Establish regression fixtures and timing boundaries.
2. Implement TP scope clarity and navigation.
3. Complete shared AI coordination/loading/persistence before exposing review through both routes.
4. Simplify Analysis, finish guidance, run focused and full checks, then obtain teacher rechecks.

Keep the existing review endpoint/result contract and model/prompt/evidence checks. Coordinate by workspace/assessment/pupil with attempt and input identity. Reopened screens observe the same request; stale responses cannot overwrite newer inputs. Retain completed responses in memory when saving fails, allowing save-only retry. No automatic resubmission after uncertain timeout. Durable background jobs and cross-tab/server-restart idempotency are deferred by user choice.

## D. Acceptance and rechecks

| Issue | Functional acceptance | Teacher observation still required |
|---|---|---|
| PF01 | Independent topic/SP/overall records; explicit multi-topic choice; unset versus saved-undetermined; evidence/history accessible; marks/queues unchanged. | Teachers 1–2 identify scope and retrieve evidence/history. |
| PF02 | Both routes share pupil/state; direct manual/import; context retained; scan/review gates unchanged. | Complete marks → review → needs without prompting a tab switch. |
| PF03 | Skip/reopen, valid destinations, no fabricated records; English/Malay phone layouts and enlarged text. | Teachers 3–4 locate features after guidance; record assistance. |
| PF04 | Mock slow/error/timeout/auth/parse/unreadable/save failures; duplicate taps/reopened screens; input changes; no stale overwrite or premature readiness; save-only retry. | Teacher 5 understands state and retry; observe unnecessary retries. |
| PF05 | Correct roster, scope and coverage; accessible pending/confirmed evidence, TP/history and exports; blank never means mastery. | Teacher 5 identifies next action and explains evidence/pending states. |

Measure preparation, local reads/token, client round trip, backend preparation/provider/validation and local save/display separately. Record case/run counts, payload sizes, configuration, errors/retries, median/range; tail percentiles only with adequate samples. Use fictional 1/4/8-page clear/ambiguous/unreadable cases and typed/file references on representative devices/networks. Log metadata, not content/secrets. Teacher-labelled evidence support, unsupported findings, uncertainty and mapping are separate AI-quality checks. Set latency targets only after baseline; compare quality before model/compression/prompt changes. No live-provider baseline or teacher-recheck success is preclaimed.

## E. Proposed experience and invariants

Before: marks → attach work → navigate through Analysis → AI → confirmation. After: marks/import → shared pupil review → evidence → AI → teacher confirmation → needs/groups → materials → teaching/follow-up. TP remains optional and separate.

Analysis: scope → marks/missing/coverage and next action → recorded needs → expandable charts, heatmap, cross-assessment TP and reports.

Tutorial: class; assessment paper/scheme and locked confirmation; manual/import marks and missing≠zero; required scans below 40% and teacher review; Analysis/TP distinction; materials/teaching/checked-pupil follow-up. Offer the same version/language options to every main-study teacher; record facilitator assistance separately without altering study instruments.

Preserve marks, support bands, tentative AI, confirmed needs and teacher TP as distinct. Never convert percentages to TP or average topic TP. Preserve TP descriptors/evidence/confirmation/undetermined/history. Scans required below 40%, optional at/above 40%; required missing/unreadable/unreviewed work stays pending. Missing marks are not zero. Follow-up affects only checked pupils and never overwrites assessment marks. Keep manual/import and teacher control. School type is separate from language; English/Malay implementation does not establish Chinese/Tamil translation or curriculum approval. Question-bank compilation is not new AI question generation; saved examples are not live output. Use fictional data. Do not change the approved questionnaire or four higher-rating/three lower-rating interview questions.

## F. Blank change log template

| Issue | Approved change | Files | Build | Verification evidence | Teacher-recheck outcome |
|---|---|---|---|---|---|
| | | | | | |

## G. Approval and evidence

PF01–PF05 implementation approved. Small recovery fixes selected; durable jobs deferred. No model change, public deployment or questionnaire change. Remaining: running-app/device observations, exact waiting interval, stage baseline and teacher-labelled AI quality, provider evaluation budget, English/Malay subject review and teacher rechecks. Record actual implementation evidence separately; do not fill successful research outcomes in advance.

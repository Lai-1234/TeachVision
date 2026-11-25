# Teacher-recorded Tahap Penguasaan

Implemented 15 November 2026. This is a TeachVision product design, not an official KPM software requirement, reporting system or ministry endorsement.

## Research and interpretation

Tahap Penguasaan (TP) expresses learning development and mastery against Standard Prestasi. The teacher makes the judgement using curriculum knowledge and evidence, after the relevant learning has been carried out. It is not a conversion of a test percentage or a misconception label.

Primary references checked:

- [KPM PBS Management Guide, 2025](https://www.moe.gov.my/storage/files/shares/pekeliling_dan_garis_panduan/Panduan%20Pengurusan%20PBS%20Edisi%201%20Tahun%202025.pdf), printed pp.40–42: TP, professional judgement, moderation and varied assessment methods. Page 45 keeps continuous-assessment TP and end-of-session test percentages as distinct reporting information.
- [KPM PBD Implementation Guide, second edition, 2019](https://moe.gov.my/storage/files/shares/pentaksiran-berasaskan-sekolah/Panduan%20Pelaksanaan%20Pentaksiran%20Bilik%20Darjah%20Edisi%202%20-%202019.pdf), sections 3.2–3.4 and 4: performance standards, holistic overall subject judgement and professional judgement.
- Preserved KPM/BPK Year 6 mathematics DSKPs: `frontend/assets/curriculum/DSKP_Year6_EN.pdf` and `DSKP_Year6_BM.pdf`. EN printed p.21 explains content, process skills, attitudes and values; topic descriptor tables are on EN pp.30, 34, 37, 41, 45, 49, 53, 57, corresponding to BM pp.34, 38, 41, 45, 49, 53, 57, 61. General and fraction-topic tables were also visually inspected.

The app contains concise English/Malay paraphrases of the eight topic descriptor tables, with source pages. These aid review; they do not replace the complete DSKP. Overall mathematics judgement deliberately has no automatically filled topic descriptor: the teacher supplies the applicable holistic criteria and considers mathematical processes, attitudes and values alongside content. No fixed number of evidence items is treated as proof of sufficiency.

## Teacher flow

1. During assessment setup, expand a topic, inspect its Standard Kandungan (SK), select relevant Standard Pembelajaran (SP), and consult the topic performance reference. Curriculum selection is optional for compatibility with existing assessments and becomes locked with the confirmed setup.
2. Record marks and review learning needs as before. Neither action calculates TP.
3. On a pupil's work/review page, choose **Review and record TP**. Alternatively, open **Class & Group → class → Teacher-recorded TP → pupil**. Analysis includes a separate TP section scoped to the selected class/group/assessment roster.
4. Select a topic/skill grouping or overall mathematics. The default is **Not yet determined**. A subset of SPs is a distinct judgement scope from the whole topic.
5. Review descriptors and actual evidence. Explicitly select relevant saved assessment evidence or checked follow-up records. Inspect saved work where available. Add dated observations, oral responses, project evidence or other written evidence as needed.
6. Enter the reason, teacher name and applicable curriculum reference. TP1–TP6 additionally requires a performance descriptor, at least one cited evidence item and explicit teacher confirmation of completed learning and sufficient evidence. **Not yet determined** requires a teacher, reference and reason but can be saved without a TP or evidence.
7. Confirm the judgement. View the latest record for each distinct scope and expand history for earlier judgements and evidence.
8. After follow-up, the teaching record offers access to TP review. Select and consider new evidence, then append a fresh judgement when justified. Unchecked pupils contribute no follow-up evidence, and no TP changes automatically.

## Stored record and invariants

Each append-only record stores pupil/class identity and pupil-name snapshot, topic or overall scope, selected skill IDs, nullable TP1–TP6, descriptor/reference snapshot and reference-data version, evidence snapshots and attachment references, teacher name/workspace identity, date, reason and the previous record ID for that exact scope.

- A missing judgement and an explicitly undetermined judgement are never TP0.
- Topic TP, skill-group TP and overall mathematics TP stay separate. There is no averaging, percentage lookup or AI assignment.
- TP saves never modify assessment marks, score bands, scan requirements, learning needs or follow-up outcomes.
- Tentative AI findings are excluded from TP evidence descriptions. Teacher-confirmed needs and observations may be reviewed as evidence; they do not establish TP by themselves.
- Follow-up evidence is offered only for a pupil actually checked in that record.
- Evidence text is snapshotted so later edits do not rewrite the basis of an earlier judgement. Attachments remain local references; the existing evidence repository must still contain the bytes to reopen them.
- Failed TP saves do not publish a new judgement or replace the previous one. Serialized storage writes preserve new TP records alongside other workspace edits.
- Older workspaces and assessments load without TP/curriculum fields; original records are preserved.

## Limits

TP records use the existing local, account/guest-scoped workspace storage. They are not cloud-synchronized or submitted to KPM/SPPB. The locally recorded teacher name/history is not a tamper-proof audit trail or verified professional credential. Curriculum summaries and any teacher-entered criteria need teacher review against the applicable school programme and DSKP edition.

Automated tests exercise independent scopes/history, persistence and old-data compatibility, unchanged marks/scan queues, validation, failed-save retry/concurrent saves, candidate evidence filtering, curriculum draft/locking, actual teacher save/retrieval, and English/Malay phone layouts. UI screenshots are generated under `frontend/build/tp-preview/`.

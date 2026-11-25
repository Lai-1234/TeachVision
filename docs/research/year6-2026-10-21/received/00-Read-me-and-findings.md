# TeachVision — Malaysian Year 6 mathematics research

**Commissioned research date:** 21 October 2026. Research began on that date; the final official-index recheck was **22 October 2026, approximately 10:45 MYT (UTC+8)**. Actual local time was checked with Bash `date`; the automated validation timestamp is recorded separately in the validation log. **Deliverable type:** research and instructional/product specification, not an implemented application or KPM endorsement.

## Read the report

1. [[D_Output/TeachVision_Year6_Research_2026-10-21/01-Curriculum-map|Complete curriculum map — 8 topics, 25 SK, 38 SP]]
2. [[D_Output/TeachVision_Year6_Research_2026-10-21/02-Prototype-teaching-packs|Three complete BM/English teaching packs, with Chinese/Tamil draft samples]]
3. [[D_Output/TeachVision_Year6_Research_2026-10-21/03-Workflow-analysis-and-reports|Marks, mandatory scans, evidence, grouping and reports]]
4. [[D_Output/TeachVision_Year6_Research_2026-10-21/04-Sources-coverage-and-validation|Source register, school/language coverage and remaining validation]]
5. [[D_Output/TeachVision_Year6_Research_2026-10-21/05-Ten-problems-and-problem-statement|Problem statement and ten underlying problems/risks]]

Machine-readable map: [[D_Output/TeachVision_Year6_Research_2026-10-21/curriculum-map.json]]. Actual checks: [[D_Output/TeachVision_Year6_Research_2026-10-21/validation-results.json]].

## 1. Main curriculum finding

The defensible content baseline for this **2026 Year 6** proposal is the **KSSR (Semakan 2017) Year 6 mathematics DSKP**, using the applicable BM, English, SJK(C) and SJK(T) editions. The inspected BM/Chinese/Tamil documents are dated September 2021; the vault’s English edition is dated January 2022. These are document dates, not the year “2017” in the curriculum framework’s name. [BM original in vault](../../A_Source/policy/DSKP_KSSR_Matematik_Tahun6_BM_2021.pdf), [English original in vault](../../A_Source/policy/DSKP_KSSR_Matematik_Tahun6_BI_2022.pdf), [BPK Chinese original via labelled mirror](https://asiemodel.net/wp-content/uploads/2022/08/DSKP-KSSR-Semakan-2017-Matematik-Tahun-6-SJKC.pdf), [BPK Tamil original via labelled mirror](https://asiemodel.net/wp-content/uploads/2022/08/DSKP-KSSR-Semakan-2017-Matematik-Tahun-6-SJKT.pdf).

The 2016 implementation circular starts the revised curriculum with Year 1 in 2017; progression to Year 6 gives **2022**, consistent with the inspected editions. The implementation date must not be confused with publication in 2021. The circular is available here as a **mirror**, not an official-host download. [KPM SPI8/2016, p.1 and transition appendix](https://id.scribd.com/document/826757659/SPI-Bil-8-2016).

Two changes must **not** be applied automatically to this cohort:

- The 2024 DPK Edisi 3 mathematics/science circular explicitly concerns **Tahap I**, not Year 6. [Official circular, 3 May 2024, p.1](https://www.moe.gov.my/storage/files/shares/pekeliling_dan_garis_panduan/surat_siaran/bahagian-pengurusan-sekolah-harian/Surat%20Siaran%20KPM%20Bil.%206%202024%20Pelaksanaan%20Dokumen%20Penjajaran%20Kurikulum%20Standard%20Sekolah%20Rendah%20Edisi%203%20Sains%20Dan%20Math%20Tahap%201.pdf).
- KPM’s February 2026 statement describes the 2027 curriculum starting with **Year 1 and Form 1**. It does not replace 2026 Year 6 mathematics. [Official statement, 11 February 2026](https://www.moe.gov.my/storage/files/shares/Kenyataan%20Media/KM2026/KM%20KPM%20Berhubung%20Kurikulum%20Baharu%20Mata%20Pelajaran%20Sejarah%20Sekolah%20Rendah%20Hanya%20Ditawarkan%20Kepada%20Murid%20Tahun%205%20Dan%20Tahun%206.pdf).

No newer Year 6 mathematics replacement was located in the official pages and searches checked. The final recheck covered the [KPM media register](https://www.moe.gov.my/kenyataan-media), [PBS resource hub](https://www.moe.gov.my/pentaksiran-berasaskan-sekolah) and [circular register](https://www.moe.gov.my/pekeliling). This is a bounded research conclusion, not a guarantee that unpublished school directions or an inaccessible update cannot exist. Confirm edition/errata before classroom release.

## 2. Eight topics, not a generic “primary maths” collection

| Topic | Official BM label | English label |
|---|---|---|
| 1.0 | NOMBOR BULAT DAN OPERASI ASAS | Whole numbers and basic operations |
| 2.0 | PECAHAN, PERPULUHAN DAN PERATUS | Fractions, decimals and percentages |
| 3.0 | WANG | Money |
| 4.0 | MASA DAN WAKTU | Time |
| 5.0 | UKURAN DAN SUKATAN | Measurement |
| 6.0 | RUANG | Space |
| 7.0 | KOORDINAT, NISBAH DAN KADARAN | Coordinates, ratio and proportion |
| 8.0 | PENGURUSAN DATA DAN KEBOLEHJADIAN | Data handling and likelihood |

Source: [BM DSKP curriculum tables, printed pp.32–60](../../A_Source/policy/DSKP_KSSR_Matematik_Tahun6_BM_2021.pdf), [English tables, pp.28–56](../../A_Source/policy/DSKP_KSSR_Matematik_Tahun6_BI_2022.pdf). The full map provides every SK/SP, four-edition page references, source labels, stable app IDs and instructional representation/notation/unit guidance.

## 3. Assessment finding: three different things

Keep **teacher-awarded exam results**, **TeachVision triage bands**, and **PBD Tahap Penguasaan** separate. TP involves teacher professional judgement; it is not a conversion from the app’s percentage bands. [KPM/LP PBS 2025, printed p.41](https://www.moe.gov.my/storage/files/shares/pentaksiran-berasaskan-sekolah/1.%20Panduan%20Pengurusan%20PBS%20Edisi%201%20Tahun%202025_Mei.pdf).

For comparison only, the retrieved official 2025 PBS guide prints these **UASA grade ranges**: A 82–100; B 66–81; C 50–65; D 35–49; E 20–34; F 0–19. Therefore the proposed “extension at 70” is **not** an official A-grade threshold. Do not implement an official-grade converter from these printed integer ranges without separately verifying rounding/reporting rules. [PBS 2025, printed p.46 / PDF p.53](https://www.moe.gov.my/storage/files/shares/pentaksiran-berasaskan-sekolah/1.%20Panduan%20Pengurusan%20PBS%20Edisi%201%20Tahun%202025_Mei.pdf).

The mathematics format retrieved from KPM’s current PBS hub is labelled **2025**, covering Years 4–6 and SK/SJKC/SJKT: written restricted/open responses, **13 questions/26 marks in A**, **2 questions/24 marks in B**, **50 marks**, **1 hour 15 minutes**, analytical scoring and a **5:3:2** difficulty ratio. This is not permission to force every imported class assessment to a maximum of 50. The prototype MCQs are formative teaching checks, not a claimed UASA mathematics paper format. [Official UASA format, pp.3, 6](https://www.moe.gov.my/storage/files/shares/pentaksiran-berasaskan-sekolah/7.%20Format%20Instrumen%20UASA%20Tahap%20Dua%20Sekolah%20Rendah%202025.pdf).

**Current-time check:** KPM’s **19 October 2026** notice extends UASA/PAT-PASA MOEIS marks entry to **28 November 2026** following disruption. It concerns administration, not curriculum codes. TeachVision should not hard-code old schedules or imply that it can submit directly to MOEIS. [Official notice](https://www.moe.gov.my/storage/files/shares/Kenyataan%20Media/KM2026/68.10_KM_KPM_PENGUMUMAN%20PELANJUTAN%20TARIKH%20PENGISIAN%20MARKAH%20DALAM%20SISTEM%20MOEIS%20KPM%20(2).pdf).

## 4. Product requirements retained without dilution

These are **the user’s requirements**, not KPM policy:

| Percentage, calculated before rounding | Product pathway | Review route |
|---|---|---|
| `0 ≤ p < 40` | Priority support | **Marked-assessment scan required**; missing, unreadable or unreviewed work stays pending. |
| `40 ≤ p < 70` | Consolidation | Weak-topic/skill notes and remarks; scan optional. |
| `70 ≤ p ≤ 100` | Extension | Weak-topic/skill notes and remarks; scan optional. Exactly 70 belongs here. |
| Missing / absent / unmarked | Not assessed | Separate statuses, never zero. |

Both manual entry and paste/file import are required. Preserve the original mark. A total score cannot identify a misconception. For below-40 pupils, observations may supplement a scan but cannot replace it or clear the required queue. General teaching preparation and mark saving remain available while scans are pending.

AI suggestions must cite visible or recorded evidence; teachers review them. Groups are temporary and target specific needs across bands. Follow-ups remain separate from original exams and do not automatically assign TP.

## 5. Multilingual conclusion — researched, not overclaimed

- BM, English, Chinese and Tamil **curriculum resources were identified**. Shared code structure does not remove the need to verify variant/language meaning.
- DLP is a separate approved programme/class arrangement, not a synonym for SK or English menu settings. [KPM DLP guidance, §§4, 5.4.1, 8–11](https://www.moe.gov.my/storage/files/shares/pekeliling_dan_garis_panduan/ikhtisas/2024/SPI%20KPM%20Bil.%205%20Tahun%202024%20Garis%20Panduan%20Pelaksanaan%20Dual%20Language%20Programme%20Kementerian%20Pendidikan%20Malaysia%20Tahun%202024..pdf).
- This deliverable supplies **three complete BM/English prototypes**, **Chinese/Tamil draft samples**, and a variant-specific gap list. It does **not** supply a fully translated, validated four-language pack library.
- One online “DLP-Semakan” download proved to be an older **2017 draft**. It is explicitly rejected. Several original BPK endpoints could not be retrieved; mirrors are identified honestly.
- Three difficult Tamil label transcriptions remain unverified. Tamil 2.2.2 and English 8.2.1 also need editorial/subject-language review; details and exact pages are in the map.

## 6. Recommended next build/research steps

1. Implement school/class settings, stable rosters, manual/import marks and preview validation.
2. Implement exact banding and the persistent mandatory-scan state machine.
3. Integrate scans with teacher review, distinct evidence origins and optional weakness remarks.
4. Add coverage-aware reports and teacher-confirmed group proposals.
5. Load only compatible, reviewed materials; commission full Chinese/Tamil variants rather than silently substituting BM/English.
6. Add teaching records, distinct follow-up checks and real-count Today tasks.
7. Validate with teachers and qualified language reviewers, then evaluate real AI separately from mocked workflow tests.

**Important limitation:** the research supports a content and workflow specification. It does not prove teacher demand, workload savings, scanner accuracy or improved pupil attainment. Those require empirical evaluation.

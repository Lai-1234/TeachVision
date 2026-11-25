# Received Year 6 research and independent evaluation

Saved and evaluated on 22 October 2026 (Asia/Kuala_Lumpur).

**Decision:** use this research as the curriculum/workflow basis for the next
implementation. It is not a complete app content library or evidence that the AI,
all language variants, or the classroom workflow have been validated.

- [Independent evaluation](evaluation.md)
- [Original-file manifest and SHA-256 fingerprints](manifest.json)
- [Independent check results](independent-audit.json)
- [Reproducible check script](audit_research.py)

## Preserved user-supplied files

These eight files were copied byte-for-byte. The user's Obsidian originals were
not edited. The archive hashes were verified immediately after copying and again
by the independent check script.

1. [Read-me and findings](received/00-Read-me-and-findings.md)
2. [Curriculum map](received/01-Curriculum-map.md)
3. [Prototype teaching packs](received/02-Prototype-teaching-packs.md)
4. [Workflow, analysis and reports](received/03-Workflow-analysis-and-reports.md)
5. [Sources, coverage and validation](received/04-Sources-coverage-and-validation.md)
6. [Ten problems and problem statement](received/05-Ten-problems-and-problem-statement.md)
7. [Curriculum JSON](received/curriculum-map.json)
8. [Author's validation results](received/validation-results.json)

Original source directory:
`C:\Users\laisi\obsidian\FYP2\D_Output\TeachVision_Year6_Research_2026-10-21`.

## Link and source context

The received files retain their original Obsidian wiki links and relative source
links. Those resolve in the original `C:\Users\laisi\obsidian\FYP2` vault, not
automatically from this new project directory. Use the manifest to locate an
original, or the local index above for archived report files. Do not mistake an
unresolved archive link for proof that the research never had that source.

Referenced PDF sources and the author's research scripts were inspected read-only
in the original vault; they were not copied into the app or executed. This archive
does not redistribute a textbook or claim rights to publish source PDFs.

Run the independent checks from the repository root with:

```powershell
.\backend\venv\Scripts\python.exe docs/research/year6-2026-10-21/audit_research.py
```

The check script needs PyMuPDF and the original source PDFs in the recorded vault.
Its results are structural/source-code checks and arithmetic spot checks. A pass
does not establish qualified-language approval, AI quality, curriculum currency
in every school, or teaching effectiveness.

# Live synthetic AI review smoke baseline

24 November 2026, Malaysia time. Eight deliberately bounded live requests to the implemented `/review-assessment/` route, using newly rendered fictional work only. Existing model: `gemini-2.5-flash`; environment: development. No real pupil data, workspace records, credentials or teacher identifiers were uploaded. No model, prompt or evidence checks were changed.

Machine-readable evidence and raw **live synthetic** responses: [baseline.json](../../output/pilot-live-20261124T230731/baseline.json). The PNG/PDF inputs and response files are alongside it. These responses are distinct from the app's prewritten demo findings.

## Measured requests

Windows laptop, Python HTTP client, loopback API, existing network connection to the provider. Local fixture rendering took 1.005 seconds in total. Client timings below start after fixture generation/multipart preparation and end after reading/parsing the HTTP response. They do not measure browser rendering, camera selection, phone upload or final frontend storage.

| Synthetic case | Pupil pages / references | Client round trip | Provider stage | HTTP result / response |
|---|---|---:|---:|---|
| Fraction error, repeat 1 | 1 / typed | 11.091 s | 11.076 s | 200; readable; 1 finding |
| Fraction error, repeat 2 | 1 / typed | 8.681 s | 8.673 s | 200; readable; 1 finding |
| Fraction error, repeat 3 | 1 / typed | 8.262 s | 8.252 s | 200; readable; 1 finding |
| Fraction error, Malay response | 1 / typed | 7.726 s | 7.720 s | 200; readable; 1 finding |
| Correct fraction working | 1 / typed | 3.847 s | 3.839 s | 200; readable; no error finding |
| Blurred working | 1 / typed | 6.014 s | 6.008 s | 200; unreadable; no findings |
| Mixed errors/correct work | 4 / PDF paper and scheme | 18.254 s | 18.224 s | 200; readable; 3 findings |
| Repeated mixed pages | 8 / PDF paper and scheme | 17.661 s | 17.638 s | 200; readable; 3 findings |

For the same one-page English error case, **n=3**, median **8.681 seconds**, range **8.262–11.091 seconds**. Provider time dominates these particular runs; this is an inference from the recorded stage durations, not a diagnosis of teachers' devices or networks. No p95, general latency target or speed improvement is claimed.

The eight-page input repeats the four-page set. Its three findings cite the first occurrence of each error; it does not demonstrate independent diagnostic coverage of eight different pages. One run per multi-page case and variable provider time cannot establish how response time scales with page count.

## Functional and content observations

- All eight requests returned schema-checked HTTP 200 responses. Referenced page numbers were within the submitted page range; curriculum IDs passed the current backend crosswalk validation.
- The clear error responses cite the visible synthetic fraction, percentage-conversion and coordinate-scale steps. Their IDs align with the descriptions in the app's current crosswalk. This is a source/code check, not an expert curriculum endorsement.
- The correct-only case returned no error finding. The blurred-only case returned `readable=false` and no findings. These individual examples do not establish general accuracy or unreadable-detection reliability.
- The Malay request produced Malay explanatory text. This does not validate translation quality or school-programme suitability.
- **Observed quality limitation:** some summaries assert foundational understanding more broadly than the visible evidence supports, and some interpretations use stronger causal wording than warranted. Alternative explanations and checking tasks remain available, but their presence alone does not validate a diagnosis.
- The pupil screen now explicitly labels the summary as a draft, not a confirmed learning need. Optional scans also show their teacher-review status. Teachers still select supported findings, correct mappings and confirm their review; marks and TP are not assigned by AI.

## Local service checks and remaining limits

The local web entry point, bootstrap, compiled JavaScript and asset manifest responded with HTTP 200. The API root responded with HTTP 200. The localhost:8080 → API POST CORS preflight returned 200 with the expected allowed origin. These are HTTP checks, not proof of a completed browser flow.

Browser automation host discovery failed, and native Chrome access was rejected with **“Computer Use was not approved to use Google Chrome.”** No workaround was used. The real-browser UI flow therefore remains unverified. Automated Flutter phone/layout/functional checks remain separate evidence.

Teacher-labelled diagnostic accuracy, physical phone/Safari behaviour, slow-network behaviour and teacher usability rechecks remain pending. Keep the approved questionnaire and interview questions unchanged. Do not present these eight synthetic runs as participant data, statistical validation or measured learning improvement.

## Reproduction

`backend/pilot_live_baseline.py` creates fresh synthetic fixtures and writes a new timestamped output directory. Without `--live` it does not call the provider. With `--live` it permits at most eight requests and stops after authentication/quota failure or two consecutive service failures. It accepts only a loopback API URL. It uses Pillow already present in this environment; this is a benchmark helper, not a new application dependency.

For stage logs, start the existing backend with `--log-config pilot_logging.json` from `backend` and redirect stderr to `tmp/pilot-live/api.stderr.log` under the repository root. Uvicorn's usual logger setup does not automatically enable the custom `teachvision.review` INFO logger. Run the helper from the repository root using the existing Python environment:

```powershell
.\backend\venv\Scripts\python.exe backend/pilot_live_baseline.py --live
```

Do not repeat live runs merely to reproduce a favourable time. For a larger evaluation, freeze the corpus/configuration, obtain teacher reference judgements, specify devices/networks and report run counts, quality failures, latency and costs separately.

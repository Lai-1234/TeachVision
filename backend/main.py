import json
import os
import re
import uuid
from typing import Any

import firebase_admin
from firebase_admin import firestore, storage
from dotenv import load_dotenv
from fastapi import FastAPI, File, Form, HTTPException, UploadFile
from fastapi.middleware.cors import CORSMiddleware
from google import genai
from google.genai import types
from google.cloud.firestore_v1 import SERVER_TIMESTAMP
from pydantic import BaseModel, Field, ValidationError, field_validator

load_dotenv()

APP_ENV = os.getenv("APP_ENV", "dev")
GEMINI_API_KEY = os.getenv("GEMINI_API_KEY")
GEMINI_MODEL_NAME = os.getenv("GEMINI_MODEL_NAME", "gemini-2.5-flash")
MAX_IMAGE_BYTES = int(os.getenv("MAX_IMAGE_BYTES", str(8 * 1024 * 1024)))
MAX_PDF_BYTES = int(os.getenv("MAX_PDF_BYTES", str(20 * 1024 * 1024)))
STORAGE_BUCKET = os.getenv("FIREBASE_STORAGE_BUCKET", "techvision-c815c.firebasestorage.app")
ENABLE_STORAGE: bool = os.getenv("ENABLE_STORAGE", "false").lower() == "true"
ALLOWED_ORIGINS = [
    origin.strip()
    for origin in os.getenv(
        "ALLOWED_ORIGINS",
        "http://localhost:3000,http://localhost:5000,http://localhost:8080,http://10.0.2.2:8000",
    ).split(",")
    if origin.strip()
]

if not GEMINI_API_KEY:
    raise RuntimeError("GEMINI_API_KEY environment variable is required.")

from deployment import account_credentials, workspace_repository, add_production_boundary

firebase_admin.initialize_app(
    account_credentials(),
    {"storageBucket": STORAGE_BUCKET},
)
db = firestore.client()
bucket = storage.bucket()

gemini_client = genai.Client(api_key=GEMINI_API_KEY)

app = FastAPI(title="Teachvision API Gateway", version="0.4.0",
              docs_url=None if APP_ENV == 'prod' else '/docs',
              redoc_url=None if APP_ENV == 'prod' else '/redoc',
              openapi_url=None if APP_ENV == 'prod' else '/openapi.json')
add_production_boundary(app)
app.add_middleware(
    CORSMiddleware,
    allow_origins=ALLOWED_ORIGINS,
    # Local Safari previews follow the computer's current private Wi-Fi address.
    # Production still uses only the explicitly configured origin list.
    allow_origin_regex=(
        r"^http://(?:localhost|127\.0\.0\.1|192\.168\.\d{1,3}\.\d{1,3}|10\.\d{1,3}\.\d{1,3}\.\d{1,3}|172\.(?:1[6-9]|2\d|3[01])\.\d{1,3}\.\d{1,3}):8080$"
        if APP_ENV == "dev" else None
    ),
    allow_credentials=True,
    allow_methods=["GET", "POST"],
    allow_headers=["*"],
)

from assessment_review import add_assessment_review
add_assessment_review(app, gemini_client, GEMINI_MODEL_NAME)
from assessment_generation import add_assessment_generation
add_assessment_generation(app, gemini_client, GEMINI_MODEL_NAME)
from cloud_workspace import add_cloud_workspace
add_cloud_workspace(app, workspace_repository(db))
from teaching_pack_generation import add_teaching_pack_generation
add_teaching_pack_generation(app, gemini_client, GEMINI_MODEL_NAME)
from teaching_pack_translation import add_teaching_pack_translation
add_teaching_pack_translation(app, gemini_client, GEMINI_MODEL_NAME)
from analysis_summary import add_analysis_summary
add_analysis_summary(app, gemini_client, GEMINI_MODEL_NAME)
from combined_marking import add_combined_marking
add_combined_marking(app, gemini_client, GEMINI_MODEL_NAME)


# ---------------------------------------------------------------------------
# Pydantic models
# ---------------------------------------------------------------------------

class QuestionDiagnosis(BaseModel):
    question_number: int = Field(..., ge=1)
    original_equation_latex: str = Field(..., min_length=1)
    student_answer_latex: str = ""
    is_correct: bool
    correct_answer_latex: str = Field(..., min_length=1)
    corrected_equation_latex: str = Field(..., min_length=1)
    cognitive_error: str = Field(..., min_length=1)
    misconception_type: str = Field(..., min_length=1)
    topic: str = Field(..., min_length=1)
    confidence: float = Field(..., ge=0, le=1)
    needs_teacher_review: bool
    teacher_feedback: str = Field(..., min_length=1)

    @field_validator("*", mode="before")
    @classmethod
    def normalize_strings(cls, value: Any) -> Any:
        if isinstance(value, str):
            return value.strip()
        return value


class AnalyzeHomeworkResponse(BaseModel):
    status: str
    assessment_id: str
    student_id: str
    diagnostic_result_id: str
    questions: list[QuestionDiagnosis]
    overall_confidence: float
    needs_teacher_review: bool
    student_photo_urls: list[str]


class ExtractedSchemeQuestion(BaseModel):
    q: str
    question: str
    answer: str
    marks: str
    steps: str


class ExtractSchemeResponse(BaseModel):
    status: str
    questions: list[ExtractedSchemeQuestion]


class GeneratedWorksheetQuestion(BaseModel):
    question_number: int = Field(..., ge=1)
    question_text: str = Field(..., min_length=1)
    option_a: str = Field(..., min_length=1)
    option_b: str = Field(..., min_length=1)
    option_c: str = Field(..., min_length=1)
    option_d: str = Field(..., min_length=1)
    correct_option: str = Field(..., pattern="^[abcd]$")
    answer: str = Field(..., min_length=1)


class GenerateWorksheetResponse(BaseModel):
    status: str
    worksheet_id: str
    student_ids: list[str]
    topic: str
    theme: str
    difficulty: str
    questions: list[GeneratedWorksheetQuestion]


# ---------------------------------------------------------------------------
# Gemini prompts
# ---------------------------------------------------------------------------

SYSTEM_PROMPT = """
You are Teachvision's diagnostic AI for Year 6 Malaysian KSSR Mathematics.

You will receive:
1. An answer scheme (PDF or image) showing the correct questions, marking scheme, calculation steps, and correct answers.
2. One or more photos of a single student's handwritten answer paper (possibly multiple pages).

Your job:
- Read all student work photos carefully. Identify every question the student attempted.
- For each question, compare the student's answer against the answer scheme.
- Diagnose the specific cognitive misconception if the answer is wrong.
- If no answer scheme is provided, use your knowledge of Year 6 KSSR Mathematics to determine correct answers.

Focus scope:
- Year 6 Malaysian KSSR Mathematics
- Fractions, basic operations (addition, subtraction, multiplication, division), percentages
- Teacher-facing diagnostic feedback only

Return ONLY a valid JSON array. No markdown fences, no text outside the array, no trailing commas.

Each element in the array represents one question and must follow this exact schema:
{
  "question_number": 1,
  "original_equation_latex": "full question/expression in LaTeX",
  "student_answer_latex": "student's written answer in LaTeX, or empty string if blank/unclear",
  "is_correct": false,
  "correct_answer_latex": "correct final answer in LaTeX",
  "corrected_equation_latex": "full correct working/solution steps in LaTeX",
  "cognitive_error": "1-2 sentences describing the student's mistake, or 'No error detected.' if correct",
  "misconception_type": "one of: denominator_addition_error, common_denominator_error, arithmetic_error, multiplication_error, division_error, percentage_error, place_value_error, no_error, unclear_working, blank_answer",
  "topic": "short KSSR topic label e.g. Fractions - Addition, Division, Percentage",
  "confidence": 0.9,
  "needs_teacher_review": false,
  "teacher_feedback": "short actionable feedback the teacher can say to the student"
}

Rules:
- question_number must start from 1 and increment for each question found.
- confidence is 0.0 to 1.0. Set below 0.75 if handwriting is unclear or you are unsure.
- needs_teacher_review must be true if confidence is below 0.75 or if the handwriting is ambiguous.
- If a question answer is completely blank, set misconception_type to "blank_answer" and is_correct to false.
- If the student is correct, set misconception_type to "no_error" and cognitive_error to "No error detected."
- If the whole image is unreadable, return a single-element array with question_number 1, confidence 0.3, needs_teacher_review true, and explain in cognitive_error what is unclear.
"""

SYSTEM_PROMPT_NO_SCHEME = SYSTEM_PROMPT  # same prompt handles both cases

SCHEME_EXTRACTION_PROMPT = """
You are Teachvision's scheme extraction AI for Year 6 Malaysian KSSR Mathematics.

You will receive two documents:
1. A question paper (image or PDF) — the test questions given to students.
2. An answer scheme (image or PDF) — the marking scheme with correct answers, marks, and calculation steps.

Your task: match every question from the question paper with its answer in the answer scheme.

Return ONLY a valid JSON array. No markdown fences, no text outside the array, no trailing commas.

Each element must use this exact schema:
{
  "q": "Q1",
  "question": "complete question text or mathematical expression",
  "answer": "correct final answer",
  "marks": "2",
  "steps": "calculation steps from the answer scheme, or empty string if not shown"
}

Rules:
- "q" must be "Q1", "Q2", "Q3" etc., incrementing from 1.
- "question" must contain the full question text as written on the question paper.
- "answer" must be the correct final answer from the answer scheme.
- "marks" must be a positive integer as a string (e.g. "2", "3").
- "steps" must include working/calculation steps from the answer scheme if present.
- If a field cannot be determined from the documents, use an empty string — never null.
- Process ALL questions visible across both documents.
"""

WORKSHEET_PROMPT = """
You are TeachVision's remedial worksheet generator for Year 6 Malaysian KSSR Mathematics.

Generate exactly 10 multiple-choice questions (MCQ) for {student_count} student(s) on the topic "{topic}".

Context:
- Students: {student_names}
- Topic (as typed by the teacher): {topic}
- Theme (use as the narrative/context for word problems): {theme}
- Difficulty tier: {difficulty}

{mistake_section}

Difficulty tiers:
- Basic: one-step problems, simple numbers, visual or concrete language
- Intermediate: two-step problems, moderate word length, mixed operations
- Advanced: multi-step abstract word problems, larger numbers

Rules:
- Generate EXACTLY 10 MCQ questions. Each has 4 options labelled a, b, c, d. Exactly one option is correct.
- All word problems must be themed around "{theme}".
- Match the {difficulty} tier exactly.
- If past mistakes are provided above, design the variants to target those misconceptions specifically. If no mistakes are provided, generate standard practice questions on the topic.
- Distractor options (wrong choices) should reflect plausible common errors (e.g., off-by-one, wrong operation, decimal misalignment) — not random.
- Return ONLY a valid JSON array of 10 elements. No markdown fences, no text outside the array.

Each element must follow this exact schema:
{{
  "question_number": 1,
  "question_text": "the question text in plain English, with LaTeX for math expressions",
  "option_a": "first choice text/value",
  "option_b": "second choice text/value",
  "option_c": "third choice text/value",
  "option_d": "fourth choice text/value",
  "correct_option": "a",
  "answer": "the correct answer value matching one of the options"
}}
"""


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

def extract_json_array(text: str) -> list[dict[str, Any]]:
    cleaned = text.strip()
    cleaned = re.sub(r"^```(?:json)?\s*", "", cleaned, flags=re.IGNORECASE)
    cleaned = re.sub(r"\s*```$", "", cleaned)

    if not cleaned:
        raise ValueError("Gemini response was empty.")

    if not cleaned.startswith("["):
        start = cleaned.find("[")
        end = cleaned.rfind("]")
        if start == -1 or end == -1 or end <= start:
            raise ValueError("No JSON array found in Gemini response.")
        cleaned = cleaned[start: end + 1]

    payload = json.loads(cleaned)
    if not isinstance(payload, list):
        raise ValueError("Gemini response JSON must be an array.")
    return payload


def _normalise_mime(content_type: str | None, filename: str | None) -> str:
    """Flutter's MultipartFile.fromBytes sends application/octet-stream by default.
    Infer the real MIME type from the filename extension so Gemini receives it correctly."""
    if content_type and content_type != "application/octet-stream":
        return content_type
    if filename:
        ext = filename.rsplit(".", 1)[-1].lower()
        mapping = {
            "jpg": "image/jpeg", "jpeg": "image/jpeg",
            "png": "image/png",  "gif": "image/gif",
            "webp": "image/webp","pdf": "application/pdf",
        }
        if ext in mapping:
            return mapping[ext]
    return "image/jpeg"  # safe default — camera photos are always JPEG


def upload_to_storage(file_bytes: bytes, destination: str, content_type: str) -> str:
    blob = bucket.blob(destination)
    blob.upload_from_string(file_bytes, content_type=content_type)
    blob.make_public()
    return blob.public_url


def _is_daily_quota_error(error: Exception) -> bool:
    try:
        detail = error.args[1] if len(error.args) > 1 else {}
        for d in detail.get("error", {}).get("details", []):
            for v in d.get("violations", []):
                if "PerDay" in v.get("quotaId", ""):
                    return True
    except Exception:
        pass
    return False


def _log_token_usage(response: Any, label: str) -> None:
    """Print Gemini token usage for cost/scale reporting. Purely diagnostic —
    never raises, so it can't break a request if usage_metadata is missing."""
    try:
        um = response.usage_metadata
        print(
            f"[tokens] {label}: "
            f"in={um.prompt_token_count} "
            f"out={um.candidates_token_count} "
            f"thoughts={um.thoughts_token_count} "
            f"total={um.total_token_count}"
        )
    except Exception as error:
        print(f"[tokens] {label}: usage unavailable ({type(error).__name__})")


def _call_gemini_with_retry(model: str, contents: list[Any], max_retries: int = 3):
    import time
    for attempt in range(max_retries):
        try:
            return gemini_client.models.generate_content(
                model=model,
                contents=contents,
            )
        except Exception as error:
            if _is_daily_quota_error(error):
                print(f"[Gemini] daily quota exhausted for model={model} — not retrying")
                raise
            print(f"[Gemini] attempt {attempt + 1}/{max_retries} failed: {type(error).__name__}")
            if attempt < max_retries - 1:
                time.sleep(2 ** attempt)
            else:
                raise


# ---------------------------------------------------------------------------
# Routes
# ---------------------------------------------------------------------------

@app.get("/")
def read_root() -> dict[str, str]:
    return {
        "status": "Teachvision Backend is running",
        "environment": APP_ENV,
        "model": GEMINI_MODEL_NAME,
    }


@app.get('/healthz')
def health():
    # Liveness only: never sends pupil data, makes a paid AI request, or claims
    # Supabase is healthy without a real authenticated read/write check.
    return {'status': 'ok', 'analysisSummary': True, 'teachingPacks': True, 'release': os.getenv('API_RELEASE', 'local'), 'workspaceProvider': os.getenv('WORKSPACE_PROVIDER', 'firestore')}


@app.post("/analyze-homework/", response_model=AnalyzeHomeworkResponse)
async def analyze_homework(
    student_id: str = Form(...),
    student_name: str = Form(...),
    class_id: str = Form(...),
    assessment_id: str = Form(...),
    assessment_name: str = Form(...),
    owner_uid: str = Form(...),
    student_photos: list[UploadFile] = File(...),
    answer_scheme: UploadFile | None = File(default=None),
) -> AnalyzeHomeworkResponse:

    # --- Validate student photos ---
    if not student_photos:
        raise HTTPException(status_code=400, detail="At least one student photo is required.")

    photo_bytes_list: list[tuple[bytes, str]] = []
    for photo in student_photos:
        mime = _normalise_mime(photo.content_type, photo.filename)
        if not mime.startswith("image/"):
            raise HTTPException(status_code=400, detail=f"{photo.filename} is not an image.")
        raw = await photo.read()
        if not raw:
            raise HTTPException(status_code=400, detail=f"{photo.filename} is empty.")
        if len(raw) > MAX_IMAGE_BYTES:
            raise HTTPException(status_code=413, detail=f"{photo.filename} exceeds {MAX_IMAGE_BYTES} bytes.")
        photo_bytes_list.append((raw, mime))

    # --- Validate answer scheme (optional image or PDF) ---
    answer_scheme_bytes: bytes | None = None
    answer_scheme_mime: str | None = None
    if answer_scheme and answer_scheme.filename:
        scheme_raw = await answer_scheme.read()
        if scheme_raw:
            answer_scheme_mime = _normalise_mime(
                answer_scheme.content_type, answer_scheme.filename
            )
            size_limit = (
                MAX_PDF_BYTES
                if answer_scheme_mime == "application/pdf"
                else MAX_IMAGE_BYTES
            )
            if len(scheme_raw) > size_limit:
                raise HTTPException(status_code=413, detail="Answer scheme file is too large.")
            answer_scheme_bytes = scheme_raw

    # --- Build Gemini contents ---
    contents: list[Any] = [SYSTEM_PROMPT]

    if answer_scheme_bytes and answer_scheme_mime:
        contents.append("ANSWER SCHEME (use this to evaluate correctness):")
        contents.append(
            types.Part.from_bytes(data=answer_scheme_bytes, mime_type=answer_scheme_mime)
        )

    contents.append(
        f"STUDENT WORK — {len(photo_bytes_list)} page(s). Identify and diagnose every question:"
    )
    for i, (raw, mime) in enumerate(photo_bytes_list, start=1):
        contents.append(f"Page {i}:")
        contents.append(types.Part.from_bytes(data=raw, mime_type=mime))

    # --- Call Gemini ---
    try:
        response = _call_gemini_with_retry(GEMINI_MODEL_NAME, contents)
    except Exception as error:
        detail = (
            "AI daily quota exhausted. Try again tomorrow or set GEMINI_MODEL_NAME=gemini-2.0-flash."
            if _is_daily_quota_error(error)
            else f"AI analysis failed: {error}"
        )
        raise HTTPException(status_code=502, detail=detail) from error

    _log_token_usage(response, "analyze-homework")
    raw_text = response.text or ""
    try:
        payload_list = extract_json_array(raw_text)
        questions = [QuestionDiagnosis.model_validate(q) for q in payload_list]
    except (json.JSONDecodeError, ValidationError, ValueError) as error:
        raise HTTPException(
            status_code=502,
            detail={
                "message": "Gemini returned an invalid diagnosis payload.",
                "error": str(error),
                "raw_response": raw_text,
            },
        ) from error

    # --- Upload photos to Firebase Storage (only when ENABLE_STORAGE=true) ---
    photo_urls: list[str] = []
    for i, (raw, mime) in enumerate(photo_bytes_list, start=1):
        if ENABLE_STORAGE:
            ext = mime.split("/")[-1]
            path = f"assessments/{assessment_id}/{student_id}/photo_{i}.{ext}"
            try:
                url = upload_to_storage(raw, path, mime)
                photo_urls.append(url)
            except Exception:
                photo_urls.append("")
        else:
            photo_urls.append("")

    # --- Compute overall stats ---
    overall_confidence = (
        sum(q.confidence for q in questions) / len(questions) if questions else 0.0
    )
    needs_review = any(q.needs_teacher_review for q in questions)

    # --- Save diagnostic_results to Firestore ---
    result_doc = {
        "studentId": student_id,
        "studentName": student_name,
        "classId": class_id,
        "assessmentId": assessment_id,
        "assessmentName": assessment_name,
        "ownerUid": owner_uid,
        "totalQuestions": len(questions),
        "correctCount": sum(1 for q in questions if q.is_correct),
        "overallConfidence": overall_confidence,
        "needsTeacherReview": needs_review,
        "studentPhotoUrls": photo_urls,
        "questions": [
            {"questionNumber": q.question_number, "topic": q.topic, "isCorrect": q.is_correct}
            for q in questions
        ],
        "createdAt": SERVER_TIMESTAMP,
    }
    result_ref = db.collection("diagnostic_results").document()
    result_ref.set(result_doc)

    # --- Save mistake_book entries (wrong answers only) ---
    wrong_questions = [q for q in questions if not q.is_correct]
    if wrong_questions:
        batch = db.batch()
        for q in wrong_questions:
            entry_ref = db.collection("mistake_book").document()
            batch.set(entry_ref, {
                "studentId": student_id,
                "studentName": student_name,
                "classId": class_id,
                "assessmentId": assessment_id,
                "ownerUid": owner_uid,
                "questionNumber": q.question_number,
                "topic": q.topic,
                "originalQuestionLatex": q.original_equation_latex,
                "studentAnswerLatex": q.student_answer_latex,
                "correctAnswerLatex": q.correct_answer_latex,
                "misconceptionType": q.misconception_type,
                "cognitiveError": q.cognitive_error,
                "teacherFeedback": q.teacher_feedback,
                "confidence": q.confidence,
                "needsTeacherReview": q.needs_teacher_review,
                "createdAt": SERVER_TIMESTAMP,
            })
        batch.commit()

    return AnalyzeHomeworkResponse(
        status="success",
        assessment_id=assessment_id,
        student_id=student_id,
        diagnostic_result_id=result_ref.id,
        questions=questions,
        overall_confidence=round(overall_confidence, 3),
        needs_teacher_review=needs_review,
        student_photo_urls=photo_urls,
    )


@app.post("/extract-scheme/", response_model=ExtractSchemeResponse)
async def extract_scheme(
    question_paper: UploadFile = File(...),
    answer_scheme: UploadFile = File(...),
) -> ExtractSchemeResponse:

    # --- Validate question paper (image only) ---
    qp_mime = _normalise_mime(question_paper.content_type, question_paper.filename)
    if not qp_mime.startswith("image/"):
        raise HTTPException(status_code=400, detail="Question paper must be an image file.")
    qp_raw = await question_paper.read()
    if not qp_raw:
        raise HTTPException(status_code=400, detail="Question paper file is empty.")
    if len(qp_raw) > MAX_IMAGE_BYTES:
        raise HTTPException(status_code=413, detail="Question paper image exceeds size limit.")

    # --- Validate answer scheme (image or PDF) ---
    as_mime = _normalise_mime(answer_scheme.content_type, answer_scheme.filename)
    as_raw = await answer_scheme.read()
    if not as_raw:
        raise HTTPException(status_code=400, detail="Answer scheme file is empty.")
    size_limit = MAX_PDF_BYTES if as_mime == "application/pdf" else MAX_IMAGE_BYTES
    if len(as_raw) > size_limit:
        raise HTTPException(status_code=413, detail="Answer scheme file exceeds size limit.")

    # --- Build Gemini contents ---
    contents: list[Any] = [
        SCHEME_EXTRACTION_PROMPT,
        "QUESTION PAPER:",
        types.Part.from_bytes(data=qp_raw, mime_type=qp_mime),
        "ANSWER SCHEME:",
        types.Part.from_bytes(data=as_raw, mime_type=as_mime),
    ]

    # --- Call Gemini ---
    try:
        response = _call_gemini_with_retry(GEMINI_MODEL_NAME, contents)
    except Exception as error:
        detail = (
            "AI daily quota exhausted. Try again tomorrow or set GEMINI_MODEL_NAME=gemini-2.0-flash."
            if _is_daily_quota_error(error)
            else f"AI extraction failed: {error}"
        )
        raise HTTPException(status_code=502, detail=detail) from error

    _log_token_usage(response, "extract-scheme")
    raw_text = response.text or ""
    try:
        payload_list = extract_json_array(raw_text)
    except (json.JSONDecodeError, ValueError) as error:
        raise HTTPException(
            status_code=502,
            detail={
                "message": "AI returned an invalid extraction payload.",
                "error": str(error),
                "raw_response": raw_text,
            },
        ) from error

    # Normalise each item — coerce all fields to strings
    questions: list[ExtractedSchemeQuestion] = []
    for i, item in enumerate(payload_list, start=1):
        questions.append(ExtractedSchemeQuestion(
            q=str(item.get("q", f"Q{i}")),
            question=str(item.get("question", "")),
            answer=str(item.get("answer", "")),
            marks=str(item.get("marks", "1")),
            steps=str(item.get("steps", "")),
        ))

    return ExtractSchemeResponse(status="success", questions=questions)


@app.post("/generate-worksheet/", response_model=GenerateWorksheetResponse)
async def generate_worksheet(
    student_ids: str = Form(...),       # comma-separated initials e.g. "MN,LK"
    student_names: str = Form(...),     # comma-separated names matching ids
    class_id: str = Form(...),
    owner_uid: str = Form(...),
    topic: str = Form(...),
    theme: str = Form(...),
    difficulty: str = Form(...),
) -> GenerateWorksheetResponse:

    ids = [s.strip() for s in student_ids.split(",") if s.strip()]
    names = [s.strip() for s in student_names.split(",") if s.strip()]
    if not ids:
        raise HTTPException(status_code=400, detail="At least one student id required.")
    if not topic.strip():
        raise HTTPException(status_code=400, detail="Topic is required.")

    # --- Pull mistakes for each student, combine ---
    all_mistakes: list[dict[str, Any]] = []
    for sid in ids[:10]:  # cap to 10 students to bound query size
        # Match topic case-insensitively by pulling all mistakes for the student
        # and filtering by topic substring in Python (Firestore lacks ilike).
        snap = (
            db.collection("mistake_book")
            .where("studentId", "==", sid)
            .limit(50)
            .stream()
        )
        for doc in snap:
            data = doc.to_dict()
            mtopic = (data.get("topic") or "").lower()
            if topic.lower() in mtopic or mtopic in topic.lower():
                all_mistakes.append(data)
                if len(all_mistakes) >= 20:
                    break
        if len(all_mistakes) >= 20:
            break

    if all_mistakes:
        mistake_examples = "\n".join(
            f"- Student {m.get('studentName', '?')} | Q{m.get('questionNumber', '?')}: "
            f"{m.get('originalQuestionLatex', '')} | wrote: "
            f"{m.get('studentAnswerLatex', '?') or '(blank)'} | "
            f"correct: {m.get('correctAnswerLatex', '?')} | "
            f"misconception: {m.get('misconceptionType', '?')}"
            for m in all_mistakes
        )
        mistake_section = (
            "Past mistakes from these students on this topic (use these to "
            "shape distractors and question style):\n" + mistake_examples
        )
    else:
        mistake_section = (
            "No past mistakes recorded for these students on this topic. "
            "Generate standard practice questions."
        )

    prompt = WORKSHEET_PROMPT.format(
        student_count=len(ids),
        student_names=", ".join(names) if names else ", ".join(ids),
        topic=topic,
        theme=theme,
        difficulty=difficulty,
        mistake_section=mistake_section,
    )

    # --- Call Gemini ---
    try:
        response = gemini_client.models.generate_content(
            model=GEMINI_MODEL_NAME,
            contents=[prompt],
        )
    except Exception as error:
        raise HTTPException(
            status_code=502, detail=f"Gemini worksheet generation failed: {error}"
        ) from error

    _log_token_usage(response, "generate-worksheet")
    raw_text = response.text or ""
    try:
        payload_list = extract_json_array(raw_text)
        questions = [GeneratedWorksheetQuestion.model_validate(q) for q in payload_list]
    except (json.JSONDecodeError, ValidationError, ValueError) as error:
        raise HTTPException(
            status_code=502,
            detail={
                "message": "Gemini returned an invalid worksheet payload.",
                "error": str(error),
                "raw_response": raw_text,
            },
        ) from error

    # --- Save to worksheets collection ---
    worksheet_ref = db.collection("worksheets").document()
    worksheet_ref.set({
        "studentIds": ids,
        "studentNames": names,
        "classId": class_id,
        "ownerUid": owner_uid,
        "topic": topic,
        "theme": theme,
        "difficulty": difficulty,
        "sourceMistakeCount": len(all_mistakes),
        "questions": [q.model_dump() for q in questions],
        "createdAt": SERVER_TIMESTAMP,
    })

    return GenerateWorksheetResponse(
        status="success",
        worksheet_id=worksheet_ref.id,
        student_ids=ids,
        topic=topic,
        theme=theme,
        difficulty=difficulty,
        questions=questions,
    )


# ---------------------------------------------------------------------------
# Legacy helper (kept for tests)
# ---------------------------------------------------------------------------

def extract_json_object(text: str) -> dict[str, Any]:
    cleaned = text.strip()
    cleaned = re.sub(r"^```(?:json)?\s*", "", cleaned, flags=re.IGNORECASE)
    cleaned = re.sub(r"\s*```$", "", cleaned)

    if not cleaned:
        raise ValueError("Gemini response was empty.")

    if not cleaned.startswith("{"):
        start = cleaned.find("{")
        end = cleaned.rfind("}")
        if start == -1 or end == -1 or end <= start:
            raise ValueError("No JSON object found in Gemini response.")
        cleaned = cleaned[start: end + 1]

    payload = json.loads(cleaned)
    if not isinstance(payload, dict):
        raise ValueError("Gemini response JSON must be an object.")
    return payload

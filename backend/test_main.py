import os

os.environ.setdefault("GEMINI_API_KEY", "test-key")
os.environ.setdefault("FIREBASE_STORAGE_BUCKET", "test-bucket")

from unittest.mock import MagicMock, patch

# Patch firebase_admin before main.py is imported so it doesn't need real credentials
with patch("firebase_admin.initialize_app"), \
     patch("deployment.account_credentials", return_value=MagicMock()), \
     patch("firebase_admin.credentials.Certificate", side_effect=AssertionError("Tests must not read an admin key")), \
     patch("firebase_admin.firestore.client", return_value=MagicMock()), \
     patch("firebase_admin.storage.bucket", return_value=MagicMock()):
    from main import QuestionDiagnosis, extract_json_object, extract_json_array


def test_extract_json_object_from_markdown_fence():
    payload = extract_json_object(
        """```json
        {"topic": "Fractions", "confidence": 0.82}
        ```"""
    )
    assert payload == {"topic": "Fractions", "confidence": 0.82}


def test_extract_json_array_from_plain_text():
    payload = extract_json_array(
        """[{"question_number": 1, "topic": "Fractions", "confidence": 0.9}]"""
    )
    assert isinstance(payload, list)
    assert payload[0]["topic"] == "Fractions"


def test_extract_json_array_from_markdown_fence():
    payload = extract_json_array(
        """```json
        [{"question_number": 1, "topic": "Division", "confidence": 0.8}]
        ```"""
    )
    assert payload[0]["topic"] == "Division"


def test_question_diagnosis_schema_accepts_valid_payload():
    diagnosis = QuestionDiagnosis.model_validate(
        {
            "question_number": 1,
            "original_equation_latex": r"\frac{4}{5}+\frac{1}{2}",
            "student_answer_latex": r"\frac{14}{10}",
            "is_correct": False,
            "correct_answer_latex": r"\frac{13}{10}",
            "corrected_equation_latex": r"\frac{8}{10}+\frac{5}{10}=\frac{13}{10}",
            "cognitive_error": "Student added denominators instead of finding a common denominator.",
            "misconception_type": "denominator_addition_error",
            "topic": "Fractions - Addition",
            "confidence": 0.91,
            "needs_teacher_review": False,
            "teacher_feedback": "Convert both fractions to the same denominator before adding.",
        }
    )
    assert diagnosis.question_number == 1
    assert diagnosis.topic == "Fractions - Addition"
    assert diagnosis.confidence == 0.91


def test_question_diagnosis_correct_answer():
    diagnosis = QuestionDiagnosis.model_validate(
        {
            "question_number": 2,
            "original_equation_latex": r"\frac{3}{4} \times 2",
            "student_answer_latex": r"\frac{3}{2}",
            "is_correct": True,
            "correct_answer_latex": r"\frac{3}{2}",
            "corrected_equation_latex": r"\frac{3}{4} \times 2 = \frac{6}{4} = \frac{3}{2}",
            "cognitive_error": "No error detected.",
            "misconception_type": "no_error",
            "topic": "Fractions - Multiplication",
            "confidence": 0.95,
            "needs_teacher_review": False,
            "teacher_feedback": "Well done! Correct method used.",
        }
    )
    assert diagnosis.is_correct is True
    assert diagnosis.misconception_type == "no_error"

# TeachVision — Complete Project Context for FYP Report Writing
# Give this entire file to Claude.ai before asking it to write any part of your report.

---

## STUDENT INFORMATION
- **Name:** (your name)
- **Student ID:** BCS24020049
- **Email:** bcs24020049@student.uts.edu.my
- **University:** University of Technology Sarawak (UTS)
- **School:** School of Computing and Creative Media
- **Degree:** Bachelor of Computer Science (Hons)
- **Stage:** FYP 1 (first submission — prototype stage, not final complete app)
- **Academic Session:** SEM/FEB 2025/2026

---

## PROJECT TITLE
**TeachVision: An AI-Powered Homework Diagnostic and Remediation Tool for Malaysian Primary School Mathematics Teachers**

(Alternative shorter title if needed: **TeachVision: AI-Driven Homework Diagnostic Tool for KSSR Year 6 Mathematics**)

---

## PROJECT OVERVIEW

TeachVision is a mobile application designed for Malaysian primary school Mathematics teachers, specifically targeting Year 6 students following the **KSSR (Kurikulum Standard Sekolah Rendah)** curriculum. The app uses **Artificial Intelligence (AI) powered by Google Gemini Vision** to automatically scan, read, and diagnose handwritten student homework and assessment papers.

The core problem it solves: Malaysian teachers spend enormous time manually marking papers, identifying student errors, and preparing remedial materials — leading to teacher burnout and delayed feedback to students. TeachVision automates the diagnostic process so teachers get instant, per-question cognitive error analysis for every student.

**This is a teacher-only application. There are no student accounts.**

---

## PROBLEM STATEMENT

1. **Teacher Workload:** Malaysian primary school teachers handle large class sizes (30–40 students). Manually marking every student's handwritten math paper, identifying the type of error, and planning remediation takes hours per assessment cycle.

2. **Delayed Feedback:** Because marking is slow, students often receive feedback days later — by which time the misconception has become reinforced. Research shows immediate corrective feedback is critical in mathematics learning.

3. **Lack of Diagnostic Depth:** Traditional marking only marks right/wrong. It does not identify *why* a student got it wrong — whether it was a procedural error, a conceptual misconception (e.g., adding denominators instead of finding common denominators), or just careless arithmetic. Without diagnosis, teachers cannot target remediation.

4. **Learned Helplessness:** Students who repeatedly fail without understanding why develop learned helplessness — they stop trying. Targeted, personalised remediation based on specific misconceptions can break this cycle.

5. **Generic Remediation:** Even when teachers have time, remedial worksheets are generic. TeachVision generates personalised worksheets based on each student's specific mistake history, themed around their personal interests (cars, food, sports, etc.) to increase engagement.

---

## PROJECT OBJECTIVES

1. To develop an AI-powered mobile application that automatically scans and diagnoses handwritten Year 6 KSSR Mathematics student work using Google Gemini Vision API.
2. To implement a Mistake Book system that tracks each student's error patterns across assessments and classifies errors by cognitive misconception type and KSSR topic.
3. To generate personalised remedial worksheets based on individual student mistake history and interest themes using AI.
4. To provide teachers with a visual heatmap dashboard for class-wide and per-assessment performance analysis.
5. To build a searchable knowledge base of KSSR-aligned teaching strategies and practice problems for teacher reference.

---

## PROJECT SCOPE

- **Target Users:** Malaysian primary school Mathematics teachers (Year 6)
- **Target Students:** Year 6 students (KSSR curriculum), ages 11–12
- **Subject:** Mathematics — specifically Fractions, Decimals, Percentages, Ratio, Integers, Algebra, Measurement, Geometry, Data Handling
- **Platform:** Mobile application (Flutter — Android and iOS)
- **AI Model:** Google Gemini 2.5 Flash (multimodal vision)
- **Backend:** Python FastAPI (local/cloud hosted)
- **Database:** Firebase Firestore (NoSQL cloud database)
- **Storage:** Firebase Cloud Storage (for uploaded images)
- **Authentication:** Firebase Authentication (email/password, teacher-only)
- **Language:** English (UI), with Malaysian context in content
- **NO OpenCV** — all image processing is done by Gemini Vision directly
- **FYP1 Scope:** Prototype with core AI diagnostic loop, class management, analytics, knowledge base, and worksheet generation. PDF export and cloud deployment are planned for FYP2.

---

## SIGNIFICANCE OF PROJECT

1. **Reduces teacher workload** — what takes 2–3 hours of manual marking can be done in minutes.
2. **Immediate AI-generated diagnostic feedback** — teachers know exactly what cognitive error each student made for each question.
3. **Personalised learning** — worksheets are generated based on individual student's past mistakes and personal interest theme, following the spirit of differentiated instruction recommended in the Malaysian KSSR framework.
4. **Scalable** — the system handles multiple classes, multiple students, and multiple assessments simultaneously.
5. **Addresses national education concern** — Malaysia's TIMSS and PISA scores in mathematics have been a point of concern. Tools that identify and address misconceptions early can contribute to improving outcomes.

---

## TECH STACK (FULL DETAIL)

### Frontend
- **Framework:** Flutter 3.x (Dart language)
- **Platform:** Android + iOS mobile app
- **State Management:** StatefulWidget (no external state management library)
- **Key Packages:**
  - `firebase_core`, `firebase_auth` — Authentication
  - `cloud_firestore` — Real-time NoSQL database
  - `firebase_storage` — Cloud file storage
  - `http` — HTTP requests to FastAPI backend
  - `image_picker` — Camera and gallery access
  - `file_picker` — PDF file picking
  - `flutter_math_fork` — LaTeX math equation rendering
  - `fl_chart` — Charts and graphs
  - `pdf`, `printing` — PDF generation and printing
  - `path_provider` — File system access
- **UI Design:** Material Design 3, dark theme, glassmorphism panels
- **Color Scheme:** Cyan (#6CE4E7), Orange (#FFA85A), Red (#FF6B61), Green (#5EE38A)
- **All screens** are in a single file: `frontend/lib/main.dart` (5,733 lines)

### Backend
- **Framework:** Python FastAPI
- **Server:** Uvicorn
- **AI:** Google Gemini 2.5 Flash via `google-genai` Python SDK (multimodal — accepts images and PDFs)
- **Database SDK:** `firebase-admin` Python SDK
- **Validation:** Pydantic models
- **File Handling:** `python-multipart` for multipart form uploads
- **Environment:** `python-dotenv` for `.env` configuration
- **Testing:** `pytest` with `test_main.py`
- **Main file:** `backend/main.py` (723 lines)

### Database & Cloud
- **Firebase Project ID:** techvision-c815c
- **Firestore:** NoSQL cloud database for all app data
- **Firebase Storage Bucket:** techvision-c815c.firebasestorage.app
- **Firebase Auth:** Email/password authentication
- **Admin Key:** `firebase-admin-key.json` (backend server-side access)
- **Security Rules:** Firestore rules enforce `ownerUid` — teachers can only access their own data

---

## APPLICATION ARCHITECTURE

```
Teacher (Mobile App — Flutter)
        |
        | HTTP multipart form-data (images/PDFs)
        v
FastAPI Backend (Python)
        |
        |---> Google Gemini 2.5 Flash API (AI Vision)
        |           Returns: JSON diagnosis / extracted scheme / generated questions
        |
        |---> Firebase Firestore (Save results)
        |---> Firebase Storage (Save uploaded images)
        
Teacher App <---> Firebase Firestore (Real-time streaming for UI)
```

---

## NAVIGATION STRUCTURE

The app has **5 bottom navigation tabs**:

1. **Snap** — New Assessment (scan student work) + Generate Worksheet
2. **Analysis** — Heatmap dashboard + Analytics
3. **Manage Class** — CRUD for classes and students
4. **Discover** — Knowledge base (teaching strategies + practice problems)
5. **Profile** — User info + settings + logout

---

## DETAILED FEATURE DESCRIPTIONS

---

### FEATURE 1: AUTHENTICATION (Sign In / Sign Up)

**Screen:** SignInScreen

**How it works:**
- Teacher enters email and password
- App calls Firebase Authentication
- If first-time login: auto-creates account (sign up)
- If existing account: signs in directly
- On success: navigates to MainShell (5-tab navigation)
- On failure: shows error message in red

**Technical detail:**
- Uses `FirebaseAuth.instance.signInWithEmailAndPassword()`
- Falls back to `createUserWithEmailAndPassword()` if user not found
- AuthGate widget streams auth state — automatically redirects to sign-in if logged out

---

### FEATURE 2: NEW ASSESSMENT FLOW (Core Feature)

**Screen:** NewAssessmentFlow (multi-step wizard)

**Purpose:** Teacher scans student homework/assessment papers, app sends to Gemini AI, gets per-question diagnosis, saves to Firestore.

**Step 0 — Select Class & Students:**
- Teacher selects their class (from Firestore `classes` collection)
- Checkbox list of students in that class (from Firestore `students` collection)
- Must select at least 1 student
- Assessment name auto-generated or teacher can rename

**Step 1 — Upload Answer Scheme:**
Two modes:

*Photo Mode:*
- Teacher uploads/photographs the question paper and answer scheme separately
- App sends both images to backend `POST /extract-scheme/` endpoint
- Gemini reads both images and extracts: question number, question text, correct answer, marks, calculation steps
- Result displayed as a list of extracted Q&A pairs
- Teacher reviews and confirms

*Manual Mode:*
- Teacher types up to 3 questions manually
- Fields: Question text, Correct answer, Marks, Calculation steps

**Step 2 — Scan Student Work (per student, one at a time):**
- For each selected student, teacher captures/uploads photo(s) of that student's handwritten answer paper
- Multiple photos supported (multi-page papers)
- App sends photos + answer scheme + student/class info to backend `POST /analyze-homework/`
- Gemini analyzes each photo and returns diagnosis

**Diagnosis Review Screen (after each student):**
- Shows list of all detected questions with:
  - Question number
  - Student's written answer (in LaTeX)
  - Whether correct or incorrect (green tick / red cross)
  - If incorrect: misconception type, cognitive error explanation, teacher feedback
  - Confidence score (0.0 to 1.0)
  - Yellow flag if confidence < 0.75 (needs teacher review)
- Teacher can enter Edit Mode to correct any misread answers
- Edit bottom sheet: teacher types corrected answer, system re-scores
- "Save" button: saves edits to Firestore `diagnostic_results` collection
- App automatically creates `mistake_book` entries for every incorrect answer

**Step 3 — Completion:**
- Shows success SnackBar
- Automatically advances to next student, or exits if all students done

---

### FEATURE 3: GENERATE WORKSHEET FLOW

**Screen:** WorksheetFlow (multi-step)

**Purpose:** Generate a personalised remedial worksheet for a student based on their past mistakes, themed around their interest.

**Step 1 — Select Student(s):**
- Teacher selects class → student(s) from roster

**Step 2 — Select Topic, Theme, Difficulty:**
- Topic: Fractions / Decimals / Percentages / Ratio / Integers / Algebra / Measurement / Geometry / Data
- Theme: Cars & Racing / Food & Cooking / Sports / Animals / Space & Science / Nature
- Difficulty: Basic / Intermediate / Advanced

**Step 3 — Generation:**
- App calls backend `POST /generate-worksheet/`
- Backend reads student's Mistake Book from Firestore (filtered by selected topic)
- Builds context of student's past errors and misconception types
- Gemini generates 10 multiple-choice questions (A/B/C/D) that:
  - Target the specific misconceptions the student has shown
  - Recontextualize the math problems using the student's interest theme (e.g., if student likes cars: "A racing car travels 3/4 of a 120km track...")
  - Match the selected difficulty tier
- Result: 10 questions with 4 options each, correct answer marked

**Step 4 — Display:**
- Worksheet shown in-app with all 10 questions
- Teacher can review before giving to student
- Saved to Firestore `worksheets` collection

**Note (FYP1):** PDF export is planned (packages installed) but not fully wired up — this is listed as FYP2 work.

---

### FEATURE 4: ANALYSIS PAGE (Heatmap Dashboard)

**Screen:** AnalysisPage

**Purpose:** Give teachers visual insight into class and individual student performance across all assessments.

**Assessment Selector:**
- Filter by specific assessment or view "All Assessments" combined

**When "All Assessments" selected:**
- **Student Performance Ranking:** Top 3 and bottom 3 students by average score (with color-coded progress bars)
- **Topic Mastery Ranking:** Which KSSR topics the class is strongest/weakest at
- **Question Difficulty Analysis:** Which question numbers most students got right vs. most got wrong
- **At-Risk Students:** Students averaging below 40% flagged in red

**When specific assessment selected:**
- **Mastery Star Rating:** 1–5 stars based on class average correctness %
- **Correct/Incorrect Percentages** for that assessment
- **Assessment Heatmap:** Visual grid
  - Rows = students
  - Columns = Q1, Q2, Q3, Q4... (question numbers)
  - Green cell = student got that question correct
  - Red cell = student got that question wrong
  - At a glance, teacher sees which questions the whole class struggled with
- **Per-student breakdown:** Each student's strengths and weaknesses listed

**Data Source:** All analytics computed client-side from `diagnostic_results` Firestore collection. No separate backend analytics endpoint needed — heatmap is a Flutter widget.

---

### FEATURE 5: MANAGE CLASS PAGE

**Screen:** ManageClassPage

**Purpose:** Full CRUD management of teacher's classes and students.

**Class Management:**
- Add new class (e.g., "6A", "6B", "6C")
- Delete class
- Horizontal scrollable class selector chips

**Student Management (within selected class):**
- Add student: name + interest theme
- Student ID auto-generated from name initials + number (e.g., "AS01")
- Edit student's interest theme (tap to change from picker)
- Delete student
- Student cards show: name, student ID, interest theme icon

**Interest Themes (6 options):**
- Cars & Racing 🚗
- Food & Cooking 🍕
- Sports ⚽
- Animals 🐾
- Space & Science 🚀
- Nature 🌿

**Why interest themes matter:** Used by the Worksheet Generator to recontextualize math problems into the student's preferred context — increasing engagement without changing the mathematical content.

**All CRUD operations:** Firestore `classes` and `students` collections, filtered by `ownerUid` so each teacher only sees their own data.

---

### FEATURE 6: DISCOVER PAGE (Knowledge Base)

**Screen:** DiscoverPage

**Purpose:** Browsable, searchable library of KSSR-aligned teaching strategies and practice problems for teacher reference and class assignment.

**Content (pre-seeded, hard-coded in frontend):**

*20 Teaching Strategy Cards covering:*
- Fractions (Adding/Subtracting Mixed Numbers, Multiplying Fractions)
- Decimals (Place Value, Decimal Operations)
- Percentages (Converting %, Finding % of a quantity)
- Ratio (Simplifying Ratio, Ratio Word Problems)
- Integers (Number Line, Operations with Negative Numbers)
- Algebra (Simple Equations, Substitution)
- Measurement (Unit Conversion, Area/Perimeter)
- Geometry (Angles, Properties of Shapes)
- Data (Bar Charts, Pie Charts, Averages)

Each card contains:
- Topic badge
- Title
- Explanation of the concept
- Common misconception tips
- Malaysian real-world context examples

*25 Practice Problems covering:*
- Basic / Standard / Advanced difficulty levels
- Real Malaysian context: ikan bilis (anchovies), pasar (market), rendang, race cars, Kuching-Sibu distance, percentage discounts
- Collapsible answers (tap to reveal)

**Filters:**
- Topic filter chips (All / Fractions / Decimals / ... / Data)
- Type filter (All / Strategies / Problems)
- Difficulty filter (All / Basic / Standard / Advanced)
- Full-text search across titles and questions

---

### FEATURE 7: PROFILE PAGE

**Screen:** ProfilePage

**Content:**
- User avatar with initials (from Firebase Auth display name)
- Teacher name and email (from Firebase Auth)
- AI Impact metrics display (decorative): "24 Hrs Saved", "1,200+ Errors Diagnosed"
- Settings tiles:
  - Default Remedial Tier: Intermediate
  - OCR Handwriting Sensitivity (UI only)
  - Subject Focus: Fractions & Mixed Ops
  - Firebase Cloud Sync status: Active (green)
  - Export Activity Log (UI only)
  - Notifications (UI only)
  - **Sign Out** (functional — calls `FirebaseAuth.instance.signOut()`)
- App version: v1.0.0

---

## BACKEND API ENDPOINTS (FULL DETAIL)

### GET /
**Purpose:** Health check
**Response:** `{ status: "ok", environment: "dev/prod", model: "gemini-2.5-flash" }`

---

### POST /analyze-homework/
**Purpose:** Core AI diagnostic endpoint — analyzes student handwritten work against answer scheme

**Input (multipart form):**
- `student_id` (string)
- `student_name` (string)
- `class_id` (string)
- `assessment_id` (string)
- `assessment_name` (string)
- `owner_uid` (string) — Firebase Auth UID of teacher
- `student_photos[]` (files) — one or more photos of student's handwritten work
- `answer_scheme` (optional file) — answer scheme image or PDF

**Processing:**
1. Receives images and metadata
2. Optionally uploads images to Firebase Storage (if ENABLE_STORAGE=true)
3. Builds Gemini prompt with all images + system prompt
4. Calls Gemini 2.5 Flash with retry logic (max 3 retries on 502 errors)
5. Parses JSON array response from Gemini
6. Validates with Pydantic `QuestionDiagnosis` model
7. Saves `diagnostic_results` document to Firestore
8. Creates `mistake_book` entries for every incorrect question
9. Returns full diagnosis

**Response (AnalyzeHomeworkResponse):**
```json
{
  "student_id": "string",
  "student_name": "string",
  "class_id": "string",
  "assessment_id": "string",
  "total_questions": 5,
  "correct_count": 3,
  "overall_confidence": 0.87,
  "needs_teacher_review": false,
  "questions": [
    {
      "question_number": 1,
      "original_equation_latex": "\\frac{1}{2} + \\frac{1}{3}",
      "student_answer_latex": "\\frac{2}{5}",
      "is_correct": false,
      "correct_answer_latex": "\\frac{5}{6}",
      "corrected_equation_latex": "\\frac{1}{2} + \\frac{1}{3} = \\frac{5}{6}",
      "cognitive_error": "Student added numerators and denominators separately instead of finding common denominator",
      "misconception_type": "denominator_addition_error",
      "topic": "Fractions",
      "confidence": 0.92,
      "needs_teacher_review": false,
      "teacher_feedback": "Remind student to find LCD before adding fractions"
    }
  ]
}
```

**Misconception Types (enumerated):**
- `denominator_addition_error` — added denominators instead of finding common denominator
- `common_denominator_error` — wrong common denominator calculation
- `arithmetic_error` — basic arithmetic mistake
- `multiplication_error` — multiplication procedure error
- `division_error` — division procedure error
- `percentage_error` — percentage calculation error
- `place_value_error` — decimal place value confusion
- `no_error` — correct answer
- `unclear_working` — handwriting too unclear to read
- `blank_answer` — student left blank

---

### POST /extract-scheme/
**Purpose:** Extract questions and answers from uploaded scheme documents

**Input (multipart form):**
- `question_paper` (file) — image of question paper
- `answer_scheme` (file) — image or PDF of answer scheme

**Processing:**
1. Receives both files
2. Sends to Gemini with scheme extraction system prompt
3. Gemini reads both documents and matches questions with answers
4. Returns structured array

**Response (ExtractSchemeResponse):**
```json
{
  "questions": [
    {
      "q": 1,
      "question": "Find the value of 1/2 + 1/3",
      "answer": "5/6",
      "marks": 2,
      "steps": "Find LCD=6, convert: 3/6 + 2/6 = 5/6"
    }
  ]
}
```

---

### POST /generate-worksheet/
**Purpose:** Generate personalised remedial worksheet for a student

**Input (multipart form):**
- `student_ids` (string, comma-separated)
- `student_names` (string, comma-separated)
- `class_id` (string)
- `owner_uid` (string)
- `topic` (string) — e.g., "Fractions"
- `theme` (string) — e.g., "Cars & Racing"
- `difficulty` (string) — "Basic" / "Intermediate" / "Advanced"

**Processing:**
1. Queries Firestore `mistake_book` collection for student's past errors filtered by topic
2. Builds context: list of student's misconception types and specific errors
3. Constructs Gemini prompt with: topic, theme, difficulty, student mistake history
4. Gemini generates 10 multiple-choice questions
5. Questions are thematically contextualized (e.g., car racing context for fraction problems)
6. Questions specifically target the misconceptions the student has shown
7. Saves to Firestore `worksheets` collection
8. Returns generated questions

**Response:**
```json
{
  "questions": [
    {
      "question_number": 1,
      "question_text": "A racing car completes 3/4 of a 120km track. How many km has it covered?",
      "option_a": "80 km",
      "option_b": "90 km",
      "option_c": "40 km",
      "option_d": "100 km",
      "correct_option": "B",
      "answer": "90 km"
    }
  ]
}
```

---

## FIRESTORE DATABASE SCHEMA (FULL DETAIL)

### Collection: `diagnostic_results`
One document per student per assessment scan.

| Field | Type | Description |
|-------|------|-------------|
| studentId | string | Student identifier |
| studentName | string | Student display name |
| classId | string | Class identifier |
| assessmentId | string | Assessment identifier |
| assessmentName | string | Human-readable assessment name |
| ownerUid | string | Teacher's Firebase Auth UID |
| totalQuestions | number | Total questions detected |
| correctCount | number | Number of correct answers |
| overallConfidence | number | Average Gemini confidence score |
| needsTeacherReview | boolean | True if any question flagged |
| studentPhotoUrls | array | Firebase Storage URLs of uploaded photos |
| questions | array | Array of QuestionDiagnosis objects (see above) |
| createdAt | timestamp | Server timestamp |

---

### Collection: `mistake_book`
One document per incorrect question per student. This is the central data store.

| Field | Type | Description |
|-------|------|-------------|
| studentId | string | Student identifier |
| studentName | string | Student name |
| classId | string | Class identifier |
| assessmentId | string | Which assessment this came from |
| ownerUid | string | Teacher's Firebase Auth UID |
| questionNumber | number | Question number |
| topic | string | KSSR topic (Fractions, Decimals, etc.) |
| originalQuestionLatex | string | Question in LaTeX format |
| studentAnswerLatex | string | Student's wrong answer in LaTeX |
| correctAnswerLatex | string | Correct answer in LaTeX |
| misconceptionType | string | Enumerated misconception type |
| cognitiveError | string | Human-readable error explanation |
| teacherFeedback | string | Actionable teacher guidance |
| confidence | number | Gemini confidence (0.0-1.0) |
| needsTeacherReview | boolean | Flagged for manual review |
| createdAt | timestamp | Server timestamp |

**The Mistake Book powers:**
- Analysis heatmaps (which topics/questions student struggles with)
- Worksheet generator (what to practice)
- Strength/weakness detection
- At-risk student identification

---

### Collection: `classes`
| Field | Type | Description |
|-------|------|-------------|
| name | string | Class name (e.g., "6A") |
| ownerUid | string | Teacher's Firebase Auth UID |

---

### Collection: `students`
| Field | Type | Description |
|-------|------|-------------|
| classId | string | Parent class ID |
| studentId | string | Auto-generated ID (initials + number) |
| name | string | Student full name |
| theme | string | Interest theme (Cars, Food, Sports, Animals, Space, Nature) |
| ownerUid | string | Teacher's Firebase Auth UID |

---

### Collection: `worksheets`
| Field | Type | Description |
|-------|------|-------------|
| studentIds | array | List of student IDs |
| studentNames | array | List of student names |
| classId | string | Class identifier |
| ownerUid | string | Teacher's Firebase Auth UID |
| topic | string | KSSR topic targeted |
| theme | string | Interest theme used |
| difficulty | string | Basic / Intermediate / Advanced |
| sourceMistakeCount | number | How many mistake book entries used |
| questions | array | 10 GeneratedWorksheetQuestion objects |
| createdAt | timestamp | Server timestamp |

---

### Collection: `knowledge_base`
Pre-seeded content (teaching strategies and problems). Read-only from app.

| Field | Type | Description |
|-------|------|-------------|
| topic | string | KSSR topic |
| title | string | Article/problem title |
| body | string | Full content |
| realWorldContext | string | Malaysian real-world example |
| yearLevel | number | Year level (6) |
| type | string | "strategy" or "problem" |
| difficulty | string | Basic / Standard / Advanced |

---

## KSSR TOPICS COVERED (9 Topics)
1. Fractions
2. Decimals
3. Percentages
4. Ratio
5. Integers
6. Algebra
7. Measurement
8. Geometry
9. Data Handling

---

## AI SYSTEM PROMPTS SUMMARY

### Main Diagnostic Prompt (SYSTEM_PROMPT)
Instructs Gemini to act as an expert Malaysian primary school mathematics marker. It is told to:
- Read all provided images of student handwritten work
- Identify each question number and the student's written answer
- Compare against the answer scheme (if provided)
- For each question: determine if correct, identify the specific cognitive error type, classify the KSSR topic, rate confidence, flag if handwriting is unclear
- Return a JSON array of QuestionDiagnosis objects
- Be sensitive to Malaysian number writing conventions and KSSR curriculum scope

### Scheme Extraction Prompt (SCHEME_EXTRACTION_PROMPT)
Instructs Gemini to:
- Read both the question paper and answer scheme images
- Match each question number with its correct answer, marks allocation, and calculation steps
- Return a structured JSON array

### Worksheet Generation Prompt (WORKSHEET_PROMPT)
Instructs Gemini to:
- Act as a Malaysian primary school math remediation specialist
- Given a student's specific past misconceptions and errors
- Generate 10 multiple-choice questions that target those exact misconceptions
- Reframe every question using the specified interest theme (e.g., all word problems set in car racing context)
- Match the specified difficulty level
- Ensure questions are pedagogically sound and KSSR Year 6 appropriate

---

## METHODOLOGY

The project follows the **Agile development methodology** with iterative sprints:

### Phase 1: Setup
- Flutter project created, Firebase connected, FastAPI backend initialized
- Firebase CLI deployed, Firestore security rules configured
- App package renamed to `com.teachvision.app`
- Environment separation (dev/prod via `.env` files)

### Phase 2: Backend Development
- `POST /analyze-homework/` endpoint built and tested
- Gemini API integrated with retry logic for 502 errors
- Pydantic validation models implemented
- Firebase Firestore and Storage integration complete
- Answer scheme extraction endpoint built
- Worksheet generation endpoint built
- Unit tests written (`test_main.py`)

### Phase 3: Frontend Development
- Firebase Auth + sign-in screen
- 5-tab navigation shell
- NewAssessmentFlow (multi-step wizard)
- WorksheetFlow
- AnalysisPage with heatmap
- ManageClassPage with full CRUD
- DiscoverPage with 20 teaching cards + 25 practice problems
- ProfilePage

### Phase 4: Integration & Testing
- End-to-end flow testing (scan → diagnose → save → display)
- Firestore security rules tested
- UI/UX refinement

---

## DEVELOPMENT TOOLS & ENVIRONMENT

| Tool | Version/Details |
|------|----------------|
| Flutter SDK | 3.x (Dart) |
| Python | 3.10+ |
| FastAPI | Latest |
| Firebase CLI | Latest |
| Google Gemini API | gemini-2.5-flash |
| VS Code | Primary IDE |
| Git | Version control |
| Android Studio | Android emulator/testing |
| Postman | API testing |
| Firebase Console | Database/Auth management |
| Operating System | Windows 11 |

---

## WHAT IS COMPLETE (FYP1)

### Backend
- ✅ POST /analyze-homework/ — full AI diagnostic with Firestore save
- ✅ POST /extract-scheme/ — answer scheme extraction
- ✅ POST /generate-worksheet/ — personalised worksheet generation
- ✅ Gemini 2.5 Flash integration with retry logic
- ✅ Pydantic validation for all endpoints
- ✅ Firebase Firestore and Storage integration
- ✅ Unit tests (test_main.py)
- ✅ Environment configuration (.env)

### Frontend
- ✅ Firebase Authentication (login/logout)
- ✅ NewAssessmentFlow (full multi-step scan + diagnosis)
- ✅ WorksheetFlow (full generation + display)
- ✅ AnalysisPage (heatmap + analytics)
- ✅ ManageClassPage (full CRUD)
- ✅ DiscoverPage (knowledge base with filters)
- ✅ ProfilePage (user info + logout)
- ✅ LaTeX math equation rendering
- ✅ Real-time Firestore streaming

### Database
- ✅ diagnostic_results collection
- ✅ mistake_book collection
- ✅ classes collection
- ✅ students collection
- ✅ worksheets collection
- ✅ Firebase Auth + ownerUid security rules

---

## WHAT IS PLANNED FOR FYP2 (NOT YET DONE)

- ❌ Worksheet PDF export (packages installed, not wired up)
- ❌ Backend cloud deployment (currently runs locally)
- ❌ Firestore composite indexes for complex heatmap queries
- ❌ Heatmap aggregation backend endpoint (currently computed client-side)
- ❌ Push notifications
- ❌ Bulk student import
- ❌ Teacher profile photo upload

---

## SAMPLE USE CASE SCENARIO (for report writing)

**Scenario: Cikgu Siti uses TeachVision after a Friday fraction test**

1. Cikgu Siti opens TeachVision and logs in with her teacher account.
2. She taps "New Assessment" and selects Class 6B.
3. She selects all 32 students in 6B.
4. She photographs the printed answer scheme using her phone camera. TeachVision automatically extracts all 10 questions and their answers using Gemini AI.
5. For each student, she takes a photo of their handwritten answer paper.
6. TeachVision sends each photo to the Gemini AI model, which reads the handwriting and diagnoses each answer.
7. For student Ahmad, TeachVision flags Question 3 (1/2 + 1/3): Ahmad wrote 2/5. Gemini identifies this as a "denominator_addition_error" — Ahmad added the denominators instead of finding the LCM. Confidence: 0.94.
8. The diagnosis is saved to Ahmad's Mistake Book.
9. After scanning all 32 students, Cikgu Siti opens the Analysis page. The heatmap shows Q3 is red for 27 out of 32 students — a class-wide misconception.
10. She decides to generate a remedial worksheet for Ahmad. Since Ahmad's interest theme is "Cars & Racing", TeachVision generates 10 fraction problems all framed as car racing scenarios. Ahmad is more engaged and completes the worksheet.
11. The whole process that normally takes Cikgu Siti 3 hours takes 25 minutes with TeachVision.

---

## KEY DIFFERENTIATORS FROM EXISTING APPS

| Feature | TeachVision | Generic Marking Apps | Traditional Methods |
|---------|------------|---------------------|---------------------|
| Handwriting OCR | ✅ Gemini Vision | ❌ | ❌ |
| Cognitive error diagnosis | ✅ Per question | ❌ Right/wrong only | ❌ |
| KSSR-aligned topics | ✅ Year 6 Math | ❌ Generic | ✅ |
| Personalised worksheets | ✅ Mistake-based + interest themed | ❌ | ❌ |
| Mistake Book history | ✅ Persistent tracking | ❌ | ❌ |
| Class heatmap | ✅ Visual | ❌ | ❌ |
| Malaysian context | ✅ KSSR, Bahasa Malaysia names | ❌ | ✅ |
| Teacher workload reduction | ✅ ~80% | Partial | ❌ |

---

## SIMILAR EXISTING SYSTEMS (for Literature Review)

1. **GradeScope** — University-level auto-grading, no handwriting OCR for primary school math, no cognitive error analysis
2. **Google Classroom** — Assignment submission and grading, no AI diagnosis, no misconception classification
3. **Seesaw** — Portfolio app for primary school, no auto-marking, no diagnostic AI
4. **Khan Academy** — Practice platform, not for marking teacher-assigned work, no handwriting input
5. **Photomath** — Solves math problems from photos, not for grading student work, no class management

**Gap TeachVision fills:** None of the above combine (1) handwriting OCR from photos, (2) cognitive error classification aligned to KSSR, (3) persistent student mistake tracking, and (4) personalised themed worksheet generation in a single teacher-facing mobile app.

---

## ABBREVIATIONS LIST

| Abbreviation | Full Form |
|-------------|-----------|
| AI | Artificial Intelligence |
| API | Application Programming Interface |
| CRUD | Create, Read, Update, Delete |
| KSSR | Kurikulum Standard Sekolah Rendah (National Primary School Standard Curriculum) |
| LCM | Lowest Common Multiple |
| LCD | Lowest Common Denominator |
| MCQ | Multiple Choice Question |
| OCR | Optical Character Recognition |
| UI | User Interface |
| UX | User Experience |
| SDK | Software Development Kit |
| NoSQL | Not Only SQL |
| PISA | Programme for International Student Assessment |
| TIMSS | Trends in International Mathematics and Science Study |
| UAT | User Acceptance Testing |
| FYP | Final Year Project |
| UTS | University of Technology Sarawak |

---

## INSTRUCTIONS FOR CLAUDE.AI

When writing the FYP report using this context:

1. **Report Title:** Use "TeachVision: An AI-Powered Homework Diagnostic and Remediation Tool for Malaysian Primary School Mathematics Teachers"
2. **Format:** Follow UTS FYP Template V5 structure — 5 chapters (Introduction, Literature Review, Methodology, Results & Discussion, Conclusion)
3. **Technical specs:** Times New Roman 12pt, 1.5 line spacing, justified, left margin 40mm, other margins 25mm
4. **Academic year:** SEM/FEB 2025/2026
5. **This is FYP1** — Results & Discussion chapter shows the implemented prototype. Future work covers FYP2 incomplete items.
6. **Writing style:** Academic English, third person where appropriate, cite references in APA format
7. **NO mention of OpenCV** — the system uses Google Gemini Vision API only, not OpenCV
8. **Emphasise:** The AI diagnostic capability (Gemini), the Mistake Book as central data architecture, the personalised worksheet generation, and the KSSR alignment
9. **Methodology to use:** Agile development methodology (iterative, sprint-based)
10. **Min 2 objectives** required per template

# Year 6 teaching packs

The module uses TeachVision's existing Year 6 mathematics curriculum catalogue,
class and study-group rosters, Supabase workspace snapshots, marking workflow,
AI work review and topic/skill-group TP records.

Discover offers AI pack creation and saved packs alongside the existing curriculum
resources. Assessments shows opened and assigned packs below its assessment lists.
Each assignment stores an immutable pack and pupil-roster snapshot and opens four
sections covering materials, assessment, pupil progress and intervention.

AI generation supplies timed lesson activities, an optional diagnostic quiz,
teaching notes, visual slide outlines, worked examples, practice, assessment and
fresh reassessment questions. Teachers can edit component text and questions,
regenerate a component, review materials, and export each component as PDF.
Notes, examples and slide outlines require validated diagram data. Fraction bars,
number lines, quantity bars and method steps render on screen and in PDFs.
Noto Sans is bundled with its SIL Open Font License for local PDF rendering.

A prompt field, example prompts and a copy action support requests in TeachVision
and external AI tools. Requests use selected curriculum objectives and anonymous
learning-need context. Targeted intervention carries the current assessment's
reviewed needs into a proposed pupil group and a new pack.

Assigning a reviewed pack creates a linked assessment with the saved question
paper, answer scheme, marks and pupil roster. A failed write publishes neither
assignment nor assessment. Reassessment uses fresh questions for the same skills.
Progress shows initial/latest scores, recorded needs and teacher-confirmed mastery.
Below 50% and 50-79% guide pack support. At 80% a teacher checks independent skill
use, resolved major misconceptions and written evidence before recording mastery.
Any changed result invalidates the previous confirmation. These pack thresholds
are prototype choices. Existing TP and below-40% work-photo handling apply through
the marking workflow.

The implementation uses EEF's emphasis on explicit objectives, diagnostic checks,
feedback and additional support. Classroom effectiveness needs teacher evaluation.
Sources include https://educationendowmentfoundation.org.uk/education-evidence/teaching-learning-toolkit/mastery-learning
and https://educationendowmentfoundation.org.uk/education-evidence/guidance-reports/maths-ks-2-3 .

Verification before publication includes 128 passing Flutter tests and 89 passing
backend tests, phone layouts at 320 px with 200% text, 390 px and 1440 px desktop,
PDF generation, reload, stale mastery, failed save and assignment snapshot checks.
Real Gemini output supplied eight components with six diagrams. Twelve numerical
answers in an earlier generated pack were checked with exact arithmetic. AI content,
mathematical reasoning and diagrams still require teacher review. Physical iPhone
printing/sharing, camera use and classroom usability remain manual checks.

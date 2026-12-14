"""Complete explicitly requested fictional assessments in one existing account.

Requires local reportlab and PyMuPDF packages for worksheet rendering.
Only example-account-v1 IDs are eligible. Archive before writing; reject stale
revisions. Original teacher records are preserved. TP and review entries are
fictional authored examples, with a separate reviewer identity and provenance.
"""
import argparse
import copy
import hashlib
import io
import json
import sys
import textwrap
from decimal import Decimal
from datetime import datetime, timezone, timedelta
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PREFIX = 'example-account-v1-'
STAMP = datetime.now(timezone.utc).astimezone(timezone(timedelta(hours=8))).isoformat()
VERSION = 'complete-examples-v2'


def marked_sheet(exam, pupil, rows):
    from reportlab.pdfgen import canvas
    import pymupdf as fitz
    pdf = io.BytesIO()
    page = canvas.Canvas(pdf, pagesize=(595, 842))
    page.setTitle('Mathematics marked work')
    page.setFillColorRGB(.09, .39, .28)
    page.setFont('Helvetica-Bold', 16)
    page.drawString(32, 806, 'Mathematics - marked work')
    page.setFillColorRGB(.12, .17, .14)
    page.setFont('Helvetica', 10)
    page.drawString(32, 784, exam['name'])
    page.drawString(32, 768, pupil['name'])
    y = 742
    for row in rows:
        for line in textwrap.wrap(f"Q{row['number']}. {row['question']}", 98):
            page.drawString(32, y, line)
            y -= 13
        answer = row['expected'] if row['marks'] == '2' else 'Method started; final calculation unfinished.' if Decimal(row['marks']) else 'Used an incorrect operation; final answer not correct.'
        page.drawString(42, y, 'Response: ' + answer)
        y -= 13
        page.drawString(42, y, f"Mark: {row['marks']}/2. Reviewed answer: {row['expected']}")
        y -= 22
    page.setFont('Helvetica-Bold', 11)
    page.drawString(32, max(30, y - 6), f"Total: {sum(Decimal(r['marks']) for r in rows)}/{exam['maximum']}")
    page.save()
    document = fitz.open(stream=pdf.getvalue(), filetype='pdf')
    image = document[0].get_pixmap(matrix=fitz.Matrix(1.5, 1.5)).tobytes('png')
    document.close()
    return image


def complete(workspace):
    result = copy.deepcopy(workspace)
    files = {}
    judgements = []
    changed = 0
    for exam in result['assessments']:
        if not exam['id'].startswith(PREFIX):
            continue
        if all(exam['results'].get(p['id'], {}).get('marking', {}).get('fixtureVersion') == VERSION for p in exam['pupils']):
            continue
        questions = exam['paperText'].splitlines()
        answers = exam['schemeText'].splitlines()
        assert len(questions) == len(answers) and questions
        exam.update(setupComplete=True, setupStep=2, setupFlowVersion=2, completedAt=STAMP)
        total = len(questions)
        for index, pupil in enumerate(exam['pupils']):
            previous = exam['results'].get(pupil['id'], {})
            marks = Decimal(previous['marks']) if previous.get('marks') is not None else Decimal([8, 7, 6, 9, 12, 14, 16, 18][index])
            marks = min(marks, Decimal(exam['maximum']))
            remaining = marks
            rows = []
            for number, (question, answer) in enumerate(zip(questions, answers), 1):
                earned = min(Decimal(2), remaining)
                remaining -= earned
                rows.append(dict(number=number, question=question.split('. ', 1)[1].replace(' [2 marks]', ''), expected=answer.split('. ', 1)[1].split('. Award')[0], marks=str(earned)))
            correct = sum(r['marks'] == '2' for r in rows)
            # Authored judgement profiles refer to described learning evidence.
            # The fixture does not implement a score-to-TP conversion.
            levels = [2, 3, 4, 5, 5, 4, 3, 4]
            level = levels[index]
            descriptors = {2:'Explains the basic idea with prompting; needs guidance to choose the operation.', 3:'Applies a familiar method in routine tasks, with some calculation or explanation gaps.', 4:'Selects and explains a suitable method for familiar problems and checks working.', 5:'Explains a strategy independently and checks whether answers fit the given context.'}
            descriptor = descriptors[level]
            fraction = 'fraction' in exam['id']
            note = ('Recheck the reciprocal before dividing fractions.' if fraction else 'Distinguish the percentage from the base quantity before calculating.') if correct < total else 'Explains the method and checks answers against the context.'
            needs = [] if correct == total else [dict(skillId=exam['skillIds'][-1], note=note, evidence=f"Questions {correct + 1}-{total}: incomplete or incorrect final answers in the attached marked work.", origin='teacher')]
            content = marked_sheet(exam, pupil, rows)
            file_id = 'example-complete-' + hashlib.sha256((exam['id'] + pupil['id'] + hashlib.sha256(content).hexdigest()).encode()).hexdigest()[:32]
            files[file_id] = content
            ref = dict(id=file_id, name='Marked mathematics work.png', mime='image/png', size=len(content))
            reason = descriptor + ' Judgement applies to this assessment skill group.'
            exam['results'][pupil['id']] = dict(pupilId=pupil['id'], status='marked', marks=str(marks), origin='fictional-fixture', needs=needs, files=[ref], findings=[], stage='reviewed', reviewNote=reason, error='', reviewedAt=STAMP, history=previous.get('history', []), marking=dict(teacherNote=note, correct=correct, total=total, checks={'explanation':descriptor, 'application':'Uses a familiar method with prompting.' if level == 2 else 'Applies the method to familiar problems and checks working.'}, state='confirmed', confirmedTp=level, confirmedAt=STAMP, fixtureVersion=VERSION, provenance='fictional-example', questionResults=rows))
            skills = sorted(exam['skillIds'])
            judgements.append(dict(id='example-complete-tp-' + hashlib.sha256((exam['id']+pupil['id']).encode()).hexdigest()[:24], classId=exam['classId'], pupilId=pupil['id'], pupilName=pupil['name'], scope='skillGroup', assessmentId=exam['id'], topicCode=None, skillIds=skills, level=level, descriptor=descriptor, curriculumReference='KSSR Semakan 2017, Year 6 Mathematics; assessment learning standards ' + ', '.join(s.split('-SP')[-1] for s in skills), referenceVersion='KSSR2017-Y6-TP-paraphrases-2026-11-15', reason=reason, teacherId='fictional-record-author', teacherName='Teacher', at=STAMP, previousId=None, learningReviewed=True, provenance='fictional-example', evidence=[dict(id='example-written-'+file_id, kind='written', description=f"{exam['name']}; {correct}/{total} correct answers; {marks}/{exam['maximum']} marks. {note}", at=STAMP, sourceId=exam['id'], attachmentIds=[file_id])]))
        changed += 1
    ids = {j['id'] for j in judgements}
    result['tpJudgements'] = judgements + [j for j in result.get('tpJudgements', []) if j['id'] not in ids]
    return result, files, changed


def install(repo, uid, apply=False, guidance=None):
    before = repo.load(uid)
    original = json.loads(before['raw'])
    updated, files, changed = complete(original)
    report = dict(applied=False, assessments=changed, writtenWork=len(files), topicSkillJudgements=sum(j['id'].startswith('example-complete-') for j in updated['tpJudgements']))
    if not changed or not apply:
        return report, updated
    if guidance is not None:
        for exam in updated['assessments']:
            if exam['id'].startswith(PREFIX) and exam.get('guidance') is None:
                exam['guidance'] = guidance(exam)
    repo.archive(uid, before['raw'])
    for file_id, content in files.items():
        repo.put_file(uid, file_id, content)
        assert repo.get_file(uid, file_id) == content
    raw = json.dumps(updated, ensure_ascii=False, separators=(',', ':'))
    repo.save(uid, raw, before['revision'])
    assert repo.load(uid)['raw'] == raw
    report.update(applied=True, archivedRevision=before['revision'])
    return report, updated


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--owner-uid', required=True)
    parser.add_argument('--apply', action='store_true')
    parser.add_argument('--fixture-out', type=Path)
    args = parser.parse_args()
    sys.path.insert(0, str(ROOT / 'backend'))
    from dotenv import load_dotenv
    from supabase_workspace import SupabaseWorkspaceRepository
    load_dotenv(ROOT / 'backend' / '.env')
    def guidance(exam):
        topic = 'division of fractions' if 'fraction' in exam['id'] else 'percentage quantities and everyday problems'
        return dict(summary='Assesses ' + topic + ' through written questions and explanations.', questionCount=len(exam['paperText'].splitlines()), checks=[dict(id='explanation', prompt='Can the pupil explain the method used?'), dict(id='application', prompt='Can the pupil apply the method to a familiar problem?')], origin='fictional-fixture')
    report, updated = install(SupabaseWorkspaceRepository.from_environment(), args.owner_uid, args.apply, guidance)
    if args.fixture_out:
        fixture = dict(version=1, settings={'schoolType':'SK','language':'en'}, packs=[], interventions=[], bookmarks=[], teacherProfile=None, provenance='fictional-example')
        for key in ['classes','groups','assessments']:
            fixture[key] = [r for r in updated[key] if r['id'].startswith(PREFIX)]
        fixture['tpJudgements'] = [j for j in updated['tpJudgements'] if j['id'].startswith('example-complete-')]
        args.fixture_out.write_text(json.dumps(fixture, ensure_ascii=False, indent=2)+'\n', encoding='utf-8')
    print(json.dumps(report, indent=2))


if __name__ == '__main__':
    main()

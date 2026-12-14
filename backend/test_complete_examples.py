import copy
import json
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'scripts'))
from complete_teacher_examples import complete


def test_completed_examples_have_consistent_marks_evidence_and_topic_tp():
    fixture = json.loads(Path('fixtures/teacher_examples_v1.json').read_text(encoding='utf-8'))
    fixture['assessments'].append({'id':'teacher-owned', 'results':{'kept':{'marks':'9'}}})
    original = copy.deepcopy(fixture)
    updated, files, count = complete(fixture)
    assert fixture == original
    assert count == 4 and len(files) == 24
    assert len(updated['tpJudgements']) == 24
    assert updated['assessments'][-1] == original['assessments'][-1]
    for exam in updated['assessments'][:-1]:
        assert exam['setupComplete'] and exam['completedAt']
        for pupil in exam['pupils']:
            result = exam['results'][pupil['id']]
            assert result['status'] == 'marked' and result['stage'] == 'reviewed'
            assert result['marking']['state'] == 'confirmed'
            assert sum(float(r['marks']) for r in result['marking']['questionResults']) == float(result['marks'])
            assert result['marking']['correct'] == sum(r['marks'] == '2' for r in result['marking']['questionResults'])
            ref = result['files'][0]
            assert files[ref['id']].startswith(b'\x89PNG') and len(files[ref['id']]) == ref['size']
    assert all(j['scope'] == 'skillGroup' and j['evidence'][0]['attachmentIds'] and j['teacherId'] == 'fictional-record-author' for j in updated['tpJudgements'])
    repeated, repeated_files, changed = complete(updated)
    assert repeated == updated and changed == 0 and not repeated_files

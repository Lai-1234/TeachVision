"""Single-account fixture installation must preserve teacher work and revisions."""
import copy
import json
import sys
from pathlib import Path

import pytest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'scripts'))
from seed_teacher_examples import FIXTURE, merge_examples, seed


def workspace():
    return {'version': 1, 'classes': [{'id': 'real-class', 'name': 'My class'}],
            'groups': [], 'assessments': [{'id': 'real-assessment', 'name': 'Teacher work'}],
            'packs': [], 'interventions': [], 'tpJudgements': [{'id': 'real-tp'}],
            'teacherProfile': {'name': 'Teacher'}, 'settings': {'language': 'ms'}}


class Repository:
    def __init__(self):
        self.raw = json.dumps(workspace())
        self.revision = 'original'
        self.archived = []
        self.saves = []
        self.conflict = False

    def load(self, uid):
        assert uid == 'only-this-account'
        return {'raw': self.raw, 'revision': self.revision}

    def archive(self, uid, raw):
        assert uid == 'only-this-account'
        self.archived.append(raw)

    def save(self, uid, raw, expected):
        assert uid == 'only-this-account'
        assert self.archived == [self.raw]
        assert expected == 'original'
        if self.conflict:
            raise RuntimeError('Concurrent edit')
        self.saves.append(raw)
        self.raw, self.revision = raw, 'new-revision'
        return {'revision': self.revision}


def test_dry_run_does_not_write_and_apply_preserves_existing_records():
    repo = Repository()
    before = json.loads(repo.raw)
    report = seed(repo, 'only-this-account')
    assert report['added'] == {'classes': 2, 'groups': 2, 'assessments': 4}
    assert not repo.archived and not repo.saves
    assert seed(repo, 'only-this-account', apply=True)['applied']
    after = json.loads(repo.raw)
    for key in ['teacherProfile', 'settings', 'tpJudgements', 'packs', 'interventions']:
        assert after[key] == before[key]
    assert after['classes'][:1] == before['classes']
    assert after['assessments'][:1] == before['assessments']
    assert json.loads(repo.archived[0]) == before


def test_rerun_keeps_edited_records_and_does_not_restore_deleted_assessments():
    fixture = json.loads(FIXTURE.read_text(encoding='utf-8'))
    first, _ = merge_examples(workspace(), fixture)
    first['classes'][1]['name'] = 'Teacher renamed this'
    first['assessments'] = first['assessments'][:1]
    untouched = copy.deepcopy(first)
    again, added = merge_examples(first, fixture)
    assert again == untouched
    assert not any(added.values())
    assert first == untouched


def test_revision_conflict_stops_without_overwriting_or_retrying():
    repo = Repository()
    before = repo.raw
    repo.conflict = True
    with pytest.raises(RuntimeError, match='Concurrent edit'):
        seed(repo, 'only-this-account', apply=True)
    assert repo.raw == before
    assert repo.archived == [before]
    assert not repo.saves


def test_fixture_has_no_fabricated_ai_results_or_confirmed_tp():
    fixture = json.loads(FIXTURE.read_text(encoding='utf-8'))
    assert fixture['provenance']['kind'] == 'fictional-example'
    assert fixture['tpJudgements'] == []
    assert 'demo' not in json.dumps(fixture).lower()
    for assessment in fixture['assessments']:
        assert assessment['guidance'] is None
        assert assessment['skillIds']
        for result in assessment['results'].values():
            assert not result['needs'] and not result['findings'] and not result['files']
            assert result['reviewedAt'] is None
            assert result['origin'] == 'fictional-fixture'

import json
from pathlib import Path
from types import SimpleNamespace
from unittest.mock import AsyncMock, patch
import pytest
from fastapi import FastAPI
from fastapi.testclient import TestClient
from combined_marking import add_combined_marking

SKILL = json.loads(Path(__file__).with_name('year6_skills.json').read_text(encoding='utf-8'))[0]['id']


def setup(payload):
    app = FastAPI()
    generate = AsyncMock(return_value=SimpleNamespace(text=json.dumps(payload)))
    add_combined_marking(app, SimpleNamespace(aio=SimpleNamespace(models=SimpleNamespace(generate_content=generate))), 'test-model')
    return TestClient(app), generate


def fields(**changes):
    data = dict(skill_ids=json.dumps([SKILL]), paper_text='Q1. 1+1; Q2. 2+2', scheme_text='2; 4', marks='2.5', maximum='4', correct='1', question_count='2', teacher_note='Explains one method; slips on the second calculation.', checks='{"Explained independently?":"Yes"}')
    data.update(changes)
    return data


def draft(**changes):
    value = dict(readable=True, summary='Limited evidence for this skill group.', suggestedTp=2, reason='Based on reported explanation, not marks alone.', needs=[dict(skillId=SKILL, note='Check calculation strategy.', evidence='Teacher reported a slip.')])
    value.update(changes)
    return value


def test_partial_credit_and_notes_produce_only_a_provisional_scoped_draft():
    client, generate = setup(draft())
    with patch('cloud_workspace.auth.verify_id_token', return_value={'uid': 'teacher'}):
        response = client.post('/combined-marking/', data=fields(), headers={'Authorization': 'Bearer token'})
    assert response.status_code == 200
    assert response.json()['suggestedTp'] == 2
    instruction = generate.call_args.kwargs['contents'][0]
    assert 'NEVER establishes TP6' in instruction
    assert 'no pupil images' in instruction
    assert generate.await_count == 1


@pytest.mark.parametrize('updates', [dict(marks='1'), dict(marks='NaN'), dict(correct='3'), dict(skill_ids='["unknown"]'), dict(question_count='0')])
def test_invalid_or_required_missing_evidence_never_calls_provider(updates):
    client, generate = setup(draft())
    with patch('cloud_workspace.auth.verify_id_token', return_value={'uid': 'teacher'}):
        response = client.post('/combined-marking/', data=fields(**updates), headers={'Authorization': 'Bearer token'})
    assert response.status_code == 400
    generate.assert_not_awaited()


def test_unreadable_work_cannot_suggest_tp_or_learning_needs():
    client, _ = setup(draft(readable=False, suggestedTp=6))
    with patch('cloud_workspace.auth.verify_id_token', return_value={'uid': 'teacher'}):
        response = client.post('/combined-marking/', data=fields(marks='1'), files={'pages': ('work.png', b'fictional-test-image', 'image/png')}, headers={'Authorization': 'Bearer token'})
    assert response.status_code == 200
    assert response.json()['suggestedTp'] is None
    assert response.json()['needs'] == []


def test_out_of_scope_findings_and_provider_details_are_rejected():
    client, _ = setup(draft(needs=[dict(skillId='invented', note='PRIVATE', evidence='PRIVATE')]))
    with patch('cloud_workspace.auth.verify_id_token', return_value={'uid': 'teacher'}):
        response = client.post('/combined-marking/', data=fields(), headers={'Authorization': 'Bearer token'})
    assert response.status_code == 502
    assert 'PRIVATE' not in response.text


def test_guidance_has_a_brief_summary_and_one_or_two_specific_checks():
    client, generate = setup(dict(summary='A short question-paper summary.', questionCount=2, checks=[dict(id='reasoning', prompt='Did the pupil explain a method independently?')]))
    with patch('cloud_workspace.auth.verify_id_token', return_value={'uid': 'teacher'}):
        response = client.post('/assessment-guidance/', data=fields(), headers={'Authorization': 'Bearer token'})
    assert response.status_code == 200
    assert len(response.json()['checks']) == 1
    assert generate.await_count == 1
    assert client.post('/assessment-guidance/', data=fields()).status_code == 401

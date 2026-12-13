import json
from types import SimpleNamespace
from unittest.mock import AsyncMock

from fastapi import FastAPI
from fastapi.testclient import TestClient
import pytest

from assessment_generation import add_assessment_generation

SKILL = 'MY-MATH-Y6-KSSR2017-SP2.1.1'


def question(index, kind='objective', **changes):
    value = dict(stem=f'Fictional fraction question {index}', kind=kind,
                 options=['1/2', '1/3', '1/4', '1/5'] if kind == 'objective' else [],
                 answer='A' if kind == 'objective' else '1/2', explanation='Worked explanation for teacher review.', marks=1, skillId=SKILL)
    value.update(changes)
    return value


def setup(payload):
    app = FastAPI()
    generate = AsyncMock(return_value=SimpleNamespace(text=json.dumps(payload)))
    add_assessment_generation(app, SimpleNamespace(aio=SimpleNamespace(models=SimpleNamespace(generate_content=generate))), 'test-model')
    return TestClient(app), generate


@pytest.fixture(autouse=True)
def development(monkeypatch):
    monkeypatch.setenv('APP_ENV', 'dev')


def test_real_generation_contract_and_need_context_have_no_database_side_effect():
    client, generate = setup(dict(title='Fraction practice', rationale='Review this draft.', questions=[question(1), question(2, 'subjective')]))
    response = client.post('/draft-assessment-questions/', json=dict(prompt='Practice dividing fractions', count=2, format='mixed',
        needs=[dict(skillId=SKILL, pupilCount=2, notes=['Multiplies without inverting the divisor.'])]))
    assert response.status_code == 200
    assert len(response.json()['questions']) == 2
    assert generate.await_count == 1
    context = json.loads(generate.call_args.kwargs['contents'][1])
    assert context['teacher_confirmed_needs'][0]['pupilCount'] == 2
    assert set(context) == {'teacher_request', 'school_type', 'teacher_confirmed_needs'}
    assert generate.call_args.kwargs['config'].response_mime_type == 'application/json'


@pytest.mark.parametrize('questions', [
    [question(1)],
    [question(1), question(1)],
    [question(1, answer='Z'), question(2)],
    [question(1, options=['1', '1', '2', '3']), question(2)],
    [question(1, options=['1', '2']), question(2)],
    [question(1, skillId='invented'), question(2)],
    [question(1, 'subjective', options=['A']), question(2, 'subjective')],
])
def test_invalid_ai_drafts_are_rejected_without_exposing_raw_response(questions):
    client, _ = setup(dict(title='PRIVATE_PROVIDER_TITLE', rationale='Draft', questions=questions))
    response = client.post('/draft-assessment-questions/', json=dict(prompt='Fractions for Year 6', count=2, format='objective'))
    assert response.status_code == 502
    assert 'PRIVATE_PROVIDER_TITLE' not in response.text


def test_mixed_and_selected_curriculum_scope_are_enforced():
    client, _ = setup(dict(title='Draft', rationale='', questions=[question(1), question(2)]))
    assert client.post('/draft-assessment-questions/', json=dict(prompt='Fractions for Year 6', count=2, format='mixed')).status_code == 502
    assert client.post('/draft-assessment-questions/', json=dict(prompt='Different skill', count=2, format='objective', skillIds=['MY-MATH-Y6-KSSR2017-SP2.3.1'])).status_code == 502


def test_provider_option_labels_are_normalised_before_duplicate_validation():
    client, _ = setup(dict(title='Draft', rationale='', questions=[question(1, options=['A) 1/2', 'B. 1/3', 'C) 1/4', 'D) 1/5']), question(2)]))
    response = client.post('/draft-assessment-questions/', json=dict(prompt='Fractions for Year 6', count=2, format='objective'))
    assert response.status_code == 200
    assert response.json()['questions'][0]['options'] == ['1/2', '1/3', '1/4', '1/5']


def test_invalid_input_and_missing_production_auth_do_not_call_provider(monkeypatch):
    client, generate = setup(dict(title='Draft', rationale='', questions=[question(1), question(2)]))
    request = dict(prompt='Fractions for Year 6', count=2, format='objective')
    assert client.post('/draft-assessment-questions/', json={**request, 'studentNames': ['PRIVATE_NAME']}).status_code == 422
    assert client.post('/draft-assessment-questions/', json={**request, 'language': 'ta'}).status_code == 400
    assert client.post('/draft-assessment-questions/', json={**request, 'skillIds': ['unknown']}).status_code == 400
    assert client.post('/draft-assessment-questions/', json={**request, 'needs': [dict(skillId=SKILL, pupilCount=1, notes=['x' * 501])]}).status_code == 413
    monkeypatch.setenv('APP_ENV', 'prod')
    assert client.post('/draft-assessment-questions/', json=request).status_code == 401
    assert generate.await_count == 0

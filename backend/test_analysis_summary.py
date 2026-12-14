import json
from types import SimpleNamespace
from unittest.mock import AsyncMock
from fastapi import FastAPI
from fastapi.testclient import TestClient
import pytest
import analysis_summary as module

SKILL = 'MY-MATH-Y6-KSSR2017-SP2.1.1'


def pupil(key='p1', **changes):
    return dict(key=key, classKey='class1', score=35, unmarked=0, absent=0, photosNeeded=1, reviewsNeeded=1, needs=[dict(skillId=SKILL, note='Check reciprocal')], **changes)


def draft():
    return dict(conclusion='Review pupil work before deciding support.', limitation='Missing photos limit the evidence.', focus=[dict(skillId=SKILL, pupilKeys=['p1'], reason='Recorded fraction need.', steps=['Model division using a fraction strip.'], check='Explain one new example.')], grouping=dict(decision='review_first', skillId='', pupilKeys=[], reason='Review the work first.'))


def setup(monkeypatch, response):
    monkeypatch.setattr(module, 'teacher_uid', lambda token: 'owner' if token == 'Bearer teacher' else (_ for _ in ()).throw(module.HTTPException(401, 'Sign in')))
    generate = AsyncMock(return_value=SimpleNamespace(text=json.dumps(response)))
    app = FastAPI()
    module.add_analysis_summary(app, SimpleNamespace(aio=SimpleNamespace(models=SimpleNamespace(generate_content=generate))), 'test-model')
    return TestClient(app), generate


def test_live_provider_contract_is_authenticated_structured_and_read_only(monkeypatch):
    client, generate = setup(monkeypatch, draft())
    body = dict(scope='assessment', language='en', pupils=[pupil()])
    assert client.post('/analysis-summary/', json=body).status_code == 401
    assert generate.await_count == 0
    response = client.post('/analysis-summary/', json=body, headers={'Authorization': 'Bearer teacher'})
    assert response.status_code == 200
    assert response.json()['focus'][0]['pupilKeys'] == ['p1']
    assert generate.await_count == 1
    assert json.loads(generate.call_args.kwargs['contents'][1]) == module.SummaryRequest(**body).model_dump()
    assert generate.call_args.kwargs['config'].response_mime_type == 'application/json'


@pytest.mark.parametrize('error', ['pupil', 'skill', 'unsupported_need', 'group', 'cross_class', 'existing'])
def test_unsupported_recommendations_rejected(monkeypatch, error):
    response = draft()
    pupils = [pupil(), pupil('p2')]
    if error == 'pupil': response['focus'][0]['pupilKeys'] = ['p999']
    if error == 'skill': response['focus'][0]['skillId'] = 'unknown'
    if error == 'unsupported_need': pupils[0]['needs'] = []
    if error in {'group', 'cross_class', 'existing'}:
        response['grouping'] = dict(decision='use_existing' if error == 'existing' else 'suggest', skillId=SKILL, pupilKeys=['p1', 'p2'], reason='Shared fraction need.')
        if error == 'group': pupils[1]['needs'] = []
        if error == 'cross_class': pupils[1]['classKey'] = 'another-class'
    client, _ = setup(monkeypatch, response)
    result = client.post('/analysis-summary/', json=dict(scope='assessment', pupils=pupils), headers={'Authorization':'Bearer teacher'})
    assert result.status_code == 502
    assert 'p999' not in result.text


def test_same_class_shared_need_allows_temporary_group(monkeypatch):
    response = draft()
    response['grouping'] = dict(decision='suggest', skillId=SKILL, pupilKeys=['p1', 'p2'], reason='Shared need; use a short practice group.')
    client, _ = setup(monkeypatch, response)
    assert client.post('/analysis-summary/', json=dict(scope='classRoom', pupils=[pupil(), pupil('p2')]), headers={'Authorization':'Bearer teacher'}).status_code == 200


def test_empty_and_duplicate_input_do_not_call_ai(monkeypatch):
    client, generate = setup(monkeypatch, draft())
    assert client.post('/analysis-summary/', json=dict(scope='assessment', pupils=[]), headers={'Authorization':'Bearer teacher'}).status_code == 422
    assert client.post('/analysis-summary/', json=dict(scope='assessment', pupils=[pupil(), pupil()]), headers={'Authorization':'Bearer teacher'}).status_code == 422
    assert generate.await_count == 0

from types import SimpleNamespace
from unittest.mock import AsyncMock
from fastapi import FastAPI
from fastapi.testclient import TestClient
from assessment_review import add_assessment_review

SKILL = 'MY-MATH-Y6-KSSR2017-SP2.1.1'

def setup_review(payload):
    import json
    generate = AsyncMock(return_value=SimpleNamespace(text=json.dumps(payload)))
    app=FastAPI()
    add_assessment_review(app,SimpleNamespace(aio=SimpleNamespace(models=SimpleNamespace(generate_content=generate))),'test-model')
    return TestClient(app), generate

def files():
    return [('pages',('work.jpg',b'work','image/jpeg')),('paper',('paper.pdf',b'paper','application/pdf')),('scheme',('scheme.pdf',b'scheme','application/pdf'))]

def finding(**changes):
    return dict(question='Q1',page=1,observed='3/4 divided by 1/8 = 3/32',interpretation='Check the meaning of division.',alternative='Could be a copying error.',check='Model eighths in three quarters.',skillId=SKILL,**changes)

def test_evidence_review_is_schema_checked_and_has_no_firestore_write(monkeypatch):
    monkeypatch.setenv('APP_ENV','dev')
    client,generate=setup_review(dict(readable=True,summary='Review Q1.',findings=[finding()]))
    response=client.post('/review-assessment/',files=files(),data={'language':'ms','school_type':'SK'})
    assert response.status_code==200
    assert response.json()['findings'][0]['skillId']==SKILL
    assert generate.await_count==1
    assert 'Bahasa Melayu' in generate.call_args.kwargs['contents'][0]
    assert generate.call_args.kwargs['config'].response_mime_type=='application/json'

def test_unreadable_cannot_produce_accepted_findings(monkeypatch):
    monkeypatch.setenv('APP_ENV','dev')
    client,_=setup_review(dict(readable=False,summary='Needs a clearer scan.',findings=[finding()]))
    assert client.post('/review-assessment/',files=files()).json()['findings']==[]

def test_unknown_skill_or_page_is_rejected(monkeypatch):
    monkeypatch.setenv('APP_ENV','dev')
    for changes in [dict(skillId='invented'),dict(page=9)]:
        f=finding();f.update(changes)
        client,_=setup_review(dict(readable=True,summary='Review.',findings=[f]))
        response=client.post('/review-assessment/',files=files())
        assert response.status_code==502
        assert 'invented' not in response.text

def test_production_requires_auth_and_bad_inputs_do_not_call_provider(monkeypatch):
    client,generate=setup_review(dict(readable=True,summary='',findings=[]))
    monkeypatch.setenv('APP_ENV','prod')
    assert client.post('/review-assessment/',files=files()).status_code==401
    monkeypatch.setenv('APP_ENV','dev')
    assert client.post('/review-assessment/',files=files(),data={'language':'ta'}).status_code==400
    bad=[('pages',('work.exe',b'bad','application/octet-stream')),*files()[1:]]
    assert client.post('/review-assessment/',files=bad).status_code==400
    assert generate.await_count==0


def test_typed_and_mixed_references_and_missing_reference_validation(monkeypatch):
    monkeypatch.setenv('APP_ENV', 'dev')
    client, generate = setup_review(dict(readable=True, summary='Review.', findings=[]))
    pupil = [('pages', ('work.jpg', b'work', 'image/jpeg'))]
    assert client.post('/review-assessment/', files=pupil).status_code == 400
    assert generate.await_count == 0
    text = {'paper_text': 'Q1. 3/4 divided by 1/8', 'scheme_text': 'Q1. 6 groups'}
    assert client.post('/review-assessment/', files=pupil, data=text).status_code == 200
    contents = generate.call_args.kwargs['contents']
    assert any(isinstance(part, str) and 'question_paper_text' in part for part in contents)
    assert any(isinstance(part, str) and 'answer_scheme_text' in part for part in contents)
    assert client.post('/review-assessment/', files=pupil + files()[1:2], data={'scheme_text': '6'}).status_code == 200
    assert client.post('/review-assessment/', files=pupil, data={**text, 'paper_text': 'x' * 60001}).status_code == 413


def test_timing_is_metadata_only_and_does_not_change_review_contract(monkeypatch, caplog):
    import logging
    monkeypatch.setenv('APP_ENV', 'dev')
    caplog.set_level(logging.INFO, logger='teachvision.review')
    client, generate = setup_review(dict(readable=True, summary='PRIVATE_RESPONSE', findings=[]))
    response = client.post('/review-assessment/', files=[('pages', ('PRIVATE_NAME.jpg', b'PRIVATE_WORK', 'image/jpeg'))],
                           data={'paper_text': 'PRIVATE_PAPER', 'scheme_text': 'PRIVATE_SCHEME'})
    assert response.status_code == 200
    assert response.headers['server-timing'].startswith('review_total;dur=')
    assert set(response.json()) == {'readable', 'summary', 'findings'}
    events = [r.getMessage() for r in caplog.records if r.name == 'teachvision.review']
    assert all(any('stage=' + stage in event for event in events)
               for stage in ['validation_and_input', 'provider', 'response_validation', 'request_total'])
    assert 'PRIVATE_' not in '\n'.join(events)
    assert generate.await_count == 1

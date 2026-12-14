import json
from types import SimpleNamespace
from unittest.mock import AsyncMock
import pytest
from fastapi import FastAPI, HTTPException
from fastapi.testclient import TestClient
import teaching_pack_translation as module


def setup(monkeypatch, output):
    def auth(token):
        if token != 'Bearer teacher': raise HTTPException(401, 'Sign in')
        return 'owner'
    monkeypatch.setattr(module, 'teacher_uid', auth)
    generate = AsyncMock(return_value=SimpleNamespace(text=json.dumps(output)))
    app = FastAPI()
    module.add_teaching_pack_translation(app, SimpleNamespace(aio=SimpleNamespace(models=SimpleNamespace(generate_content=generate))), 'test')
    return TestClient(app), generate


def test_requires_sign_in_and_preserves_numbers(monkeypatch):
    client, generate = setup(monkeypatch, {'strings':['Hitung 1/2 + 1/4.']})
    body = {'language':'ms', 'strings':['Calculate 1/2 + 1/4.']}
    assert client.post('/translate-teaching-pack/', json=body).status_code == 401
    assert generate.await_count == 0
    result = client.post('/translate-teaching-pack/', json=body, headers={'Authorization':'Bearer teacher'})
    assert result.status_code == 200
    assert result.json()['strings'] == ['Hitung 1/2 + 1/4.']


@pytest.mark.parametrize('output', [{'strings':['Hitung 1/3 + 1/4.']}, {'strings':[]}, {'strings':[None]}])
def test_rejects_numerical_drift_or_incomplete_translations(monkeypatch, output):
    client, generate = setup(monkeypatch, output)
    result = client.post('/translate-teaching-pack/', json={'language':'ms','strings':['Calculate 1/2 + 1/4.']}, headers={'Authorization':'Bearer teacher'})
    assert result.status_code == 502
    assert generate.await_count == 2


def test_bounds_input_and_rejects_workspace_fields(monkeypatch):
    client, generate = setup(monkeypatch, {'strings':['Teks']})
    for body in [{'language':'zh','strings':['Text']}, {'language':'ms','strings':['x'*7001]},
                 {'language':'ms','strings':['Text'],'pupilNames':['private']}]:
        assert client.post('/translate-teaching-pack/', json=body, headers={'Authorization':'Bearer teacher'}).status_code == 422
    assert generate.await_count == 0

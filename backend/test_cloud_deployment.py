from unittest.mock import patch

import pytest
from fastapi import FastAPI, HTTPException
from fastapi.testclient import TestClient

from deployment import add_production_boundary, workspace_repository
from migrate_workspace import migrate_teacher
from test_cloud_workspace import FirestoreWorkspaceRepository, MemoryDB, snapshot


def test_production_boundary_cors_and_retired_writes(monkeypatch):
    monkeypatch.setenv('APP_ENV', 'prod')
    app = FastAPI()
    add_production_boundary(app)
    @app.get('/healthz')
    def health():
        return {'status': 'ok'}
    @app.get('/workspace/')
    def workspace():
        return {'raw': None}
    client = TestClient(app)
    assert client.get('/healthz').status_code == 200
    assert client.get('/workspace/').status_code == 401
    assert client.post('/analyze-homework/').status_code == 410
    assert client.post('/generate-worksheet/').status_code == 410
    with patch('cloud_workspace.auth.verify_id_token', return_value={'uid': 'a'}):
        result = client.get('/workspace/', headers={'Authorization': 'Bearer fictional'})
    assert result.status_code == 200
    assert result.headers['cache-control'] == 'no-store'


def test_no_silent_production_fallback(monkeypatch):
    monkeypatch.setenv('APP_ENV', 'prod')
    monkeypatch.setenv('WORKSPACE_PROVIDER', 'firestore')
    with pytest.raises(RuntimeError):
        workspace_repository(MemoryDB())
    monkeypatch.setenv('WORKSPACE_PROVIDER', 'supabase')
    monkeypatch.delenv('SUPABASE_SECRET_KEY', raising=False)
    with pytest.raises(ValueError):
        workspace_repository(MemoryDB())


def test_local_supabase_cutover_cannot_write_through_legacy_firestore_api(monkeypatch):
    monkeypatch.setenv('APP_ENV', 'dev')
    monkeypatch.setenv('WORKSPACE_PROVIDER', 'supabase')
    app = FastAPI()
    add_production_boundary(app)
    calls = []
    @app.post('/analyze-homework/')
    @app.post('/generate-worksheet/')
    def legacy_write():
        calls.append('legacy write')
        return {'saved': True}
    client = TestClient(app)
    assert client.post('/analyze-homework/').status_code == 410
    assert client.post('/generate-worksheet/').status_code == 410
    assert calls == []


def test_migration_dry_run_verified_copy_and_preserved_conflict():
    with patch('cloud_workspace.firestore.transactional', lambda fn: fn):
        source = FirestoreWorkspaceRepository(MemoryDB())
        target = FirestoreWorkspaceRepository(MemoryDB())
        source.save('a', snapshot(), None)
        source.archive('a', snapshot('Archive'))
        source.put_file('a', 'photo', b'fictional-photo')
        before = dict(source.db.rows)
        report = migrate_teacher(source, target, 'a')
        assert report['files'] == 1 and report['applied'] is False
        assert not target.db.rows
        applied = migrate_teacher(source, target, 'a', apply=True)
        assert applied['applied'] is True
        assert source.db.rows == before
        assert target.load('a') == source.load('a')
        assert target.get_file('a', 'photo') == b'fictional-photo'
        assert len(target.archives('a')['archives']) == 2
        first = target.load('a')['revision']
        target.save('a', snapshot('Newer destination'), first)
        conflict = migrate_teacher(source, target, 'a', apply=True)
        assert conflict['conflictArchived'] is True
        assert target.load('a')['raw'] == snapshot('Newer destination')
        assert source.db.rows == before


def test_failed_photo_copy_never_publishes_current_workspace():
    with patch('cloud_workspace.firestore.transactional', lambda fn: fn):
        source = FirestoreWorkspaceRepository(MemoryDB())
        target = FirestoreWorkspaceRepository(MemoryDB())
        source.save('a', snapshot(), None)
        source.put_file('a', 'photo', b'fictional-photo')
        before = dict(source.db.rows)
        with patch.object(target, 'put_file', side_effect=HTTPException(503, 'Storage unavailable')):
            with pytest.raises(HTTPException):
                migrate_teacher(source, target, 'a', apply=True)
        assert target.load('a')['raw'] is None
        assert source.db.rows == before

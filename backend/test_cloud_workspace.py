import copy
import json
from datetime import datetime, timezone
from unittest.mock import patch
import pytest
from fastapi import FastAPI, HTTPException
from fastapi.testclient import TestClient
from cloud_workspace import FirestoreWorkspaceRepository, add_cloud_workspace, CHUNK_BYTES


class Snap:
    def __init__(self, path, value):
        self.id = path[-1]
        self.exists = value is not None
        self.value = value
    def to_dict(self):
        return copy.deepcopy(self.value)


class Ref:
    def __init__(self, db, path):
        self.db, self.path = db, path
    def document(self, key):
        return Ref(self.db, self.path + (key,))
    def collection(self, key):
        return Ref(self.db, self.path + (key,))
    def get(self, **kwargs):
        return Snap(self.path, self.db.rows.get(self.path))
    def order_by(self, *args, **kwargs):
        return self
    def limit(self, count):
        return self
    def stream(self, **kwargs):
        return [Snap(path, {**data, 'createdAt': datetime(2026, 12, 13, tzinfo=timezone.utc)})
                for path, data in self.db.rows.items() if path[:-1] == self.path]


class MemoryDB:
    def __init__(self):
        self.rows = {}
    def collection(self, key):
        return Ref(self, (key,))
    def transaction(self):
        return self
    def batch(self):
        return self
    def set(self, ref, value):
        self.rows[ref.path] = copy.deepcopy(value)
    def get_all(self, refs, **kwargs):
        return [ref.get() for ref in reversed(refs)]
    def commit(self, **kwargs):
        pass


def snapshot(name='Fictional class'):
    return json.dumps(dict(version=1, classes=[dict(id='fictional', name=name)], groups=[], assessments=[], packs=[], interventions=[]))


@pytest.fixture
def repository():
    with patch('cloud_workspace.firestore.transactional', lambda fn: fn):
        yield FirestoreWorkspaceRepository(MemoryDB())


def test_owner_isolation_revision_conflict_and_idempotent_retry(repository):
    first = repository.save('owner-a', snapshot(), None)['revision']
    assert repository.load('owner-a')['raw'] == snapshot()
    assert repository.load('owner-b')['raw'] is None
    assert repository.save('owner-a', snapshot(), None)['revision'] == first
    before = copy.deepcopy(repository.db.rows)
    with pytest.raises(HTTPException) as error:
        repository.save('owner-a', snapshot('Changed'), None)
    assert error.value.status_code == 409
    assert repository.db.rows == before
    second = repository.save('owner-a', snapshot('Changed'), first)['revision']
    assert first != second
    assert repository.load('owner-a')['raw'] == snapshot('Changed')


def test_binary_evidence_chunk_order_integrity_and_immutability(repository):
    data = b'fictional-photo' * (CHUNK_BYTES // 3)
    repository.put_file('a', 'file-1', data)
    assert repository.get_file('a', 'file-1') == data
    assert max(len(v['bytes']) for v in repository.db.rows.values() if 'bytes' in v) <= CHUNK_BYTES
    with pytest.raises(HTTPException) as missing:
        repository.get_file('b', 'file-1')
    assert missing.value.status_code == 404
    with pytest.raises(HTTPException) as immutable:
        repository.put_file('a', 'file-1', b'changed')
    assert immutable.value.status_code == 409
    assert repository.get_file('a', 'file-1') == data


def test_authentication_is_required_in_development_and_owner_cannot_be_spoofed(repository, monkeypatch):
    monkeypatch.setenv('APP_ENV', 'dev')
    app = FastAPI()
    add_cloud_workspace(app, repository)
    client = TestClient(app)
    assert client.get('/workspace/').status_code == 401
    assert client.post('/workspace/', json={'raw': snapshot()}).status_code == 401
    with patch('cloud_workspace.auth.verify_id_token', return_value={'uid': 'owner-a'}):
        result = client.post('/workspace/', headers={'Authorization': 'Bearer test'}, json={'raw': snapshot(), 'ownerUid': 'owner-b'})
        assert result.status_code == 200
    assert repository.load('owner-a')['raw'] == snapshot()
    assert repository.load('owner-b')['raw'] is None
    with patch('cloud_workspace.auth.verify_id_token', return_value={'uid': 'a', 'firebase': {'sign_in_provider': 'anonymous'}}):
        assert client.get('/workspace/', headers={'Authorization': 'Bearer test'}).status_code == 401


def test_archiving_never_changes_current_workspace(repository):
    repository.save('a', snapshot(), None)
    archived = repository.archive('a', snapshot('Archived example'))
    assert archived['archiveId']
    assert repository.load('a')['raw'] == snapshot()
    listed = repository.archives('a')['archives']
    assert listed[0]['id'] == archived['archiveId']
    assert repository.archived('a', archived['archiveId'])['raw'] == snapshot('Archived example')
    assert repository.archives('b')['archives'] == []
    with pytest.raises(HTTPException) as denied:
        repository.archived('b', archived['archiveId'])
    assert denied.value.status_code == 404

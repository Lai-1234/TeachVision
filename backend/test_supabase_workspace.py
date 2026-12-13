import hashlib
import json

import httpx
import pytest
from fastapi import HTTPException

from supabase_workspace import SupabaseWorkspaceRepository
from test_cloud_workspace import snapshot


class FakeSupabase:
    """HTTP contract fake, deliberately not a substitute for PostgreSQL tests."""
    def __init__(self):
        self.rows = {'teacher_workspaces': {}, 'teacher_workspace_archives': {}, 'teacher_evidence': {}}
        self.objects = {}
        self.requests = []
        self.fail = False
        self.fail_publish_once = False

    def handle(self, request):
        self.requests.append(request)
        if self.fail:
            return httpx.Response(500, json={'message': 'sensitive-provider-detail'})
        path = request.url.path
        if '/storage/v1/object/' in path:
            if request.method == 'POST':
                if path in self.objects:
                    return httpx.Response(400, json={'error': 'Duplicate'})
                self.objects[path] = request.content
                return httpx.Response(200, json={'Key': path})
            return httpx.Response(200, content=self.objects[path])
        if path.startswith('/rest/v1/rpc/'):
            body = json.loads(request.content)
            owner = body['p_owner']
            name = path.rsplit('/', 1)[1]
            if name == 'publish_teacher_evidence':
                if self.fail_publish_once:
                    self.fail_publish_once = False
                    return httpx.Response(503)
                key = owner, body['p_file_id']
                previous = self.rows['teacher_evidence'].get(key)
                if previous and previous['sha256'] != body['p_sha256']:
                    return httpx.Response(409, json={'code': 'PT409'})
                self.rows['teacher_evidence'][key] = dict(owner_uid=owner, file_id=body['p_file_id'],
                    sha256=body['p_sha256'], size=body['p_size'], object_key=body['p_object_key'])
                return httpx.Response(200, json={'sha256': body['p_sha256']})
            raw = body['p_raw']
            revision = hashlib.sha256(raw.encode()).hexdigest()
            if name == 'save_teacher_workspace':
                old = self.rows['teacher_workspaces'].get(owner, {})
                if old.get('revision') != revision and old.get('revision') != body['p_expected']:
                    return httpx.Response(409, json={'code': 'PT409'})
                self.rows['teacher_workspaces'][owner] = dict(owner_uid=owner, raw=raw, revision=revision)
                return httpx.Response(200, json={'revision': revision})
            self.rows['teacher_workspace_archives'][(owner, revision)] = dict(
                owner_uid=owner, id=revision, raw=raw, counts={}, created_at='2026-12-13T00:00:00Z')
            return httpx.Response(200, json={'archiveId': revision})
        table = path.rsplit('/', 1)[1]
        rows = list(self.rows[table].values())
        for field in ['owner_uid', 'file_id', 'id']:
            if field in request.url.params:
                assert request.url.params[field].startswith('eq.')
                value = request.url.params[field][3:]
                rows = [r for r in rows if r[field] == value]
        return httpx.Response(200, json=rows)


@pytest.fixture
def cloud():
    api = FakeSupabase()
    repo = SupabaseWorkspaceRepository('https://fictional.supabase.co', 'sb_secret_fictional',
        client=httpx.Client(transport=httpx.MockTransport(api.handle)))
    return repo, api


def test_workspace_owner_revision_retry_and_archive(cloud):
    repo, api = cloud
    assert repo.load('teacher-b') == {'raw': None, 'revision': None}
    revision = repo.save('teacher-a', snapshot(), None)['revision']
    assert repo.load('teacher-a')['raw'] == snapshot()
    assert repo.load('teacher-b')['raw'] is None
    assert repo.save('teacher-a', snapshot(), None)['revision'] == revision
    with pytest.raises(HTTPException) as exc:
        repo.save('teacher-a', snapshot('Changed'), None)
    assert exc.value.status_code == 409
    archive = repo.archive('teacher-a', snapshot('Archive'))['archiveId']
    assert repo.archives('teacher-a')['archives'][0]['id'] == archive
    assert repo.archived('teacher-a', archive)['raw'] == snapshot('Archive')
    with pytest.raises(HTTPException) as denied:
        repo.archived('teacher-b', archive)
    assert denied.value.status_code == 404
    for request in api.requests:
        assert request.headers['apikey'] == 'sb_secret_fictional'
        assert 'authorization' not in request.headers  # New keys aren't JWTs.


def test_evidence_retry_after_unpublished_object_and_private_ownership(cloud):
    repo, api = cloud
    photo = b'fictional-private-photo'
    api.fail_publish_once = True
    with pytest.raises(HTTPException):
        repo.put_file('a', 'photo-1', photo)
    with pytest.raises(HTTPException) as missing:
        repo.get_file('a', 'photo-1')
    assert missing.value.status_code == 404
    repo.put_file('a', 'photo-1', photo)
    assert repo.get_file('a', 'photo-1') == photo
    assert len(api.objects) == 1
    with pytest.raises(HTTPException) as cross_owner:
        repo.get_file('b', 'photo-1')
    assert cross_owner.value.status_code == 404
    with pytest.raises(HTTPException) as immutable:
        repo.put_file('a', 'photo-1', b'changed')
    assert immutable.value.status_code == 409
    assert all('teacher-evidence/' in key and '/a/' not in key for key in api.objects)


def test_integrity_and_failures_are_not_reported_as_empty_workspace(cloud):
    repo, api = cloud
    repo.save('a', snapshot(), None)
    api.rows['teacher_workspaces']['a']['raw'] = snapshot('tampered')
    with pytest.raises(HTTPException) as corrupt:
        repo.load('a')
    assert corrupt.value.status_code == 503
    api.fail = True
    with pytest.raises(HTTPException) as failed:
        repo.load('a')
    assert failed.value.status_code == 503
    assert 'sensitive-provider-detail' not in str(failed.value.detail)


def test_file_path_and_bytes_are_verified(cloud):
    repo, api = cloud
    repo.put_file('a', 'f', b'fictional')
    meta = api.rows['teacher_evidence'][('a', 'f')]
    original = meta['object_key']
    meta['object_key'] = 'another-owner/file'
    with pytest.raises(HTTPException):
        repo.get_file('a', 'f')
    meta['object_key'] = original
    api.objects[next(iter(api.objects))] = b'corrupt'
    with pytest.raises(HTTPException):
        repo.get_file('a', 'f')


def test_server_configuration_rejects_public_key_and_invalid_url():
    with pytest.raises(ValueError):
        SupabaseWorkspaceRepository('https://fictional.supabase.co', 'sb_publishable_public')
    with pytest.raises(ValueError):
        SupabaseWorkspaceRepository('http://fictional.supabase.co', 'sb_secret_test')
    repo = SupabaseWorkspaceRepository('https://fictional.supabase.co', 'legacy-service-role-jwt')
    assert repo.headers['Authorization'] == 'Bearer legacy-service-role-jwt'

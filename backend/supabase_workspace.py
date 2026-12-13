"""Supabase persistence behind the existing authenticated workspace API.

Only the Python server holds the Supabase secret. Firebase remains the identity
provider, so existing teacher UIDs, browser recovery copies and files keep their
owners. Clients cannot supply an owner or access the private bucket directly.
"""
import hashlib
import os
import re
from urllib.parse import urlsplit

import httpx
from fastapi import HTTPException

from cloud_workspace import MAX_FILE, checked_workspace


class SupabaseWorkspaceRepository:
    provider = 'supabase'
    def __init__(self, url, secret, *, bucket='teacher-evidence', client=None):
        parsed = urlsplit(url)
        if (parsed.scheme != 'https' or not parsed.hostname or parsed.username
                or parsed.password or parsed.query or parsed.fragment
                or parsed.path not in {'', '/'}):
            raise ValueError('SUPABASE_URL must be the HTTPS project origin.')
        if not secret or secret.startswith(('sb_publishable_', 'replace-')):
            raise ValueError('Set a server-only SUPABASE_SECRET_KEY, not a publishable key.')
        if not re.fullmatch(r'[a-z0-9-]{1,63}', bucket):
            raise ValueError('Invalid SUPABASE_EVIDENCE_BUCKET.')
        self.url, self.bucket = url.rstrip('/'), bucket
        # New secret keys are not JWTs; send them only in apikey. Legacy
        # service_role JWTs also require the Authorization header.
        headers = {'apikey': secret}
        if not secret.startswith('sb_secret_'):
            headers['Authorization'] = f'Bearer {secret}'
        self.client = client or httpx.Client(timeout=45, follow_redirects=False)
        self.headers = headers

    @classmethod
    def from_environment(cls):
        return cls(os.environ.get('SUPABASE_URL', ''),
                   os.environ.get('SUPABASE_SECRET_KEY', ''),
                   bucket=os.getenv('SUPABASE_EVIDENCE_BUCKET', 'teacher-evidence'))

    def _request(self, method, path, *, allow=(), **kwargs):
        headers = {**self.headers, **kwargs.pop('headers', {})}
        try:
            response = self.client.request(method, self.url + path, headers=headers, **kwargs)
        except httpx.HTTPError as exc:
            raise HTTPException(503, 'Online storage is unavailable. Your local copy is preserved; retry.') from exc
        if response.status_code in allow or 200 <= response.status_code < 300:
            return response
        if response.status_code == 409 or self._code(response) == 'PT409':
            raise HTTPException(409, 'Another device saved newer work, or this evidence already exists. Your local copy is preserved.')
        # Do not expose provider bodies, keys, queries or pupil content.
        raise HTTPException(503, 'Online storage could not complete this request. Your local copy is preserved; retry.')

    @staticmethod
    def _code(response):
        try:
            return response.json().get('code')
        except (ValueError, AttributeError):
            return None

    def _rows(self, table, uid, select, **params):
        return self._request('GET', f'/rest/v1/{table}', params={
            'owner_uid': f'eq.{uid}', 'select': select, **params,
        }).json()

    def _rpc(self, name, **body):
        return self._request('POST', '/rest/v1/rpc/' + name, json=body).json()

    @staticmethod
    def _checked(raw, digest):
        if not isinstance(raw, str) or hashlib.sha256(raw.encode()).hexdigest() != digest:
            raise HTTPException(503, 'Online record integrity check failed. Retry.')
        checked_workspace(raw)
        return raw

    def load(self, uid):
        rows = self._rows('teacher_workspaces', uid, 'raw,revision', limit=1)
        if not rows:
            return {'raw': None, 'revision': None}
        row = rows[0]
        return {'raw': self._checked(row['raw'], row['revision']), 'revision': row['revision']}

    def save(self, uid, raw, expected):
        checked_workspace(raw)
        return self._rpc('save_teacher_workspace', p_owner=uid, p_raw=raw, p_expected=expected)

    def archive(self, uid, raw):
        checked_workspace(raw)
        return self._rpc('archive_teacher_workspace', p_owner=uid, p_raw=raw)

    def archives(self, uid):
        rows = self._rows('teacher_workspace_archives', uid, 'id,created_at,counts',
                          order='created_at.desc', limit=20)
        return {'archives': [{'id': r['id'], 'createdAt': r['created_at'], 'counts': r['counts']} for r in rows]}

    def archived(self, uid, archive_id):
        if not re.fullmatch(r'[a-f0-9]{64}', archive_id):
            raise HTTPException(400, 'Invalid archive reference.')
        rows = self._rows('teacher_workspace_archives', uid, 'raw,id', id=f'eq.{archive_id}', limit=1)
        if not rows:
            raise HTTPException(404, 'Archive not found.')
        return {'raw': self._checked(rows[0]['raw'], archive_id)}

    def _file_meta(self, uid, file_id):
        rows = self._rows('teacher_evidence', uid, 'sha256,size,object_key', file_id=f'eq.{file_id}', limit=1)
        return rows[0] if rows else None

    @staticmethod
    def object_key(uid, file_id, digest):
        return '/'.join([hashlib.sha256(uid.encode()).hexdigest(),
                         hashlib.sha256(file_id.encode()).hexdigest(), digest])

    def put_file(self, uid, file_id, content):
        if not content or len(content) > MAX_FILE:
            raise HTTPException(413, 'Choose a nonempty file up to 10 MB.')
        digest = hashlib.sha256(content).hexdigest()
        existing = self._file_meta(uid, file_id)
        if existing:
            if existing['sha256'] != digest:
                raise HTTPException(409, 'An existing evidence file cannot be replaced. Attach a new file instead.')
            return {'sha256': digest}
        key = self.object_key(uid, file_id, digest)
        path = f'/storage/v1/object/{self.bucket}/{key}'
        uploaded = self._request('POST', path, content=content,
                                 headers={'Content-Type': 'application/octet-stream', 'x-upsert': 'false'},
                                 allow=(400, 409))
        if uploaded.status_code in {400, 409}:
            # A lost response can leave the immutable object without its DB
            # manifest. Publish only after checking the existing object bytes.
            try:
                code = uploaded.json().get('error') or uploaded.json().get('code')
            except (ValueError, AttributeError):
                code = None
            if uploaded.status_code != 409 and code not in {'Duplicate', 'ResourceAlreadyExists', 'KeyAlreadyExists'}:
                raise HTTPException(503, 'Private photo storage is unavailable. Retry.')
            stored = self._request('GET', path).content
            if stored != content:
                raise HTTPException(503, 'Evidence integrity check failed. Retry.')
        return self._rpc('publish_teacher_evidence', p_owner=uid, p_file_id=file_id,
                         p_sha256=digest, p_size=len(content), p_object_key=key)

    def get_file(self, uid, file_id):
        meta = self._file_meta(uid, file_id)
        if not meta:
            raise HTTPException(404, 'Evidence file not found.')
        key = self.object_key(uid, file_id, meta['sha256'])
        if key != meta['object_key']:
            raise HTTPException(503, 'Evidence ownership check failed.')
        content = self._request('GET', f'/storage/v1/object/{self.bucket}/{key}').content
        if len(content) != meta['size'] or hashlib.sha256(content).hexdigest() != meta['sha256']:
            raise HTTPException(503, 'Evidence integrity check failed. Retry.')
        return content

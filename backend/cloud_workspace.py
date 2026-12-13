"""Authenticated, owner-scoped Firestore workspaces and immutable evidence.

Binary chunks stay below Firestore's 1 MiB document limit. Cloud Storage is not
configured in this project. Revision checks prevent cross-device overwrites.
"""
import gzip
import hashlib
import json
import re

from fastapi import FastAPI, File, Header, HTTPException, UploadFile
from fastapi.responses import Response
from firebase_admin import auth, firestore
from pydantic import BaseModel, Field
from starlette.concurrency import run_in_threadpool

CHUNK_BYTES = 500_000
MAX_WORKSPACE = 8_000_000
MAX_FILE = 10 * 1024 * 1024


def teacher_uid(authorization: str | None) -> str:
    try:
        if not authorization or not authorization.startswith('Bearer '):
            raise ValueError('missing token')
        claims = auth.verify_id_token(authorization[7:], check_revoked=True)
        if claims.get('firebase', {}).get('sign_in_provider') == 'anonymous':
            raise ValueError('teacher account required')
        uid = claims['uid']
        if not isinstance(uid, str) or not uid:
            raise ValueError('invalid uid')
        return uid
    except Exception as exc:
        raise HTTPException(401, 'Sign in with your teacher account.') from exc


def checked_workspace(raw: str) -> dict:
    if len(raw.encode('utf-8')) > MAX_WORKSPACE:
        raise HTTPException(413, 'Workspace is too large; no data was overwritten.')
    try:
        data = json.loads(raw)
        if not isinstance(data, dict) or data.get('version') != 1:
            raise ValueError('version')
        for key in ['classes', 'groups', 'assessments', 'packs', 'interventions']:
            if not isinstance(data.get(key), list):
                raise ValueError(key)
        return data
    except (ValueError, TypeError) as exc:
        raise HTTPException(422, 'Invalid workspace snapshot.') from exc


class WorkspaceWrite(BaseModel):
    raw: str = Field(max_length=MAX_WORKSPACE)
    revision: str | None = Field(default=None, max_length=64)


class FirestoreWorkspaceRepository:
    provider = 'firestore'
    def __init__(self, db):
        self.db = db

    def root(self, uid):
        # Never use a caller-supplied owner or document path.
        key = hashlib.sha256(uid.encode()).hexdigest()
        return self.db.collection('teacher_workspaces').document(key)

    @staticmethod
    def chunks(data):
        return [data[i:i + CHUNK_BYTES] for i in range(0, len(data), CHUNK_BYTES)] or [b'']

    def load(self, uid):
        root = self.root(uid)
        state = root.get(timeout=15)
        if not state.exists:
            return {'raw': None, 'revision': None}
        meta = state.to_dict()
        rev = meta['revision']
        payload = self._read_parts(root.collection('revisions').document(rev), meta['parts'])
        raw = gzip.decompress(payload).decode('utf-8')
        if hashlib.sha256(raw.encode()).hexdigest() != rev:
            raise HTTPException(503, 'Workspace integrity check failed. Retry.')
        return {'raw': raw, 'revision': rev}

    def _read_parts(self, ref, count):
        if not isinstance(count, int) or count < 1 or count > 24:
            raise HTTPException(503, 'Incomplete cloud data. Retry.')
        parts = list(self.db.get_all([ref.collection('chunks').document(str(i)) for i in range(count)], timeout=20))
        values = {p.id: p.to_dict()['bytes'] for p in parts if p.exists}
        if len(values) != count:
            raise HTTPException(503, 'Incomplete cloud data. Retry.')
        return b''.join(values[str(i)] for i in range(count))

    def save(self, uid, raw, expected):
        data = checked_workspace(raw)
        encoded = raw.encode()
        revision = hashlib.sha256(encoded).hexdigest()
        chunks = self.chunks(gzip.compress(encoded))
        root = self.root(uid)

        @firestore.transactional
        def commit(transaction):
            current = root.get(transaction=transaction)
            old = current.to_dict() if current.exists else {}
            if old.get('revision') == revision:
                return revision  # Idempotent retry after an uncertain response.
            if old.get('revision') != expected:
                raise HTTPException(409, 'Another device saved newer work. Your local changes are preserved; reload before continuing.')
            ref = root.collection('revisions').document(revision)
            for i, part in enumerate(chunks):
                transaction.set(ref.collection('chunks').document(str(i)), {'bytes': part})
            transaction.set(ref, {'parts': len(chunks), 'ownerUid': uid})
            transaction.set(root, {'ownerUid': uid, 'revision': revision, 'parts': len(chunks),
                                   'updatedAt': firestore.SERVER_TIMESTAMP,
                                   'counts': {k: len(data[k]) for k in ['classes', 'groups', 'assessments']}})
            return revision
        return {'revision': commit(self.db.transaction())}

    def archive(self, uid, raw):
        data = checked_workspace(raw)
        key = hashlib.sha256(raw.encode()).hexdigest()
        root = self.root(uid).collection('archives').document(key)
        if root.get(timeout=15).exists:
            return {'archiveId': key}
        chunks = self.chunks(gzip.compress(raw.encode()))
        batch = self.db.batch()
        for i, part in enumerate(chunks):
            batch.set(root.collection('chunks').document(str(i)), {'bytes': part})
        batch.set(root, {'ownerUid': uid, 'parts': len(chunks), 'createdAt': firestore.SERVER_TIMESTAMP,
                         'counts': {k: len(data[k]) for k in ['classes', 'groups', 'assessments']}})
        batch.commit(timeout=20)
        return {'archiveId': key}

    def archives(self, uid):
        records = self.root(uid).collection('archives').order_by('createdAt', direction=firestore.Query.DESCENDING).limit(20).stream(timeout=15)
        return {'archives': [{'id': row.id, 'createdAt': row.to_dict()['createdAt'].isoformat(), 'counts': row.to_dict().get('counts', {})} for row in records]}

    def archived(self, uid, archive_id):
        if not re.fullmatch(r'[a-f0-9]{64}', archive_id):
            raise HTTPException(400, 'Invalid archive reference.')
        ref = self.root(uid).collection('archives').document(archive_id)
        snapshot = ref.get(timeout=15)
        if not snapshot.exists:
            raise HTTPException(404, 'Archive not found.')
        raw = gzip.decompress(self._read_parts(ref, snapshot.to_dict()['parts'])).decode()
        if hashlib.sha256(raw.encode()).hexdigest() != archive_id:
            raise HTTPException(503, 'Archive integrity check failed.')
        return {'raw': raw}

    def put_file(self, uid, file_id, content):
        if not content or len(content) > MAX_FILE:
            raise HTTPException(413, 'Choose a nonempty file up to 10 MB.')
        digest = hashlib.sha256(content).hexdigest()
        ref = self.root(uid).collection('evidence').document(hashlib.sha256(file_id.encode()).hexdigest())
        chunks = self.chunks(content)
        existing = ref.get(timeout=15)
        if existing.exists:
            if existing.to_dict()['sha256'] != digest:
                raise HTTPException(409, 'An existing evidence file cannot be replaced. Attach a new file instead.')
            return {'sha256': digest}
        # Stage content-addressed parts in bounded commits (the 10 MiB request
        # limit includes protocol overhead). Publish only the complete manifest.
        version = ref.collection('versions').document(digest)
        for start in range(0, len(chunks), 10):
            batch = self.db.batch()
            for i in range(start, min(start + 10, len(chunks))):
                batch.set(version.collection('chunks').document(str(i)), {'bytes': chunks[i]})
            batch.commit(timeout=20)

        @firestore.transactional
        def commit(transaction):
            old = ref.get(transaction=transaction)
            if old.exists:
                if old.to_dict()['sha256'] != digest:
                    raise HTTPException(409, 'An existing evidence file cannot be replaced. Attach a new file instead.')
                return
            transaction.set(ref, {'ownerUid': uid, 'fileId': file_id, 'sha256': digest, 'parts': len(chunks), 'size': len(content)})
        commit(self.db.transaction())
        return {'sha256': digest}

    def get_file(self, uid, file_id):
        ref = self.root(uid).collection('evidence').document(hashlib.sha256(file_id.encode()).hexdigest())
        snapshot = ref.get(timeout=15)
        if not snapshot.exists:
            raise HTTPException(404, 'Evidence file not found.')
        meta = snapshot.to_dict()
        content = self._read_parts(ref.collection('versions').document(meta['sha256']), meta['parts'])
        if len(content) != meta['size'] or hashlib.sha256(content).hexdigest() != meta['sha256']:
            raise HTTPException(503, 'Evidence integrity check failed. Retry.')
        return content


def add_cloud_workspace(app: FastAPI, repository):
    @app.get('/workspace/')
    def load(authorization: str | None = Header(default=None)):
        return {**repository.load(teacher_uid(authorization)),
                'provider': getattr(repository, 'provider', 'firestore')}

    @app.post('/workspace/')
    def save(data: WorkspaceWrite, authorization: str | None = Header(default=None)):
        uid = teacher_uid(authorization)
        checked_workspace(data.raw)
        return repository.save(uid, data.raw, data.revision)

    @app.post('/workspace/archive/')
    def archive(data: WorkspaceWrite, authorization: str | None = Header(default=None)):
        uid = teacher_uid(authorization)
        checked_workspace(data.raw)
        return repository.archive(uid, data.raw)

    @app.get('/workspace/archives/')
    def archives(authorization: str | None = Header(default=None)):
        return repository.archives(teacher_uid(authorization))

    @app.get('/workspace/archives/{archive_id}')
    def archived(archive_id: str, authorization: str | None = Header(default=None)):
        return repository.archived(teacher_uid(authorization), archive_id)

    def valid_file_id(value):
        if not re.fullmatch(r'[A-Za-z0-9_.:-]{1,180}', value):
            raise HTTPException(400, 'Invalid evidence reference.')

    @app.post('/workspace/evidence/{file_id}')
    async def put_file(file_id: str, file: UploadFile = File(...), authorization: str | None = Header(default=None)):
        uid = await run_in_threadpool(teacher_uid, authorization)
        valid_file_id(file_id)
        content = await file.read(MAX_FILE + 1)
        return await run_in_threadpool(repository.put_file, uid, file_id, content)

    @app.get('/workspace/evidence/{file_id}')
    def get_file(file_id: str, authorization: str | None = Header(default=None)):
        uid = teacher_uid(authorization)
        valid_file_id(file_id)
        return Response(repository.get_file(uid, file_id), media_type='application/octet-stream', headers={'Cache-Control': 'no-store', 'X-Content-Type-Options': 'nosniff'})

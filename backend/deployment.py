"""Deployment settings and production-only request boundary."""
import json
import os
from pathlib import Path

from fastapi import HTTPException
from fastapi.responses import JSONResponse
from firebase_admin import credentials
from starlette.concurrency import run_in_threadpool

from cloud_workspace import teacher_uid


def account_credentials():
    value = os.getenv('FIREBASE_ADMIN_JSON')
    if value:
        try:
            return credentials.Certificate(json.loads(value))
        except (ValueError, TypeError) as exc:
            raise RuntimeError('FIREBASE_ADMIN_JSON is invalid; check the server secret.') from exc
    path = os.getenv('GOOGLE_APPLICATION_CREDENTIALS') or str(Path(__file__).with_name('firebase-admin-key.json'))
    return credentials.Certificate(path)


def workspace_repository(db):
    provider = os.getenv('WORKSPACE_PROVIDER', 'firestore')
    if provider == 'supabase':
        from supabase_workspace import SupabaseWorkspaceRepository
        return SupabaseWorkspaceRepository.from_environment()
    if provider == 'firestore' and os.getenv('APP_ENV', 'dev') == 'dev':
        from cloud_workspace import FirestoreWorkspaceRepository
        return FirestoreWorkspaceRepository(db)
    raise RuntimeError('Set WORKSPACE_PROVIDER=supabase for cloud deployment. No storage fallback was used.')


def add_production_boundary(app):
    @app.middleware('http')
    async def require_teacher(request, call_next):
        # A Supabase cutover must not leave the old API writing a second store,
        # including when the local preview still runs in development mode.
        if (os.getenv('APP_ENV', 'dev') == 'prod' or os.getenv('WORKSPACE_PROVIDER') == 'supabase') and request.url.path in {'/analyze-homework/', '/generate-worksheet/'}:
            return JSONResponse({'detail': 'Open the assessment workspace to mark work or generate questions.'}, status_code=410)
        if os.getenv('APP_ENV', 'dev') == 'prod':
            # Keep preflight and liveness public. Retired Firestore write APIs
            # must never write to a second database after the Supabase cutover.
            if request.method != 'OPTIONS' and request.url.path not in {'/', '/healthz'}:
                try:
                    await run_in_threadpool(teacher_uid, request.headers.get('authorization'))
                except HTTPException as exc:
                    return JSONResponse({'detail': exc.detail}, status_code=exc.status_code)
        response = await call_next(request)
        if request.url.path.startswith('/workspace'):
            response.headers['Cache-Control'] = 'no-store'
        response.headers['X-Content-Type-Options'] = 'nosniff'
        return response

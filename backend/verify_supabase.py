"""Live synthetic-only workspace verification; never evaluates pupil work.

Run against a temporary production-mode API before switching the normal app:
python backend/verify_supabase.py --api-url http://127.0.0.1:8002 --run
Creates two random Firebase users and only their own Supabase fixture records.
Cleanup is restricted to those users/object keys; historical data is untouched.
"""
import argparse
import base64
import hashlib
import json
import re
import time
import uuid
from pathlib import Path
from urllib.parse import urlsplit

import firebase_admin
import httpx
from dotenv import load_dotenv
from firebase_admin import auth

from deployment import account_credentials
from supabase_workspace import SupabaseWorkspaceRepository

ROOT = Path(__file__).resolve().parents[1]


def verify(api_url, report_path):
    load_dotenv(ROOT / 'backend' / '.env')
    if not firebase_admin._apps:
        firebase_admin.initialize_app(account_credentials())
    repository = SupabaseWorkspaceRepository.from_environment()
    config = (ROOT / 'frontend' / 'lib' / 'firebase_options.dart').read_text(encoding='utf-8')
    web = config.split('static const FirebaseOptions web =', 1)[1].split(');', 1)[0]
    public_key = re.search(r"apiKey:\s*'([^']+)'", web).group(1)
    uids = ['synthetic-supabase-check-' + uuid.uuid4().hex for _ in range(2)]
    report = {'syntheticOnly': True, 'aiCalls': 0, 'checks': {}, 'cleanup': []}
    attempted = []
    objects = set()
    client = httpx.Client(timeout=90, follow_redirects=False)

    def expect(condition, label):
        if not condition:
            raise AssertionError(label)
        report['checks'][label] = True

    def api(method, path, **kwargs):
        return client.request(method, api_url.rstrip('/') + path, **kwargs)

    def sign_in(uid):
        attempted.append(uid)
        custom = auth.create_custom_token(uid).decode()
        response = client.post('https://identitytoolkit.googleapis.com/v1/accounts:signInWithCustomToken',
                               params={'key': public_key}, json={'token': custom, 'returnSecureToken': True})
        if response.status_code != 200:
            raise AssertionError('Synthetic Firebase sign-in failed')
        return {'Authorization': 'Bearer ' + response.json()['idToken']}

    try:
        a, b = sign_in(uids[0]), sign_in(uids[1])
        health = api('GET', '/healthz')
        expect(health.status_code == 200 and health.json()['workspaceProvider'] == 'supabase', 'apiUsesSupabase')
        expect(api('GET', '/workspace/').status_code == 401, 'unauthenticatedRejected')
        raw = json.dumps({'version': 1, 'classes': [{'id': 'synthetic', 'name': 'Synthetic verification', 'pupils': []}],
                          'groups': [], 'assessments': [], 'interventions': [], 'packs': []}, ensure_ascii=False)
        started = time.perf_counter()
        saved = api('POST', '/workspace/', headers=a, json={'raw': raw, 'revision': None})
        expect(saved.status_code == 200, 'workspaceSaved')
        report['workspaceSaveSeconds'] = round(time.perf_counter() - started, 3)
        revision = saved.json()['revision']
        loaded = api('GET', '/workspace/', headers=a)
        expect(loaded.status_code == 200 and loaded.json()['raw'] == raw and loaded.json()['provider'] == 'supabase', 'exactWorkspaceRoundtrip')
        expect(loaded.headers.get('Cache-Control') == 'no-store', 'privateResponsesNotCached')
        expect(api('GET', '/workspace/', headers=b).json()['raw'] is None, 'otherAccountWorkspaceEmpty')
        expect(api('POST', '/workspace/', headers=a, json={'raw': raw, 'revision': None}).json()['revision'] == revision, 'workspaceRetryIdempotent')
        changed = raw.replace('Synthetic verification', 'Changed synthetic verification')
        expect(api('POST', '/workspace/', headers=a, json={'raw': changed, 'revision': None}).status_code == 409, 'staleRevisionRejected')
        saved_again = api('POST', '/workspace/', headers=a, json={'raw': changed, 'revision': revision})
        expect(saved_again.status_code == 200 and api('GET', '/workspace/', headers=a).json()['raw'] == changed, 'correctRevisionUpdated')
        # An owner field in a request never changes the token-derived owner.
        other_raw = raw.replace('Synthetic verification', 'Other synthetic account')
        spoof = api('POST', '/workspace/', headers=b, json={'raw': other_raw, 'ownerUid': uids[0]})
        expect(spoof.status_code == 200 and api('GET', '/workspace/', headers=a).json()['raw'] == changed,
               'callerCannotSpoofOwner')
        archived = api('POST', '/workspace/archive/', headers=a, json={'raw': raw})
        expect(archived.status_code == 200, 'archiveSaved')
        archive_id = archived.json()['archiveId']
        expect(api('GET', '/workspace/archives/' + archive_id, headers=a).json()['raw'] == raw, 'exactArchiveRoundtrip')
        expect(api('GET', '/workspace/archives/' + archive_id, headers=b).status_code == 404, 'otherAccountArchiveDenied')

        png = base64.b64decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jRZkAAAAASUVORK5CYII=')
        file_id = 'synthetic-photo'
        object_key = repository.object_key(uids[0], file_id, hashlib.sha256(png).hexdigest())
        objects.add(object_key)
        uploaded = api('POST', '/workspace/evidence/' + file_id, headers=a,
                       files={'file': ('synthetic.png', png, 'image/png')})
        expect(uploaded.status_code == 200, 'privatePhotoUploaded')
        downloaded = api('GET', '/workspace/evidence/' + file_id, headers=a)
        expect(downloaded.status_code == 200 and downloaded.content == png, 'exactPhotoRoundtrip')
        expect(api('GET', '/workspace/evidence/' + file_id, headers=b).status_code == 404, 'otherAccountPhotoDenied')
        expect(api('POST', '/workspace/evidence/' + file_id, headers=a,
                   files={'file': ('different.png', b'changed bytes', 'image/png')}).status_code == 409,
               'photoCannotBeReplaced')
        public = client.get(repository.url + '/storage/v1/object/public/' + repository.bucket + '/' + object_key)
        expect(public.status_code in {400, 401, 403, 404}, 'publicPhotoDownloadDenied')
        # Lost manifest response recovery: existing immutable bytes must be
        # checked before the upload publishes the manifest again.
        repository._request('DELETE', '/rest/v1/teacher_evidence', params={
            'owner_uid': 'eq.' + uids[0], 'file_id': 'eq.' + file_id})
        recovered = api('POST', '/workspace/evidence/' + file_id, headers=a,
                        files={'file': ('synthetic.png', png, 'image/png')})
        expect(recovered.status_code == 200 and api('GET', '/workspace/evidence/' + file_id, headers=a).content == png,
               'duplicateObjectRecoveryPassed')
        expect(api('POST', '/analyze-homework/').status_code == 410, 'retiredFirestoreWritesDisabledInProduction')
        report['passed'] = True
    except Exception as exc:
        report['passed'] = False
        report['failureType'] = type(exc).__name__
        if isinstance(exc, AssertionError):
            report['failedCheck'] = str(exc)  # Only controlled labels, no responses/keys.
    finally:
        for uid in attempted:
            clean = {'supabase': False, 'firebase': False}
            try:
                if uid not in uids or not uid.startswith('synthetic-supabase-check-'):
                    raise ValueError('Refused unscoped cleanup')
                keys = [key for key in objects if key.startswith(hashlib.sha256(uid.encode()).hexdigest() + '/')]
                if keys:
                    repository._request('DELETE', '/storage/v1/object/' + repository.bucket, json={'prefixes': keys})
                for table in ['teacher_evidence', 'teacher_workspace_archives', 'teacher_workspaces']:
                    repository._request('DELETE', '/rest/v1/' + table, params={'owner_uid': 'eq.' + uid})
                clean['supabase'] = repository.load(uid)['raw'] is None and not repository.archives(uid)['archives']
            except Exception:
                clean['supabase'] = False
            try:
                auth.delete_user(uid)
                clean['firebase'] = True
            except auth.UserNotFoundError:
                clean['firebase'] = True
            except Exception:
                pass
            report['cleanup'].append(clean)
        report['cleanupPassed'] = all(all(item.values()) for item in report['cleanup'])
        report_path.parent.mkdir(parents=True, exist_ok=True)
        report_path.write_text(json.dumps(report, indent=2), encoding='utf-8')
        print(json.dumps(report, indent=2))
        client.close()
        repository.client.close()
    return report['passed'] and report['cleanupPassed']


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--api-url', default='http://127.0.0.1:8002')
    parser.add_argument('--run', action='store_true', help='Run synthetic live writes and scoped cleanup')
    parser.add_argument('--report', type=Path, default=ROOT / 'tmp' / 'supabase-migration-20261214' / 'live-api-checks.json')
    args = parser.parse_args()
    parsed = urlsplit(args.api_url)
    if not parsed.hostname or parsed.username or parsed.password or parsed.query or parsed.fragment:
        parser.error('Use an API origin without credentials or query parameters.')
    if parsed.scheme != 'https' and not (parsed.scheme == 'http' and parsed.hostname in {'127.0.0.1', 'localhost'}):
        parser.error('Only loopback HTTP or a hosted HTTPS API is supported.')
    if not args.run:
        parser.error('Pass --run to perform synthetic live checks.')
    raise SystemExit(0 if verify(args.api_url, args.report) else 1)


if __name__ == '__main__':
    main()

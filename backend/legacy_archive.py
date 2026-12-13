"""Lossless JSON encoding for the old prototype's historical Firestore records.

These are unconfirmed legacy suggestions, not current pupil diagnoses. Ownership
is retained as reported, never inferred or automatically published to Analysis.
"""
import base64
import hashlib
import json
from datetime import date, datetime


COLLECTIONS = ('diagnostic_results', 'mistake_book', 'worksheets')


def json_value(value):
    if value is None or isinstance(value, (str, bool, int)):
        return value
    if isinstance(value, float):
        # Firestore permits NaN/Infinity; JSON does not. Preserve them explicitly.
        import math
        if not math.isfinite(value):
            return {'__firestore_type': 'float', 'value': str(value)}
        return value
    if isinstance(value, datetime):
        formatted = value.rfc3339() if hasattr(value, 'rfc3339') else value.isoformat()
        return {'__firestore_type': 'timestamp', 'value': formatted}
    if isinstance(value, date):
        return {'__firestore_type': 'date', 'value': value.isoformat()}
    if isinstance(value, bytes):
        return {'__firestore_type': 'bytes', 'value': base64.b64encode(value).decode('ascii')}
    if isinstance(value, dict):
        return {k: json_value(v) for k, v in value.items()}
    if isinstance(value, (list, tuple)):
        return [json_value(v) for v in value]
    if hasattr(value, 'path'):
        return {'__firestore_type': 'reference', 'value': value.path}
    if hasattr(value, 'latitude') and hasattr(value, 'longitude'):
        return {'__firestore_type': 'geopoint', 'latitude': value.latitude, 'longitude': value.longitude}
    raise ValueError('Unsupported Firestore value; no record was silently omitted.')


def export_records(db, project_id):
    records = []
    for collection in COLLECTIONS:
        for doc in db.collection(collection).stream(timeout=30):
            data = doc.to_dict()
            raw = json.dumps(json_value(data), sort_keys=True, ensure_ascii=False,
                             separators=(',', ':'), allow_nan=False)
            records.append({
                'source_project': project_id,
                'source_collection': collection,
                'source_id': doc.id,
                'source_sha256': hashlib.sha256(raw.encode()).hexdigest(),
                'reported_owner_uid': data.get('ownerUid') or data.get('owner_uid') or None,
                'payload_raw': raw,
            })
    return records


def manifest_hash(records):
    manifest = ''.join(f"{r['source_collection']}/{r['source_id']}/{r['source_sha256']}\n"
                       for r in sorted(records, key=lambda r: (r['source_collection'], r['source_id'], r['source_sha256'])))
    return hashlib.sha256(manifest.encode()).hexdigest()


def export_all_records(db, project_id, *, maximum=10000):
    """Include nested collections, even beneath a missing parent document."""
    records = []

    def walk(collection):
        path = (f'{collection.parent.path}/{collection.id}'
                if collection.parent is not None else collection.id)
        refs = list(collection.list_documents(timeout=30))
        if refs:
            for document in db.get_all(refs, timeout=30):
                if not document.exists:
                    continue
                data = document.to_dict()
                raw = json.dumps(json_value(data), sort_keys=True, ensure_ascii=False,
                                 separators=(',', ':'), allow_nan=False)
                records.append({
                    'source_project': project_id,
                    'source_collection': path,
                    'source_id': document.id,
                    'source_sha256': hashlib.sha256(raw.encode()).hexdigest(),
                    'reported_owner_uid': data.get('ownerUid') or data.get('owner_uid') or None,
                    'payload_raw': raw,
                })
                if len(records) > maximum:
                    raise ValueError('Export exceeds the review limit; no source data was changed.')
        for ref in refs:
            for child in ref.collections(timeout=20):
                walk(child)

    for collection in db.collections(timeout=30):
        walk(collection)
    return records

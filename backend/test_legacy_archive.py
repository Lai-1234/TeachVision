import hashlib
import json
from datetime import datetime, timezone
from types import SimpleNamespace

import pytest

from legacy_archive import export_records, export_all_records, json_value, manifest_hash


def test_archive_preserves_binary_dates_nan_and_unknown_types_fail_closed():
    data = json_value({'bytes': b'photo', 'createdAt': datetime(2026, 12, 14, tzinfo=timezone.utc),
                       'score': float('nan'), 'ref': SimpleNamespace(path='classes/a')})
    assert data['bytes']['value'] == 'cGhvdG8='
    assert data['createdAt']['__firestore_type'] == 'timestamp'
    assert data['score'] == {'__firestore_type': 'float', 'value': 'nan'}
    assert data['ref']['value'] == 'classes/a'
    with pytest.raises(ValueError):
        json_value(object())


def test_export_keeps_unowned_records_without_inventing_ownership():
    class Collection:
        def stream(self, **kwargs):
            return [SimpleNamespace(id='record-1', to_dict=lambda: {'studentName': 'Fictional pupil', 'ownerUid': None})]
    db = SimpleNamespace(collection=lambda name: Collection())
    records = export_records(db, 'fictional-project')
    assert len(records) == 3
    for record in records:
        assert record['reported_owner_uid'] is None
        assert json.loads(record['payload_raw'])['studentName'] == 'Fictional pupil'
        assert record['source_sha256'] == hashlib.sha256(record['payload_raw'].encode()).hexdigest()
    assert manifest_hash(records) == manifest_hash(list(reversed(records)))


def test_recursive_export_includes_child_of_missing_parent():
    class Document:
        def __init__(self, id, children=(), exists=True):
            self.id, self.children, self.exists = id, children, exists
        def collections(self, **kwargs):
            return self.children
        def to_dict(self):
            return {'ownerUid': 'fictional-teacher'}
    class Collection:
        def __init__(self, path, docs):
            self.path, self.docs = path, docs
            self.id = path.rsplit('/', 1)[-1]
            self.parent = SimpleNamespace(path=path.rsplit('/', 1)[0]) if '/' in path else None
        def list_documents(self, **kwargs):
            return self.docs
    nested = Collection('classes/missing/pupils', [Document('pupil')])
    root = Collection('classes', [Document('missing', [nested], exists=False)])
    db = SimpleNamespace(collections=lambda **kwargs: [root], get_all=lambda refs, **kwargs: refs)
    rows = export_all_records(db, 'fictional')
    assert len(rows) == 1
    assert rows[0]['source_collection'] == 'classes/missing/pupils'
    with pytest.raises(ValueError):
        export_all_records(db, 'fictional', maximum=0)

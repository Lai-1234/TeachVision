"""Add opt-in fictional records to one existing teacher workspace.

Dry run by default. Uses the existing server-only Supabase repository, archives
the exact original snapshot, and saves with its revision to reject stale writes.
Stable IDs make reruns additive without replacing edits or deleted children.
No account credentials, AI calls, photos, or confirmed TP decisions are generated.
"""
import argparse
import copy
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
FIXTURE = ROOT / 'fixtures' / 'teacher_examples_v1.json'
PREFIX = 'example-account-v1-'


def merge_examples(workspace, fixture):
    result = copy.deepcopy(workspace)
    added = {}
    # A class is the unit of installation. If it already exists, its children
    # may have been edited or deliberately removed; never resurrect them.
    existing_classes = {c['id'] for c in workspace['classes']}
    new_classes = {c['id'] for c in fixture['classes']} - existing_classes
    for collection in ('classes', 'groups', 'assessments'):
        existing = {row['id'] for row in workspace.get(collection, [])}
        additions = [copy.deepcopy(row) for row in fixture[collection]
                     if row['id'] not in existing and
                     (row['id'] if collection == 'classes' else row['classId']) in new_classes]
        result.setdefault(collection, []).extend(additions)
        added[collection] = len(additions)
    return result, added


def seed(repository, owner_uid, *, apply=False):
    snapshot = repository.load(owner_uid)
    if snapshot['raw'] is None:
        raise ValueError('Sign in to the app first; no existing workspace found for this owner.')
    fixture = json.loads(FIXTURE.read_text(encoding='utf-8'))
    original = json.loads(snapshot['raw'])
    merged, added = merge_examples(original, fixture)
    report = {'applied': False, 'added': added,
              'total': {k: len(merged[k]) for k in added}}
    if not apply or not any(added.values()):
        return report
    # Archive first; CAS save refuses concurrent changes. No blind retries.
    repository.archive(owner_uid, snapshot['raw'])
    raw = json.dumps(merged, ensure_ascii=False, separators=(',', ':'))
    saved = repository.save(owner_uid, raw, snapshot['revision'])
    loaded = repository.load(owner_uid)
    if loaded['raw'] != raw or loaded['revision'] != saved['revision']:
        raise RuntimeError('Read-back differed. Stop and inspect the workspace before retrying.')
    report.update(applied=True, revision=loaded['revision'],
                  archived_revision=snapshot['revision'])
    return report


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--owner-uid', required=True)
    parser.add_argument('--apply', action='store_true')
    args = parser.parse_args()
    sys.path.insert(0, str(ROOT / 'backend'))
    from dotenv import load_dotenv
    from supabase_workspace import SupabaseWorkspaceRepository
    load_dotenv(ROOT / 'backend' / '.env')
    report = seed(SupabaseWorkspaceRepository.from_environment(), args.owner_uid, apply=args.apply)
    # Counts/hashes only: never print pupil records or private credentials.
    print(json.dumps(report, indent=2))


if __name__ == '__main__':
    main()

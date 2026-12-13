"""Copy a teacher's Firestore workspace to Supabase; never deletes source data.

Default invocation only reports counts. --apply is explicit and copies archives
and every immutable evidence file before publishing a current workspace. A
nonempty destination with a different revision is archived, never overwritten.
"""
import argparse
import json
from pathlib import Path

from fastapi import HTTPException


def migrate_teacher(source, target, uid, *, apply=False):
    state = source.load(uid)
    archive_ids = [row.id for row in source.root(uid).collection('archives').stream(timeout=20)]
    file_ids = [row.to_dict()['fileId'] for row in source.root(uid).collection('evidence').stream(timeout=20)]
    destination = target.load(uid)
    report = {'sourceWorkspace': state['raw'] is not None, 'archives': len(archive_ids),
              'files': len(file_ids), 'destinationWorkspace': destination['raw'] is not None,
              'applied': False}
    if not apply:
        return report
    # Retry-safe: archive IDs and evidence contents are immutable and keyed by
    # hash. Do not publish a current snapshot whose referenced file copy failed.
    for archive_id in archive_ids:
        raw = source.archived(uid, archive_id)['raw']
        target.archive(uid, raw)
        if target.archived(uid, archive_id)['raw'] != raw:
            raise HTTPException(503, 'Archive copy could not be verified.')
    for file_id in file_ids:
        content = source.get_file(uid, file_id)
        target.put_file(uid, file_id, content)
        if target.get_file(uid, file_id) != content:
            raise HTTPException(503, 'Evidence copy could not be verified.')
    if source.load(uid)['revision'] != state['revision']:
        raise HTTPException(409, 'Source changed during migration. Retry before switching services.')
    if state['raw'] is not None:
        target.archive(uid, state['raw'])
        if destination['revision'] not in {None, state['revision']}:
            report['conflictArchived'] = True
        else:
            target.save(uid, state['raw'], destination['revision'])
            if target.load(uid)['raw'] != state['raw']:
                raise HTTPException(503, 'Workspace copy could not be verified.')
    report['applied'] = True
    return report


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--uid', required=True, help='Existing verified Firebase teacher UID')
    parser.add_argument('--apply', action='store_true')
    args = parser.parse_args()
    from dotenv import load_dotenv
    load_dotenv(Path(__file__).with_name('.env'))
    import firebase_admin
    from firebase_admin import firestore
    from deployment import account_credentials
    from cloud_workspace import FirestoreWorkspaceRepository
    from supabase_workspace import SupabaseWorkspaceRepository
    if not firebase_admin._apps:
        firebase_admin.initialize_app(account_credentials())
    try:
        report = migrate_teacher(FirestoreWorkspaceRepository(firestore.client()),
                                 SupabaseWorkspaceRepository.from_environment(), args.uid, apply=args.apply)
    except HTTPException as exc:
        parser.exit(1, f'Migration stopped ({exc.status_code}): {exc.detail}\nNo source records were deleted.\n')
    print(json.dumps(report, indent=2))


if __name__ == '__main__':
    main()

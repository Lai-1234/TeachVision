-- Preserve all legacy collection paths, including nested records. This is an
-- administrative archive with no public/client route, not an ownership grant.
begin;
alter table public.legacy_firestore_records
  drop constraint legacy_firestore_records_source_collection_check;
alter table public.legacy_firestore_records
  add constraint legacy_firestore_records_source_collection_check
  check (length(source_collection) between 1 and 1500);
commit;

-- Historical prototype records are preserved separately from teacher-confirmed
-- current needs. Reported owner IDs are not treated as verified permissions.
begin;
create table public.legacy_firestore_records (
  source_project text not null,
  source_collection text not null check (source_collection in ('diagnostic_results','mistake_book','worksheets')),
  source_id text not null,
  source_sha256 text not null check (source_sha256 ~ '^[a-f0-9]{64}$'),
  reported_owner_uid text,
  ownership_verified boolean not null default false,
  payload_raw text not null check (octet_length(payload_raw) <= 2000000),
  imported_at timestamptz not null default now(),
  primary key (source_project,source_collection,source_id,source_sha256),
  check (source_sha256 = encode(sha256(convert_to(payload_raw,'UTF8')),'hex')),
  check (jsonb_typeof(payload_raw::jsonb) = 'object')
);
alter table public.legacy_firestore_records enable row level security;
revoke all on public.legacy_firestore_records from public,anon,authenticated,service_role;
grant select,insert on public.legacy_firestore_records to service_role;
-- No client policies or app route: manual owner verification precedes recovery.
commit;

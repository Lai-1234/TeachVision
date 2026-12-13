-- Server-mediated access: Firebase verifies the teacher; the API derives UID.
-- No browser receives a Supabase secret. No anon/authenticated DB policies or
-- storage policies are granted. This avoids mixing Firebase UID text with UUIDs.
begin;

create table public.teacher_workspaces (
  owner_uid text primary key check (length(owner_uid) between 1 and 128),
  raw text not null check (octet_length(raw) <= 8000000),
  revision text not null check (revision ~ '^[a-f0-9]{64}$'),
  updated_at timestamptz not null default now()
);
create table public.teacher_workspace_archives (
  owner_uid text not null,
  id text not null check (id ~ '^[a-f0-9]{64}$'),
  raw text not null check (octet_length(raw) <= 8000000),
  counts jsonb not null,
  created_at timestamptz not null default now(),
  primary key (owner_uid, id)
);
create index teacher_archives_recent on public.teacher_workspace_archives (owner_uid, created_at desc);
create table public.teacher_evidence (
  owner_uid text not null,
  file_id text not null check (file_id ~ '^[A-Za-z0-9_.:-]{1,180}$'),
  sha256 text not null check (sha256 ~ '^[a-f0-9]{64}$'),
  size integer not null check (size between 1 and 10485760),
  object_key text not null unique,
  created_at timestamptz not null default now(),
  primary key (owner_uid, file_id)
);

alter table public.teacher_workspaces enable row level security;
alter table public.teacher_workspace_archives enable row level security;
alter table public.teacher_evidence enable row level security;
revoke all on public.teacher_workspaces, public.teacher_workspace_archives, public.teacher_evidence from public, anon, authenticated;
grant select, insert, update, delete on public.teacher_workspaces, public.teacher_workspace_archives, public.teacher_evidence to service_role;

create function public.save_teacher_workspace(p_owner text, p_raw text, p_expected text)
returns jsonb language plpgsql security invoker set search_path = '' as $$
declare
  current_revision text;
  next_revision text := encode(sha256(convert_to(p_raw, 'UTF8')), 'hex');
  payload jsonb := p_raw::jsonb;
begin
  if payload->>'version' is distinct from '1'
    or jsonb_typeof(payload->'classes') is distinct from 'array'
    or jsonb_typeof(payload->'groups') is distinct from 'array'
    or jsonb_typeof(payload->'assessments') is distinct from 'array'
    or jsonb_typeof(payload->'packs') is distinct from 'array'
    or jsonb_typeof(payload->'interventions') is distinct from 'array' then
    raise exception 'Invalid workspace';
  end if;
  -- Serialises first insert as well as updates across API replicas.
  perform pg_advisory_xact_lock(hashtextextended(p_owner, 0));
  select revision into current_revision from public.teacher_workspaces where owner_uid = p_owner;
  if current_revision = next_revision then
    return jsonb_build_object('revision', next_revision);
  end if;
  if current_revision is distinct from p_expected then
    raise sqlstate 'PT409' using message = 'Workspace revision conflict';
  end if;
  insert into public.teacher_workspaces (owner_uid, raw, revision)
    values (p_owner, p_raw, next_revision)
    on conflict (owner_uid) do update set raw = excluded.raw, revision = excluded.revision, updated_at = now();
  return jsonb_build_object('revision', next_revision);
end $$;

create function public.archive_teacher_workspace(p_owner text, p_raw text)
returns jsonb language plpgsql security invoker set search_path = '' as $$
declare
  archive_id text := encode(sha256(convert_to(p_raw, 'UTF8')), 'hex');
  payload jsonb := p_raw::jsonb;
begin
  insert into public.teacher_workspace_archives (owner_uid, id, raw, counts)
    values (p_owner, archive_id, p_raw, jsonb_build_object(
      'classes', jsonb_array_length(payload->'classes'),
      'groups', jsonb_array_length(payload->'groups'),
      'assessments', jsonb_array_length(payload->'assessments')))
    on conflict (owner_uid, id) do nothing;
  return jsonb_build_object('archiveId', archive_id);
end $$;

create function public.publish_teacher_evidence(p_owner text, p_file_id text, p_sha256 text, p_size integer, p_object_key text)
returns jsonb language plpgsql security invoker set search_path = '' as $$
declare
  previous_hash text;
  expected_key text := encode(sha256(convert_to(p_owner, 'UTF8')), 'hex') || '/' ||
    encode(sha256(convert_to(p_file_id, 'UTF8')), 'hex') || '/' || p_sha256;
begin
  if p_object_key is distinct from expected_key then raise exception 'Invalid evidence owner'; end if;
  perform pg_advisory_xact_lock(hashtextextended(p_owner || ':' || p_file_id, 0));
  select sha256 into previous_hash from public.teacher_evidence where owner_uid = p_owner and file_id = p_file_id;
  if previous_hash is not null and previous_hash <> p_sha256 then
    raise sqlstate 'PT409' using message = 'Evidence is immutable';
  end if;
  insert into public.teacher_evidence (owner_uid, file_id, sha256, size, object_key)
    values (p_owner, p_file_id, p_sha256, p_size, p_object_key)
    on conflict (owner_uid, file_id) do nothing;
  return jsonb_build_object('sha256', p_sha256);
end $$;

revoke all on function public.save_teacher_workspace(text, text, text),
  public.archive_teacher_workspace(text, text), public.publish_teacher_evidence(text, text, text, integer, text)
  from public, anon, authenticated;
grant execute on function public.save_teacher_workspace(text, text, text),
  public.archive_teacher_workspace(text, text), public.publish_teacher_evidence(text, text, text, integer, text)
  to service_role;

insert into storage.buckets (id, name, public, file_size_limit)
  values ('teacher-evidence', 'teacher-evidence', false, 10485760)
  on conflict (id) do update set public = false, file_size_limit = 10485760;
-- Deliberately no storage.objects policies: only the server may access files.
commit;

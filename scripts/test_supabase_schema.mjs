// Executes the real migration in a disposable PostgreSQL WASM database.
// Supabase's Storage HTTP service and real account configuration need live tests.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { createHash } from 'node:crypto';
import { PGlite } from '@electric-sql/pglite';

const hash = value => createHash('sha256').update(value).digest('hex');
const snapshot = name => JSON.stringify({version: 1, classes: [{id: 'fictional', name}],
  groups: [], assessments: [], packs: [], interventions: []});

test('Supabase SQL: revision conflicts, immutable evidence, private access and archives', async t => {
  const db = new PGlite();
  try {
    await db.exec(`
      create role anon;
      create role authenticated;
      create role service_role bypassrls;
      create schema storage;
      create table storage.buckets (id text primary key, name text, public boolean, file_size_limit bigint);
    `);
    const migration = await readFile(new URL('../supabase/migrations/20261213162225_teacher_workspace.sql', import.meta.url), 'utf8');
    await db.exec(migration);
    await db.exec(await readFile(new URL('../supabase/migrations/20261213162554_legacy_firestore_archive.sql', import.meta.url), 'utf8'));
    await db.exec(await readFile(new URL('../supabase/migrations/20261213163020_legacy_archive_collections.sql', import.meta.url), 'utf8'));
    const bucket = await db.query('select public, file_size_limit from storage.buckets');
    assert.equal(bucket.rows[0].public, false);
    assert.equal(Number(bucket.rows[0].file_size_limit), 10485760);

    await t.test('anonymous and signed-in direct clients cannot access records or RPCs', async () => {
      for (const role of ['anon', 'authenticated']) {
        await db.exec(`set role ${role}`);
        await assert.rejects(db.query('select * from public.teacher_workspaces'), /permission denied/);
        await assert.rejects(db.query('select public.save_teacher_workspace($1,$2,$3)', ['a', snapshot('Secret'), null]), /permission denied/);
        await assert.rejects(db.query('select * from public.teacher_evidence'), /permission denied/);
        await assert.rejects(db.query('select * from public.teacher_workspace_archives'), /permission denied/);
        await assert.rejects(db.query('select * from public.legacy_firestore_records'), /permission denied/);
        await db.exec('reset role');
      }
      const rls = await db.query("select relrowsecurity from pg_class where relname in ('teacher_workspaces','teacher_evidence','teacher_workspace_archives')");
      assert.equal(rls.rows.length, 3);
      assert(rls.rows.every(r => r.relrowsecurity));
    });

    await db.exec('set role service_role');
    const first = snapshot('First class');
    const next = snapshot('Updated class');
    const save = async (raw, revision) => (await db.query('select public.save_teacher_workspace($1,$2,$3) as result', ['teacher-a', raw, revision])).rows[0].result;
    await t.test('atomic revision check, exact Unicode bytes and safe idempotent retry', async () => {
      assert.equal((await save(first, null)).revision, hash(first));
      assert.equal((await save(first, null)).revision, hash(first));
      await assert.rejects(save(next, null), error => error.code === 'PT409');
      const unchanged = await db.query('select raw from public.teacher_workspaces where owner_uid=$1', ['teacher-a']);
      assert.equal(unchanged.rows[0].raw, first);
      assert.equal((await save(next, hash(first))).revision, hash(next));
      const unicode = snapshot('Kelas Cemerlang · 数学');
      assert.equal((await save(unicode, hash(next))).revision, hash(unicode));
      await assert.rejects(save(JSON.stringify({version:1}), hash(unicode)), /Invalid workspace/);
    });
    await t.test('archive retries keep original snapshot and current record', async () => {
      for (let i = 0; i < 2; i++) {
        const archive = await db.query('select public.archive_teacher_workspace($1,$2) as result', ['teacher-a', first]);
        assert.equal(archive.rows[0].result.archiveId, hash(first));
      }
      const rows = await db.query('select raw from public.teacher_workspace_archives');
      assert.equal(rows.rows.length, 1);
      assert.equal(rows.rows[0].raw, first);
      const current = await db.query('select raw from public.teacher_workspaces');
      assert.notEqual(current.rows[0].raw, first);
    });
    await t.test('file manifest enforces owner, size and immutability', async () => {
      const digest = hash('fictional photo');
      const key = `${hash('teacher-a')}/${hash('file-1')}/${digest}`;
      const publish = (sha, objectKey = key, size = 15) => db.query('select public.publish_teacher_evidence($1,$2,$3,$4,$5) as result', ['teacher-a', 'file-1', sha, size, objectKey]);
      assert.equal((await publish(digest)).rows[0].result.sha256, digest);
      await publish(digest);
      await assert.rejects(publish(hash('changed'), `${hash('teacher-a')}/${hash('file-1')}/${hash('changed')}`), error => error.code === 'PT409');
      await assert.rejects(publish(digest, `another-owner/file/${digest}`), /Invalid evidence owner/);
      const bad = `${hash('teacher-a')}/${hash('file-2')}/${digest}`;
      await assert.rejects(db.query('select public.publish_teacher_evidence($1,$2,$3,$4,$5)', ['teacher-a','file-2',digest,10485761,bad]), /check constraint/);
      const files = await db.query('select sha256 from public.teacher_evidence');
      assert.equal(files.rows.length, 1);
      assert.equal(files.rows[0].sha256, digest);
    });
    await t.test('legacy archive retains unassigned records and rejects changed payload hashes', async () => {
      const raw = JSON.stringify({studentName:'Fictional pupil',ownerUid:null});
      const insert = (content, digest) => db.query('insert into public.legacy_firestore_records (source_project,source_collection,source_id,source_sha256,payload_raw) values ($1,$2,$3,$4,$5) on conflict do nothing', ['fictional','mistake_book','entry',digest,content]);
      await insert(raw,hash(raw));
      await insert(raw,hash(raw));
      await assert.rejects(insert(raw + ' ',hash(raw)), /check constraint/);
      const archive = await db.query('select reported_owner_uid,ownership_verified from public.legacy_firestore_records');
      assert.equal(archive.rows.length,1);
      assert.equal(archive.rows[0].reported_owner_uid,null);
      assert.equal(archive.rows[0].ownership_verified,false);
      await assert.rejects(db.query('update public.legacy_firestore_records set ownership_verified=true'), /permission denied/);
      await assert.rejects(db.query('delete from public.legacy_firestore_records'), /permission denied/);
      await db.query('insert into public.legacy_firestore_records (source_project,source_collection,source_id,source_sha256,payload_raw) values ($1,$2,$3,$4,$5)', ['fictional','classes/example/pupils','nested',hash(raw),raw]);
    });
  } finally {
    await db.close();
  }
});

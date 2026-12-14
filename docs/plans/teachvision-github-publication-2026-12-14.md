# TeachVision source publication — 14 December 2026

Publish the latest assessment/HCI improvements, unified teacher-confirmed
marking, Supabase integration and migration utilities, and Render/Cloudflare
deployment configuration to `Lai-1234/TeachVision`, branch `main`.

Pre-publication checks on the complete source:

- Flutter analysis: no issues, 82.7 seconds.
- Full Flutter suite: 114 passed, 29 seconds.
- Full backend suite: 59 passed, 15.21 seconds.
- Disposable PostgreSQL/schema suite: 6 passed, 2.00 seconds.
- `git diff --check`: passed.
- Configured private credentials and credential-pattern scans: no findings.
  `.env`, Firebase admin JSON, private raw exports, local build products and
  dependency folders are excluded. Only the placeholder `.env.example` ships.

GitHub default branch and push access were verified. The local parent commit
`52cd4e06c7bd4cd428547fdaf56429f6717e2411` matched `origin/main` before committing.
The publication commit includes this record; its hash is visible in GitHub
history. Render should select that updated `main` branch and `render.yaml`.

This publishes source code. Render/Cloudflare public deployment is a separate
step. Automated checks do not establish teacher usability or AI accuracy;
physical iPhone testing and teacher evaluation remain pending.

Subsequent publication: `7e1e833` published the app/storage changes, and
`83de6d0` configured the published frontend origin in Render. The hosted app is
now [live on Cloudflare](https://teachvision.teachvision-deployment.workers.dev)
with `https://teachvision-api.onrender.com` as its API. The
[account examples report](teachvision-account-examples-2026-12-14.md) records the
subsequent single-account data installation and removal of the storage footer.

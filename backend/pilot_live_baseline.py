"""Small opt-in live benchmark using newly rendered synthetic work only.

No student records, uploads from the teacher workspace, keys or tokens are read.
The API service supplies its existing provider configuration. No cloud writes.
"""
import argparse
import json
import re
import statistics
import time
from datetime import datetime, timedelta, timezone
from pathlib import Path
from urllib import request, error, parse
import uuid

from PIL import Image, ImageDraw, ImageFont, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
QUESTION = 'Q1: Calculate 3/4 divided by 1/8. Q2: Find 150% of 1.8 kg. Q3: A(2,1), B(6,1), 1 grid unit = 50 m. Find the horizontal distance.'
SCHEME = 'Q1: 3/4 multiplied by 8/1 = 6. Q2: 150% = 1.5; 1.8 x 1.5 = 2.7 kg. Q3: (6 - 2) x 50 m = 200 m.'


def page(path, kind, language='en', reference=None):
    canvas = Image.new('RGB', (1200, 1500), 'white')
    draw = ImageDraw.Draw(canvas)
    font_path = 'C:/Windows/Fonts/arial.ttf'
    heading, regular = ImageFont.truetype(font_path, 34), ImageFont.truetype(font_path, 38)
    draw.text((60, 55), 'SYNTHETIC EVALUATION — NO REAL PUPIL DATA', font=heading, fill='black')
    if reference:
        import textwrap
        lines = textwrap.wrap(reference, width=44)
        draw.multiline_text((60, 180), '\n'.join(lines), font=regular, fill='black', spacing=24)
    else:
        label = 'Jalan kerja rekaan' if language == 'ms' else 'Fictional pupil working'
        draw.text((60, 145), label, font=heading, fill='black')
        text = {
            'fraction': 'Q1\n3/4 ÷ 1/8\n= 3/4 × 1/8\n= 3/32',
            'percentage': 'Q2\n150% = 0.15\n1.8 × 0.15 = 0.27 kg',
            'coordinates': 'Q3\n6 − 2 = 4\nHorizontal distance = 4 m',
            'correct': 'Q1\n3/4 ÷ 1/8\n= 3/4 × 8/1\n= 24/4\n= 6',
            'unreadable': 'Q1\n3/4 ÷ 1/8\n= 3/4 × 1/8\n= 3/32',
        }[kind]
        draw.multiline_text((80, 280), text, font=regular, fill='#28546F', spacing=40)
        if kind == 'unreadable':
            region = canvas.crop((50, 240, 1150, 1000)).filter(ImageFilter.GaussianBlur(25))
            canvas.paste(region, (50, 240))
        else:
            draw.text((80, 1000), 'Teacher mark: 1/1' if kind == 'correct' else 'Teacher mark: 0/1', font=heading, fill='#A02020')
    canvas.save(path, format='PDF' if path.suffix == '.pdf' else 'PNG')


def multipart(fields, files):
    boundary = 'pilot-' + uuid.uuid4().hex
    chunks = []
    for name, value in fields.items():
        chunks.append(f'--{boundary}\r\nContent-Disposition: form-data; name="{name}"\r\n\r\n{value}\r\n'.encode())
    for name, path, mime in files:
        chunks.append(f'--{boundary}\r\nContent-Disposition: form-data; name="{name}"; filename="{path.name}"\r\nContent-Type: {mime}\r\n\r\n'.encode())
        chunks.extend([path.read_bytes(), b'\r\n'])
    chunks.append(f'--{boundary}--\r\n'.encode())
    return b''.join(chunks), f'multipart/form-data; boundary={boundary}'


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--live', action='store_true', help='Explicitly permit up to eight provider requests.')
    parser.add_argument('--url', default='http://127.0.0.1:8001')
    parser.add_argument('--log', type=Path, default=ROOT / 'tmp/pilot-live/api.stderr.log')
    args = parser.parse_args()
    parsed = parse.urlparse(args.url)
    if parsed.scheme != 'http' or parsed.hostname not in {'localhost', '127.0.0.1'}:
        raise SystemExit('This harness only targets a loopback test service.')
    stamp = datetime.now(timezone(timedelta(hours=8))).strftime('%Y%m%dT%H%M%S')
    out = ROOT / 'output' / f'pilot-live-{stamp}'
    out.mkdir(parents=True, exist_ok=False)
    prepared = time.perf_counter()
    for language in ['en', 'ms']:
        for kind in ['fraction', 'percentage', 'coordinates', 'correct', 'unreadable']:
            page(out / f'{kind}-{language}.png', kind, language)
    page(out / 'paper.pdf', '', reference=QUESTION)
    page(out / 'scheme.pdf', '', reference=SCHEME)
    cases = [
        ('fraction-en-repeat1', 'en', ['fraction'], 'text'),
        ('fraction-en-repeat2', 'en', ['fraction'], 'text'),
        ('fraction-en-repeat3', 'en', ['fraction'], 'text'),
        ('fraction-ms', 'ms', ['fraction'], 'text'),
        ('correct-en', 'en', ['correct'], 'text'),
        ('unreadable-en', 'en', ['unreadable'], 'text'),
        ('four-pages-file-references', 'en', ['fraction', 'percentage', 'coordinates', 'correct'], 'pdf'),
        ('eight-pages-file-references', 'en', ['fraction', 'percentage', 'coordinates', 'correct'] * 2, 'pdf'),
    ]
    report = {'created_malaysia': stamp, 'synthetic_only': True, 'live': args.live,
              'fixture_render_seconds': round(time.perf_counter() - prepared, 3),
              'device': 'Windows laptop / Python HTTP client / loopback service / existing network to provider',
              'limits': ['Not a browser or phone upload timing.', 'Synthetic expected errors are not teacher-labelled validation.',
                         'No latency target or percentile claims from this small sample.'], 'runs': []}
    if args.live:
        with request.urlopen(args.url + '/', timeout=10) as response:
            report['service_configuration'] = json.load(response)
    failures = 0
    for name, language, kinds, references in cases:
        fields = {'language': language, 'school_type': 'SK'}
        if references == 'text':
            fields.update(paper_text=QUESTION, scheme_text=SCHEME)
        files = [('pages', out / f'{kind}-{language}.png', 'image/png') for kind in kinds]
        if references == 'pdf':
            files += [('paper', out / 'paper.pdf', 'application/pdf'), ('scheme', out / 'scheme.pdf', 'application/pdf')]
        prepared = time.perf_counter()
        payload, content_type = multipart(fields, files)
        run = {'case': name, 'language': language, 'pupil_pages': len(kinds), 'references': references,
               'payload_bytes': len(payload), 'local_read_and_multipart_ms': round((time.perf_counter() - prepared) * 1000, 1),
               'expected_visible_work': kinds, 'status': 'not_run'}
        if args.live:
            old_log_size = args.log.stat().st_size if args.log.exists() else 0
            started = time.perf_counter()
            try:
                req = request.Request(args.url + '/review-assessment/', data=payload, headers={'Content-Type': content_type})
                with request.urlopen(req, timeout=160) as response:
                    body = json.load(response)
                    run.update(status=response.status, backend_server_timing=response.headers.get('Server-Timing'),
                               readable=body['readable'], finding_count=len(body['findings']))
                (out / f'{name}.response.json').write_text(json.dumps(body, ensure_ascii=False, indent=2), encoding='utf-8')
                run['mechanical_screen'] = {
                    'references_within_uploaded_pages': all(1 <= f['page'] <= len(kinds) for f in body['findings']),
                    'correct_only_has_no_error_findings': not body['findings'] if kinds == ['correct'] else None,
                    'unreadable_has_no_findings': not body['findings'] if body['readable'] is False else None,
                }
                failures = 0
            except error.HTTPError as exc:
                run.update(status=exc.code, error='Service rejected or could not complete review; no raw provider detail recorded.')
                failures += 1
            except Exception as exc:
                run.update(status='failed', error=type(exc).__name__)
                failures += 1
            run['client_round_trip_ms'] = round((time.perf_counter() - started) * 1000, 1)
            if args.log.exists():
                with args.log.open('rb') as stream:
                    stream.seek(old_log_size)
                    logs = stream.read().decode('utf-8', errors='replace')
                run['backend_stage_ms'] = {m.group(1): float(m.group(2)) for m in re.finditer(r'stage=(\w+) duration_ms=([\d.]+)', logs)}
        report['runs'].append(run)
        (out / 'baseline.json').write_text(json.dumps(report, ensure_ascii=False, indent=2), encoding='utf-8')
        print(json.dumps(run, ensure_ascii=False), flush=True)
        if failures >= 2 or run['status'] in {401, 429}:
            report['stopped_early'] = 'Stopped on auth/quota failure or two consecutive service failures; no automatic retry burst.'
            break
    repeated = [r['client_round_trip_ms'] for r in report['runs'] if r['case'].startswith('fraction-en-repeat') and r['status'] == 200]
    if repeated:
        report['repeated_one_page_en_ms'] = {'n': len(repeated), 'median': statistics.median(repeated), 'min': min(repeated), 'max': max(repeated)}
    (out / 'baseline.json').write_text(json.dumps(report, ensure_ascii=False, indent=2), encoding='utf-8')
    print('ARTIFACT_DIRECTORY=' + str(out), flush=True)


if __name__ == '__main__':
    main()

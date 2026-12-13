"""Build a Cloudflare static deployment with an explicit hosted API URL.

Does not publish, sign in, enable billing, or modify the local preview build.
Example: python scripts/build_cloud.py --backend-url https://teachvision-api.onrender.com
"""
import argparse
import hashlib
import ipaddress
import json
import shutil
import subprocess
import tempfile
from pathlib import Path
from urllib.parse import urlsplit

from serve_preview import fresh_bootstrap, fresh_index

ROOT = Path(__file__).resolve().parents[1]


def checked_backend(value):
    parsed = urlsplit(value)
    host = parsed.hostname or ''
    if (parsed.scheme != 'https' or not host or parsed.username or parsed.password
            or parsed.query or parsed.fragment or parsed.path not in {'', '/'}
            or host.lower() in {'localhost', 'your-prod-backend.com'}
            or host.endswith(('.local', '.localhost', '.test', '.invalid', '.example'))):
        raise ValueError('Use the real hosted API HTTPS origin, without a path, credentials or query.')
    try:
        address = ipaddress.ip_address(host)
    except ValueError:
        if '.' not in host:
            raise ValueError('Use a public hosted API hostname.')
    else:
        if not address.is_global:
            raise ValueError('A cloud build cannot depend on a local or private IP address.')
    return value.rstrip('/')


def prepare_assets(source, destination, backend):
    # Copy to a new staging folder; never delete or overwrite a caller's path.
    shutil.copytree(source, destination)
    script = destination / 'main.dart.js'
    digest = hashlib.sha256(script.read_bytes()).hexdigest()
    for name, transform in [('index.html', fresh_index), ('flutter_bootstrap.js', fresh_bootstrap)]:
        path = destination / name
        path.write_text(transform(path.read_text(encoding='utf-8'), digest), encoding='utf-8')
    (destination / 'version.json').write_text(json.dumps({
        'app': 'TeachVision', 'build': digest, 'environment': 'prod',
        'backend': backend, 'workflow': 'unified-marking', 'signIn': 'required',
    }, indent=2), encoding='utf-8')
    (destination / '_headers').write_text('''/*
  Cache-Control: no-cache
  X-Content-Type-Options: nosniff
  Referrer-Policy: no-referrer
  X-Frame-Options: DENY
  Permissions-Policy: camera=(self), microphone=(), geolocation=()
/
  Cache-Control: no-store, max-age=0
/index.html
  Cache-Control: no-store, max-age=0
/flutter_bootstrap.js
  Cache-Control: no-store, max-age=0
/main.dart.js
  Cache-Control: no-store, max-age=0
/flutter_service_worker.js
  Cache-Control: no-store, max-age=0
/version.json
  Cache-Control: no-store, max-age=0
''', encoding='utf-8')
    return digest


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--backend-url', required=True)
    parser.add_argument('--flutter', default=shutil.which('flutter') or 'flutter')
    args = parser.parse_args()
    try:
        backend = checked_backend(args.backend_url)
    except ValueError as exc:
        parser.error(str(exc))
    build_root = ROOT / 'frontend' / 'build'
    build_root.mkdir(exist_ok=True)
    # A separate Flutter output keeps localhost:8080 serving the same dev build.
    with tempfile.TemporaryDirectory(prefix='cloud-build-', dir=build_root) as work:
        compiled = Path(work) / 'compiled'
        subprocess.run([args.flutter, '--no-version-check', 'build', 'web', '--release',
                        '--pwa-strategy=none', '--output', str(compiled),
                        '--dart-define=APP_ENV=prod', f'--dart-define=BACKEND_URL={backend}'],
                       cwd=ROOT / 'frontend', check=True)
        staged = Path(work) / 'staged'
        digest = prepare_assets(compiled, staged, backend)
        destination = build_root / 'cloudflare'
        # Verified fixed target within frontend/build; retain last deployment.
        previous = build_root / ('cloudflare-previous-' + digest[:12])
        if destination.exists():
            if previous.exists():
                parser.error(f'Previous staging folder already exists: {previous}. Preserve or rename it before rebuilding.')
            destination.rename(previous)
        staged.rename(destination)
    print(f'Cloudflare files ready: {destination}\nBuild: {digest}\nNot published.')


if __name__ == '__main__':
    main()

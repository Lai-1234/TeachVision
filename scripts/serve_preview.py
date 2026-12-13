"""Serve the current Flutter preview without stale entrypoint caching.

Keeps the existing origin/port so browser records and sign-in are preserved.
Only serves frontend/build/web, never the repository or backend credentials.
"""
import argparse
import hashlib
import json
from functools import lru_cache
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlsplit

WEB_ROOT = Path(__file__).resolve().parents[1] / 'frontend' / 'build' / 'web'


@lru_cache(maxsize=4)
def _digest(path, modified, size):
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()


def release():
    script = WEB_ROOT / 'main.dart.js'
    stat = script.stat()
    return _digest(str(script), stat.st_mtime_ns, stat.st_size)


def fresh_index(source, build):
    return source.replace('src="flutter_bootstrap.js"', f'src="flutter_bootstrap.js?build={build}"')


def fresh_bootstrap(source, build):
    marker = '_flutter.loader.load({'
    if marker not in source:
        raise ValueError('Unrecognised Flutter bootstrap; rebuild the preview.')
    version_paths = (
        'for (const build of _flutter.buildConfig.builds) {\n'
        f'  if (build.mainJsPath) build.mainJsPath += "?build={build}";\n'
        '}\n'
    )
    return source.replace(marker, version_paths + marker, 1)


class PreviewHandler(SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=str(WEB_ROOT), **kwargs)

    def end_headers(self):
        self.send_header('Cache-Control', 'no-store, max-age=0' if getattr(self, '_entrypoint', False) else 'no-cache')
        self.send_header('X-TeachVision-Build', release()[:12])
        super().end_headers()

    def _send_entrypoint(self, head=False):
        path = urlsplit(self.path).path
        build = release()
        if path in {'/', '/index.html'}:
            content = fresh_index((WEB_ROOT / 'index.html').read_text(encoding='utf-8'), build).encode()
            mime = 'text/html; charset=utf-8'
        elif path == '/flutter_bootstrap.js':
            content = fresh_bootstrap((WEB_ROOT / 'flutter_bootstrap.js').read_text(encoding='utf-8'), build).encode()
            mime = 'application/javascript; charset=utf-8'
        elif path == '/version.json':
            content = json.dumps({'app': 'TeachVision', 'build': build, 'workflow': 'unified-marking', 'signIn': 'required'}).encode()
            mime = 'application/json'
        else:
            return False
        self._entrypoint = True
        self.send_response(200)
        self.send_header('Content-Type', mime)
        self.send_header('Content-Length', str(len(content)))
        self.end_headers()
        if not head:
            self.wfile.write(content)
        return True

    def do_GET(self):
        if not self._send_entrypoint():
            self._entrypoint = urlsplit(self.path).path in {'/main.dart.js', '/flutter_service_worker.js'}
            super().do_GET()

    def do_HEAD(self):
        if not self._send_entrypoint(head=True):
            self._entrypoint = urlsplit(self.path).path in {'/main.dart.js', '/flutter_service_worker.js'}
            super().do_HEAD()


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--host', default='127.0.0.1')
    parser.add_argument('--port', type=int, default=8080)
    args = parser.parse_args()
    if not (WEB_ROOT / 'main.dart.js').is_file():
        parser.error('Build frontend/build/web first.')
    ThreadingHTTPServer((args.host, args.port), PreviewHandler).serve_forever()

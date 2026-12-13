import importlib.util
from pathlib import Path
from threading import Thread
from urllib.request import Request, urlopen
from http.server import ThreadingHTTPServer


def test_preview_versions_both_entrypoints_without_touching_data(tmp_path):
    module_path = Path(__file__).resolve().parents[1] / 'scripts' / 'serve_preview.py'
    spec = importlib.util.spec_from_file_location('teachvision_preview', module_path)
    preview = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(preview)
    preview.WEB_ROOT = tmp_path
    (tmp_path / 'index.html').write_text('<script src="flutter_bootstrap.js" async></script>')
    (tmp_path / 'flutter_bootstrap.js').write_text('_flutter.loader.load({config:{}});')
    (tmp_path / 'main.dart.js').write_text('new application')
    server = ThreadingHTTPServer(('127.0.0.1', 0), preview.PreviewHandler)
    thread = Thread(target=server.serve_forever, daemon=True)
    thread.start()
    base = f'http://127.0.0.1:{server.server_port}'
    try:
        build = preview.release()
        with urlopen(base + '/?build=fresh') as response:
            assert f'flutter_bootstrap.js?build={build}' in response.read().decode()
            assert response.headers['Cache-Control'] == 'no-store, max-age=0'
        with urlopen(base + '/flutter_bootstrap.js?build=' + build) as response:
            assert f'build.mainJsPath += "?build={build}"' in response.read().decode()
        with urlopen(base + '/main.dart.js?build=' + build) as response:
            assert response.read() == b'new application'
            assert response.headers['Cache-Control'] == 'no-store, max-age=0'
        (tmp_path / 'main.dart.js').write_text('next application version')
        assert preview.release() != build
        with urlopen(Request(base + '/', method='HEAD')) as response:
            assert response.status == 200
            assert response.read() == b''
        assert not list(tmp_path.glob('*preferences*'))
    finally:
        server.shutdown()
        server.server_close()
        thread.join()

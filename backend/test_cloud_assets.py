import importlib.util
import json
import sys
from pathlib import Path

import pytest

SCRIPTS = Path(__file__).resolve().parents[1] / 'scripts'
sys.path.insert(0, str(SCRIPTS))
from build_cloud import checked_backend, prepare_assets


@pytest.mark.parametrize('url', [
    'http://api.example.org', 'https://localhost:8001', 'https://192.168.0.2:8001',
    'https://127.0.0.1', 'https://[::1]', 'https://user:secret@host.com',
    'https://api.example.org/path', 'https://your-prod-backend.com',
    'https://api.example.org?secret=value',
])
def test_cloud_build_rejects_local_or_unsafe_api(url):
    with pytest.raises(ValueError):
        checked_backend(url)


def test_cloud_assets_version_every_entrypoint_and_keep_source(tmp_path):
    source, dest = tmp_path / 'source', tmp_path / 'dest'
    source.mkdir()
    (source / 'index.html').write_text('<script src="flutter_bootstrap.js"></script>')
    (source / 'flutter_bootstrap.js').write_text('_flutter.loader.load({});')
    (source / 'main.dart.js').write_text('fictional build')
    digest = prepare_assets(source, dest, checked_backend('https://teachvision-api.onrender.com/'))
    assert '?build=' + digest in (dest / 'index.html').read_text()
    assert '?build=' + digest in (dest / 'flutter_bootstrap.js').read_text()
    assert '?build=' not in (source / 'index.html').read_text()
    assert json.loads((dest / 'version.json').read_text())['build'] == digest
    assert 'Cache-Control: no-store' in (dest / '_headers').read_text()

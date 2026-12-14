import hashlib
import json
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]


def test_authored_library_preserves_source_answers_and_full_year6_coverage():
    source=ROOT/'resources/teaching_packs/year6'
    original=json.loads((source/'pack-content.json').read_text(encoding='utf8'))
    library=json.loads((ROOT/'frontend/assets/teaching_packs/year6/library.json').read_text(encoding='utf8'))
    assert len(library['packs'])==38
    known={s['code'] for s in json.loads((ROOT/'backend/year6_skills.json').read_text(encoding='utf8'))}
    assert {p['code'] for p in library['packs']}==known
    assert sum(len(c['questions']) for p in library['packs'] for c in p['components'])==380
    assert len(library['sourceSha256'])==47
    for name,digest in library['sourceSha256'].items():
        assert hashlib.sha256((source/name).read_bytes()).hexdigest()==digest
    for item in original['packs']:
        imported=next(p for p in library['packs'] if p['code']==item['code'])
        assert imported['languageNote']==original['language']
        assert imported['supportGuide']==item['support']
        assert imported['source'] and imported['scope']
        components={c['key']:c for c in imported['components']}
        assert sum(a['minutes'] for a in components['lessonPlan']['activities'])==60
        for key in ['diagnostic','practice','assessment','reassessment']:
            assert [(q['prompt'],q['answer']) for q in components[key]['questions']]==[tuple(q) for q in item[key]]
        assert sum(q['marks'] for q in components['assessment']['questions'])==4
        assert components['notes']['visualSketch']==item['visual']
        for c in imported['components']:
            for image in c.get('illustrations',[]):assert (ROOT/'frontend'/image['asset']).is_file()

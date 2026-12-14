import copy
import importlib.util
import json
import pytest
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]
spec=importlib.util.spec_from_file_location('expanded_lessons',ROOT/'scripts/expand_pack_lessons.py')
module=importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)


def test_full_lesson_supplements_preserve_assessments_and_language_numbers():
    data=json.loads((ROOT/'frontend/assets/teaching_packs/year6/editions.json').read_text(encoding='utf8'))
    original=json.loads((ROOT/'frontend/assets/teaching_packs/year6/library.json').read_text(encoding='utf8'))
    assert sum(module.TIMES)==60
    assert len(data['en']['packs'])==len(data['ms']['packs'])==38
    total=0
    for en,ms,old in zip(data['en']['packs'],data['ms']['packs'],original['packs']):
        assert en['code']==ms['code']==old['code']
        pair={lang:pack['reader']['lessonCycle'] for lang,pack in [('en',en),('ms',ms)]}
        module.validate(copy.deepcopy(pair))
        for language in pair:
            assert [s['minutes'] for s in pair[language]['stages']]==module.TIMES
            assert [s['key'] for s in pair[language]['stages']]==module.KEYS
        for component in old['components']:
            current=next(c for c in en['components'] if c['key']==component['key'])
            assert current['questions']==component['questions']
        total+=len(pair['en']['quickChecks'])+len(pair['en']['guidedChecks'])+len(pair['en']['partner']['checks'])+len(pair['en']['extraPractice'])+2
    assert total==380


def sample_cycle():
    data=json.loads((ROOT/'frontend/assets/teaching_packs/year6/editions.json').read_text(encoding='utf8'))
    return {lang:data[lang]['packs'][0]['reader']['lessonCycle'] for lang in ['en','ms']}


def test_incorrect_unit_bearing_arithmetic_is_rejected():
    pair=sample_cycle()
    for language in pair:
        pair[language]['quickChecks'][0].update(answer='3 kg',expression='1+1')
    with pytest.raises(AssertionError):module.validate(pair)


def test_changed_numbers_between_languages_are_rejected():
    pair=sample_cycle()
    pair['ms']['exitCheck']['prompt']+=' 123'
    with pytest.raises(AssertionError):module.validate(pair)

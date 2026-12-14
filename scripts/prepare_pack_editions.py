"""Build separate, offline language editions; never modify the source collection.

AI drafts are cached for reproducibility. Structural and arithmetic checks reject
incomplete output; mathematical wording and pedagogy still need teacher review.
No pupil records or credentials are sent as content or written to output.
"""
import argparse
import asyncio
import copy
import json
import os
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'backend'))
from dotenv import load_dotenv
from google import genai
from google.genai import types
from teaching_pack_generation import arithmetic

CACHE = ROOT / 'tmp/pack-editions'
TARGET = ROOT / 'frontend/assets/teaching_packs/year6/editions.json'
LANGUAGE_FIELDS = {'title', 'body', 'prompt', 'answer', 'description', 'caption',
                   'labels', 'scope', 'source', 'preparation', 'supportGuide',
                   'goal', 'idea', 'remember', 'question', 'steps'}


def strings_in(value, path=()):
    if isinstance(value, dict):
        for k, v in value.items():
            if k in LANGUAGE_FIELDS or isinstance(v, (dict, list)):
                yield from strings_in(v, (*path, k))
    elif isinstance(value, list):
        for i, v in enumerate(value):
            yield from strings_in(v, (*path, i))
    elif isinstance(value, str) and value.strip():
        yield path, value


def replace_at(value, path, text):
    for part in path[:-1]:
        value = value[part]
    value[path[-1]] = text


def checked_reader(reader):
    assert all(isinstance(reader[k], str) and reader[k].strip() for k in ['goal', 'idea', 'remember'])
    assert 2 <= len(reader['examples']) <= 3
    for ex in reader['examples']:
        assert ex['question'] and ex['answer'] and 2 <= len(ex['steps']) <= 5
        if ex.get('expression'):
            assert arithmetic(ex['expression']) == arithmetic(ex['answer'])
    v = reader['visual']
    v['values'] = [float(n) if isinstance(n, str) else n for n in v['values']]
    v['denominator'] = int(v.get('denominator', 1))
    assert v['kind'] in ['fractionBars', 'bars', 'numberLine', 'steps', 'placeValue', 'circle', 'polygon', 'coordinate', 'pie']
    labels, values = v['labels'], v['values']
    assert v['title'] and v['caption'] and 2 <= len(labels) <= 8
    assert all(isinstance(n, (int, float)) and abs(n) <= 10000000 for n in values)
    if v['kind'] == 'fractionBars':
        assert len(values) == len(labels) and 1 <= v['denominator'] <= 20
        assert all(int(n) == n and 0 <= n <= 3*v['denominator'] for n in values)
    if v['kind'] == 'bars':
        assert len(values) == len(labels) and min(values) >= 0 and max(values) > 0
    if v['kind'] == 'numberLine':
        assert len(values) == len(labels) == 3 and values[0] <= values[2] <= values[1] and values[0] < values[1]
    if v['kind'] == 'placeValue':
        assert len(values) == len(labels) and all(int(n) == n and 0 <= n <= 9 for n in values)
    if v['kind'] == 'circle':
        assert len(labels) == 2 and len(values) == 1 and values[0] > 0
    if v['kind'] == 'polygon':
        assert len(values) == 1 and int(values[0]) == values[0] and 3 <= values[0] <= 8
    if v['kind'] == 'coordinate':
        assert len(values) == 4 and len(labels) == 2 and all(0 <= n <= 10 for n in values)
    if v['kind'] == 'pie':
        assert len(values) == len(labels) and min(values) > 0
    return reader


def numerical_tokens(text):
    # Commas in lists must not be mistaken for decimal separators.
    return re.findall(r'\d+(?:\.\d+)?', text)


async def build(limit=None):
    load_dotenv(ROOT / 'backend/.env')
    client = genai.Client(api_key=os.environ['GEMINI_API_KEY'])
    model = os.getenv('GEMINI_MODEL_NAME', 'gemini-2.5-flash')
    sources = json.loads((ROOT / 'frontend/assets/teaching_packs/year6/library.json').read_text(encoding='utf8'))
    CACHE.mkdir(parents=True, exist_ok=True)
    sem = asyncio.Semaphore(3)
    request_lock = asyncio.Lock()
    last_request = 0.0

    async def request(prompt):
        nonlocal last_request
        text_schema = {'type':'STRING'}
        reader_schema = {'type':'OBJECT','properties':{
            **{k:text_schema for k in ['goal','idea','remember']},
            'examples':{'type':'ARRAY','items':{'type':'OBJECT','properties':{
                **{k:text_schema for k in ['question','answer','expression']},
                'steps':{'type':'ARRAY','items':text_schema}},'required':['question','answer','expression','steps']}},
            'visual':{'type':'OBJECT','properties':{**{k:text_schema for k in ['kind','title','caption']},
                'labels':{'type':'ARRAY','items':text_schema},'values':{'type':'ARRAY','items':{'type':'NUMBER'}},
                'denominator':{'type':'INTEGER'}},'required':['kind','title','caption','labels','values','denominator']}},
            'required':['goal','idea','remember','examples','visual']}
        schema = {'type':'OBJECT','properties':{'strings':{'type':'ARRAY','items':text_schema}},'required':['strings']} if prompt.startswith('Translate') else reader_schema
        for attempt in range(4):
            async with request_lock:
                now = asyncio.get_running_loop().time()
                await asyncio.sleep(max(0, 6.1 - (now-last_request)))
                last_request = asyncio.get_running_loop().time()
            try:
                response = await client.aio.models.generate_content(model=model, contents=prompt,
                    config=types.GenerateContentConfig(response_mime_type='application/json', response_schema=schema, temperature=0.15))
                return json.loads(response.text)
            except Exception as exc:
                if not isinstance(exc, json.JSONDecodeError) and getattr(exc, 'code', None) not in [429, 500, 502, 503, 504] or attempt == 3:
                    raise
                print('Pausing for the provider request limit; cached editions are preserved.', flush=True)
                await asyncio.sleep(40)

    async def edition(source):
        async with sem:
            path = CACHE / f"{source['code']}.json"
            if path.exists():
                result = json.loads(path.read_text(encoding='utf8'))
                en, ms = result['en'], result['ms']
                # Keep the teacher examples aligned with the clearer pupil page.
                for item in [en, ms]:
                    item['components'][4]['body'] = '\n\n'.join(e['question']+'\n'+'\n'.join(e['steps'])+'\n'+e['answer'] for e in item['reader']['examples'])
                    item['preparation'] = item['components'][0]['body'] + '\n' + item['source']
                entries = list(strings_in(en))
                other = dict(strings_in(ms))
                bad = [(keys,text) for keys,text in entries if numerical_tokens(text) != numerical_tokens(other[keys])]
                if bad:
                    fixed = await request('Translate these Year 6 mathematics strings into Bahasa Melayu ONLY. Return JSON {"strings":[translations in same order]}. Preserve EVERY digit sequence EXACTLY as written, including 100 instead of spelling it as seratus. Do not change dates, decimals or answers. Return complete translations; never truncate. No bilingual glosses.\n'+json.dumps([s for _,s in bad],ensure_ascii=False))
                    assert len(fixed['strings']) == len(bad)
                    for (keys,text), replacement in zip(bad,fixed['strings']):
                        assert numerical_tokens(text) == numerical_tokens(replacement)
                        replace_at(ms,keys,replacement)
                    ms['preparation'] = ms['components'][0]['body'] + '\n' + ms['source']
                path.write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n',encoding='utf8')
                return result
            en = copy.deepcopy(source)
            en['language'] = 'en'
            en['languageNote'] = 'English'
            # Keep original English questions and source illustrations in library.json.
            # The pupil reader uses new language-neutral native diagrams instead.
            for c in en['components']:
                c['body'] = c['body'].split('\n\nBM explanation:')[0]
                c.pop('visualSketch', None)
                c.pop('illustrations', None)
            en['preparation'] = en['components'][0]['body'] + '\n' + en['source']
            prompt = '''Create a clear Year 6 mathematics textbook-style pupil page, in ENGLISH ONLY, from the supplied teaching pack. This is an original teacher-reviewed resource, not an official textbook. Preserve the supplied curriculum scope. No new standards. Avoid Markdown, LaTeX or bilingual wording.
Return JSON with goal (one pupil-friendly 'I can...' sentence), idea (2-3 short sentences), remember (one useful check), examples (2 examples, each with question, steps [2-5 short mathematically explicit steps], answer, expression [plain arithmetic using + - * / parentheses OR empty string for non-pure numerical answers]), and visual {kind,title,caption,labels,values,denominator}.
Use supplied examples wherever possible. Do not invent misleading diagrams. Visual kinds and exact contracts:
placeValue: 2-8 labels for digit positions in descending order, values matching single digits of an example; include zero placeholders.
fractionBars: 2-5 labels, integer shaded-part values matching labels, denominator 1-20, each count at most 3*denominator.
bars: 2-5 labels and matching nonnegative values, at least one positive.
numberLine: labels [start,end,marker], values [start,end,marker] with start<end and start<=marker<=end.
circle: labels [radius,diameter], values [radius], positive radius; diagram is conceptual, not to scale.
polygon: 2-5 labels, values [number of sides], integer 3-8; conceptual, not to scale.
coordinate: 2 point labels, values [x1,y1,x2,y2], all coordinates in [0,10].
pie: 2-5 labels and matching positive frequency values; sectors proportional to these values.
steps: 2-5 short method labels and empty values, use only if other diagrams would be misleading.
denominator always an integer 1-20 (use 1 unless fractionBars). All examples, steps, answers and diagram numbers must agree. For pure arithmetic expression, answer must be only the resulting number or fraction. Use units in question/steps. Aim for a visual explanation pupils can actually follow.\n''' + json.dumps(en, ensure_ascii=False)
            for attempt in range(3):
                try:
                    reader_path = CACHE / f"{source['code']}-reader.json"
                    candidate = json.loads(reader_path.read_text(encoding='utf8')) if attempt == 0 and reader_path.exists() else await request(prompt)
                    reader_path.write_text(json.dumps(candidate, ensure_ascii=False), encoding='utf8')
                    en['reader'] = checked_reader(candidate)
                    break
                except (AssertionError, ValueError, KeyError, SyntaxError):
                    if attempt == 2: raise
                    prompt += '\nPrevious response had invalid structure or arithmetic. Recheck all contracts and exact arithmetic before returning a corrected complete page.'
            en['components'][4]['body'] = '\n\n'.join(e['question']+'\n'+'\n'.join(e['steps'])+'\n'+e['answer'] for e in en['reader']['examples'])
            entries = list(strings_in(en))
            # Language-specific source notes avoid bilingual topic and preparation text.
            translation = '''Translate EVERY value into clear Malaysian Bahasa Melayu for Year 6 mathematics. Return JSON {"strings": [translated values in exactly the supplied order]}. English must not remain in lessons, headings, explanations, questions, answers, example steps, or diagram labels. Preserve every numerical token EXACTLY (including 100 instead of seratus), operators, units, marks, exact mathematical meaning and curriculum cautions. Translate written number names correctly (million -> juta). Do not change answers or omit text. Book filenames, proper names KPM/BPK, SP codes and SI symbols may remain. For bibliographic references translate the surrounding prose. No bilingual glosses, Markdown or commentary.\n''' + json.dumps([s for _, s in entries], ensure_ascii=False)
            for attempt in range(3):
                translated = await request(translation)
                values = translated.get('strings', [])
                if len(values) == len(entries) and all(isinstance(v, str) and v.strip() for v in values):
                    break
                if attempt == 2: raise ValueError('Incomplete translation')
            ms = copy.deepcopy(en)
            for (keys, _), text in zip(entries, values):
                replace_at(ms, keys, text)
            ms['language'] = 'ms'
            ms['languageNote'] = 'Bahasa Melayu'
            checked_reader(ms['reader'])
            result = {'en': en, 'ms': ms}
            path.write_text(json.dumps(result, ensure_ascii=False, indent=2)+'\n', encoding='utf8')
            print(f"Prepared {source['code']} (EN + BM)", flush=True)
            return result

    selected = sources['packs'][:limit] if limit else sources['packs']
    results = await asyncio.gather(*(edition(p) for p in selected), return_exceptions=True)
    failures = [(p['code'],type(r).__name__) for p,r in zip(selected, results) if isinstance(r, Exception)]
    if failures:
        print('Incomplete editions (rerun resumes cached work): ' + str(failures), flush=True)
        raise ValueError('Some editions need correction; no partial library was published.')
    if not limit:
        output = {lang: {**{k:v for k,v in sources.items() if k not in ['packs','languageNote','language']}, 'language':lang, 'packs':[p[lang] for p in results]} for lang in ['en','ms']}
        TARGET.write_text(json.dumps(output, ensure_ascii=False, indent=2)+'\n', encoding='utf8')
    print(f"Validated {len(results)} separate editions per language", flush=True)


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--limit', type=int)
    asyncio.run(build(parser.parse_args().limit))

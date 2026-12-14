"""Convert the preserved authored packs into TeachVision module components.

Reads the local copy only. Never executes the source build script or changes the
Obsidian folder. Questions, answers and curriculum cautions remain attributed to
this authored draft collection. This is structural conversion, not AI generation.
"""
import hashlib
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / 'resources/teaching_packs/year6'
TARGET = ROOT / 'frontend/assets/teaching_packs/year6/library.json'


def clean(value):
    value = re.sub(r'\[\[([^]\n]+)\]\]', lambda m: m[1].split('|')[-1].split('/')[-1], value)
    return value.replace('**', '')


def convert():
    content = json.loads((SOURCE / 'pack-content.json').read_text(encoding='utf-8'))
    known = {s['id'].split('-SP')[-1]: s for s in json.loads((ROOT / 'backend/year6_skills.json').read_text(encoding='utf-8'))}
    if len(content['packs']) != 38 or {p['code'] for p in content['packs']} != set(known):
        raise ValueError('The library must cover the existing 38 learning standards exactly.')
    packs = []
    for p in content['packs']:
        code = p['code']
        raw = (SOURCE / f'SP-{code}.md').read_text(encoding='utf-8')
        prep = raw.split('## Teacher preparation and alignment', 1)[1].split('---', 1)[0]
        source = clean(re.search(r'^- \*\*Source:\*\* (.+)$', prep, re.M)[1])
        scope = clean(re.search(r'Curriculum scope \(paraphrased\):\*\* (.+)$', prep, re.M)[1])
        illustrations = [dict(asset='assets/teaching_packs/year6/illustrations/' + Path(image).name, caption='Conceptual illustration. Use real measuring tools for construction tasks.') for image in re.findall(r'!\[\[([^]]+\.png)\]\]', raw)]
        for image in illustrations:
            if not (ROOT / 'frontend' / image['asset']).is_file():
                raise ValueError('Missing pack illustration')
        def questions(key):
            return [dict(prompt=q, answer=a, marks=2, skillId=known[code]['id'], expression='', calculationChecked=False) for q, a in p[key]]
        def component(key, title, body, qs=None, activities=None, **extra):
            return dict(key=key, title=title, body=body, questions=qs or [], activities=activities or [], visuals=[], **extra)
        activities = [
            dict(minutes=5,title='Optional diagnostic or oral retrieval',description='Use the two diagnostic questions. If skipping written answers, use the same time for oral retrieval.'),
            dict(minutes=10,title='Visual explanation',description=p['explain']),
            dict(minutes=10,title='Worked examples',description='Model one example and ask pupils to explain the next step and an inverse check.'),
            dict(minutes=12,title='Partner / concrete activity',description=p['activity']),
            dict(minutes=13,title='Practice worksheet',description='Work independently first, then compare methods. Show working and appropriate units.'),
            dict(minutes=7,title='Independent assessment',description='Use fresh working without the answer key. Record any assistance.'),
            dict(minutes=3,title='Feedback and exit explanation',description='Ask for a method explanation or an error correction. Record only the evidence actually observed.'),
        ]
        scoring = 'Suggested lesson scoring: each assessment item has 1 mark for the required correct answer/features and 1 for valid working, construction process or explanation. Accept equivalent answers and valid methods. Inspect drawn constructions using an agreed tolerance. These marks do not automatically determine TP.'
        components = [
            component('lessonPlan','Lesson plan and partner activity',f"Learning standard {code}: {scope}\nPrior knowledge: {p['prior']}\nMaterials: {p['materials']}\nTarget: explain the key idea and complete the independent tasks with a defensible method. Broad standards may need further sessions.\n{scoring}",activities=activities),
            component('diagnostic','Optional diagnostic', 'Choose support using these questions. Use oral retrieval instead if appropriate.',qs=questions('diagnostic')),
            component('notes','Visual teaching notes',p['explain'] + '\n\nBM explanation: ' + p['bm'],visualSketch=p['visual'],illustrations=illustrations),
            component('slides','Teaching sequence', 'Use one idea at a time. Discuss the model before showing the symbolic working.',visualSketch=p['visual'],illustrations=illustrations,activities=[]),
            component('examples','Worked examples', '\n\n'.join(f'Example {i+1}. {value}' for i,value in enumerate(p['examples']))),
            component('practice','Practice worksheet','Show working and appropriate units. Compare methods after attempting the questions independently.',qs=questions('practice')),
            component('assessment','Independent assessment', 'Work independently without the answer key. Record any assistance. ' + scoring,qs=questions('assessment')),
            component('reassessment','Fresh reassessment', 'Use in a later lesson or after targeted teaching, outside the initial 60 minutes. Allow about five minutes or longer for construction or reasoning tasks. Preserve the first assessment.',qs=questions('reassessment')),
        ]
        # Source notes are retained in the pack, not inferred from validation status.
        packs.append(dict(code=code,title=p['title'],skillId=known[code]['id'],topic=known[code]['topicEn'],scope=scope,source=source,preparation=clean(prep.strip()),supportGuide=p['support'],languageNote=content['language'],sourceFile=f'SP-{code}.md',duration=60,components=components))
    manifest = {str(p.relative_to(SOURCE)).replace('\\','/'):hashlib.sha256(p.read_bytes()).hexdigest() for p in SOURCE.rglob('*') if p.is_file()}
    result = dict(version=1,created=content['created'],origin='authored-year6-library',language='English',languageNote=content['language'],sourceStatus=content['status'],packs=packs,sourceSha256=manifest)
    TARGET.write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    print(json.dumps({'packs':len(packs),'prompts':sum(len(c['questions']) for p in packs for c in p['components']),'sourceFiles':len(manifest)}))


if __name__ == '__main__':
    convert()

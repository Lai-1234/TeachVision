import copy
import json
from types import SimpleNamespace
from unittest.mock import AsyncMock
from fastapi import FastAPI
from fastapi.testclient import TestClient
import pytest
import teaching_pack_generation as module

SKILL = 'MY-MATH-Y6-KSSR2017-SP2.1.1'


def sample():
    components = []
    number = 1
    for key in module.PARTS:
        questions=[]
        for _ in range(module.COUNTS.get(key,0)):
            questions.append(dict(prompt=f'Calculate {number} + 1.',answer=str(number+1),marks=2,skillId=SKILL,expression=f'{number}+1'))
            number+=1
        components.append(dict(key=key,title=key,visuals=[dict(kind='fractionBars',title='Compare equal parts',caption='Each whole has four equal parts.',labels=['One half','One quarter'],values=[2,1],denominator=4)] if key in {'notes','examples','slides'} else [],body='Teacher-reviewed conceptual explanation and visual fraction activity.',questions=questions,activities=[dict(minutes=30,title='Model and discuss',description='Use fraction strips.'),dict(minutes=30,title='Practise and check',description='Explain a new example.')] if key=='lessonPlan' else []))
    return dict(title='Fraction division lesson',components=components)


def setup(monkeypatch, output):
    def auth(token):
        if token!='Bearer teacher': raise module.HTTPException(401,'Sign in')
        return 'owner'
    monkeypatch.setattr(module,'teacher_uid',auth)
    generate=AsyncMock(return_value=SimpleNamespace(text=json.dumps(output)))
    app=FastAPI()
    module.add_teaching_pack_generation(app,SimpleNamespace(aio=SimpleNamespace(models=SimpleNamespace(generate_content=generate))),'test-model')
    return TestClient(app),generate


def request(client,**changes):
    return client.post('/generate-teaching-pack/',json=dict(year=6,language='en',duration=60,pupilCount=8,skillIds=[SKILL],**changes),headers={'Authorization':'Bearer teacher'})


def test_full_pack_contract_exact_math_and_anonymous_context(monkeypatch):
    client,generate=setup(monkeypatch,sample())
    result=request(client)
    assert result.status_code==200
    assert len(result.json()['components'])==8
    assert all(q['calculationChecked'] for c in result.json()['components'] for q in c['questions'])
    assert generate.await_count==1
    assert json.loads(generate.call_args.kwargs['contents'][1])['year']==6
    assert client.post('/generate-teaching-pack/',json=dict(pupilCount=8,skillIds=[SKILL])).status_code==401
    assert generate.await_count==1


@pytest.mark.parametrize('fault',['missing','duplicate','math','skill','duration','repeated','count'])
def test_incomplete_or_inconsistent_ai_output_is_rejected(monkeypatch,fault):
    output=sample()
    if fault=='missing': output['components'].pop()
    if fault=='duplicate': output['components'][-1]=copy.deepcopy(output['components'][0])
    if fault=='math': output['components'][1]['questions'][0]['answer']='999'
    if fault=='skill': output['components'][1]['questions'][0]['skillId']='unknown'
    if fault=='duration': output['components'][0]['activities'][0]['minutes']=20
    if fault=='repeated': output['components'][-1]['questions'][0]['prompt']=output['components'][1]['questions'][0]['prompt']
    if fault=='count': output['components'][-1]['questions'].pop()
    client,_=setup(monkeypatch,output)
    assert request(client).status_code==502


def test_only_year6_and_known_curriculum_and_no_extra_identity_fields(monkeypatch):
    client,generate=setup(monkeypatch,sample())
    body=dict(year=3,pupilCount=8,skillIds=[SKILL])
    assert client.post('/generate-teaching-pack/',json=body,headers={'Authorization':'Bearer teacher'}).status_code==422
    assert request(client,studentNames=['PRIVATE']).status_code==422
    assert request(client,part='unknown').status_code==422
    assert generate.await_count==0


def test_single_component_regeneration_and_previous_question_exclusion(monkeypatch):
    output=sample(); output['components']=[output['components'][-1]]
    client,_=setup(monkeypatch,output)
    assert request(client,part='reassessment').status_code==200
    assert request(client,part='reassessment',previousQuestions=[output['components'][0]['questions'][0]['prompt']]).status_code==502


def test_exact_arithmetic_rejects_code_and_unsupported_operations():
    assert module.arithmetic('(1/2)/(1/4)')==2
    for expression in ['__import__("os")','2**200','[1,2]','1/0']:
        with pytest.raises((ValueError,ZeroDivisionError)):
            module.arithmetic(expression)


@pytest.mark.parametrize('kind,values,denominator', [('fractionBars',[8,1],2), ('numberLine',[1,1,1],1), ('bars',[-1,2],1), ('steps',[1,2],1)])
def test_invalid_visuals_rejected(monkeypatch,kind,values,denominator):
    output=sample()
    output['components'][2]['visuals'][0].update(kind=kind,values=values,denominator=denominator)
    client,_=setup(monkeypatch,output)
    assert request(client).status_code==502


def test_required_teaching_visual_and_fraction_word_notation(monkeypatch):
    assert module.arithmetic('2 over 5') == module.arithmetic('2/5')
    output=sample();output['components'][2]['visuals']=[]
    client,_=setup(monkeypatch,output)
    assert request(client).status_code==502


def test_invalid_draft_gets_one_bounded_correction_attempt(monkeypatch):
    output=sample();output['components'].pop()
    client,generate=setup(monkeypatch,output)
    generate.side_effect=[SimpleNamespace(text=json.dumps(output)),SimpleNamespace(text=json.dumps(sample()))]
    assert request(client).status_code==200
    assert generate.await_count==2
    assert 'previous draft failed validation' in generate.call_args.kwargs['contents'][2]

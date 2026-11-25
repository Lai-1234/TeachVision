"""Build the app's code/label crosswalk from the preserved research, without editing it."""
import hashlib
import json
from pathlib import Path

root = Path(__file__).resolve().parents[1]
source = root / 'docs/research/year6-2026-10-21/received/curriculum-map.json'
data = json.loads(source.read_text(encoding='utf-8'))
# Concise app paraphrases, not new official standard titles or qualified translation certificates.
ms = {
'1.1.1':'Baca dan tulis nombor hingga 10 000 000', '1.1.2':'Wakilkan nombor dan kenal pasti pola',
'1.1.3':'Pecahan juta dalam kehidupan harian','1.1.4':'Perpuluhan juta hingga tiga tempat perpuluhan',
'1.1.5':'Penukaran pecahan/perpuluhan juta dan nombor bulat','1.2.1':'Operasi asas dan bergabung melibatkan juta',
'1.3.1':'Nombor perdana dan gubahan dalam lingkungan 100','1.4.1':'Penyelesaian masalah nombor dan operasi',
'2.1.1':'Bahagi pecahan, nombor bulat dan nombor bercampur','2.2.1':'Darab perpuluhan dengan perpuluhan',
'2.2.2':'Bahagi perpuluhan dengan perpuluhan','2.3.1':'Tukar perpuluhan dan peratus melebihi 100%',
'2.3.2':'Tambah dan tolak peratus','2.3.3':'Nilai peratus daripada kuantiti perpuluhan dan sebaliknya',
'2.4.1':'Dua operasi berbeza melibatkan pecahan/perpuluhan','2.5.1':'Masalah harian pecahan, perpuluhan dan peratus',
'3.1.1':'Istilah kewangan dan dokumen transaksi','3.1.2':'Pengiraan harga, untung, rugi, diskaun dan kewangan',
'3.2.1':'Kenali insurans dan takaful','3.2.2':'Tujuan dan kepentingan insurans dan takaful',
'3.3.1':'Masalah harian kewangan','4.1.1':'Kenali zon masa','4.1.2':'Perbezaan masa antara dua bandar',
'4.2.1':'Masalah harian masa dan waktu','5.1.1':'Masalah hubungan panjang, jisim dan isi padu cecair',
'6.1.1':'Lukis poligon sekata dan ukur sudut pedalaman','6.1.2':'Bina sudut hingga 180 darjah',
'6.2.1':'Pusat, diameter dan jejari bulatan','6.2.2':'Lukis dan label bulatan mengikut jejari',
'6.3.1':'Masalah harian ruang','7.1.1':'Jarak mengufuk dan mencancang menggunakan skala',
'7.2.1':'Nisbah dua kuantiti dalam bentuk termudah','7.3.1':'Kuantiti berkadaran berdasarkan nisbah',
'7.4.1':'Masalah koordinat, nisbah dan kadaran','8.1.1':'Lengkapkan dan tafsir carta pai',
'8.2.1':'Peristiwa mungkin atau tidak mungkin berlaku','8.2.2':'Lima kategori kebolehjadian dan alasan',
'8.3.1':'Masalah data dan kebolehjadian',
}
records = []
for topic in data['topics']:
    for sub in topic['subtopics']:
        for skill in sub['skills']:
            code = skill['standard_pembelajaran']
            records.append({'id': skill['id'], 'code': code, 'en': skill['outcome_paraphrase_en'],
                'ms': ms[code], 'topicEn': topic['labels']['en'].title(), 'topicMs': topic['labels']['bm'].capitalize(),
                'source': f"KSSR (Semakan 2017), Year 6; BM p.{skill['source_pages']['bm']['printed']}; EN p.{skill['source_pages']['en']['printed']}"})
header = '''import 'curriculum_labels.dart';
// Generated from preserved research by scripts/build_curriculum_catalog.py.
// Labels are concise app paraphrases; teacher review is required.
class CurriculumSkill {
  const CurriculumSkill(this.id,this.code,this.en,this.ms,this.topicEn,this.topicMs,this.source);
  final String id,code,en,ms,topicEn,topicMs,source;
  String label(String language) => '$code - ${language == "ms" ? ms : (yearSixSkillTitles[code] ?? en)}';
}
const curriculumSkills = <CurriculumSkill>[
'''
lines = []
for r in records:
    lines.append('  CurriculumSkill(' + ','.join(json.dumps(r[k],ensure_ascii=False).replace('$',r'\$') for k in ['id','code','en','ms','topicEn','topicMs','source']) + '),')
output = header + '\n'.join(lines) + '\n];\n'
output += "CurriculumSkill? curriculumSkill(String id) { for(final s in curriculumSkills) { if(s.id==id) return s; } return null; }\n"
output += f"const curriculumSourceHash = '{hashlib.sha256(source.read_bytes()).hexdigest()}';\n"
(root/'frontend/lib/features/assessment/curriculum_catalog.dart').write_text(output,encoding='utf-8')
(root/'backend/year6_skills.json').write_text(json.dumps(records,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
print(f'Generated {len(records)} source-linked EN/BM skills.')

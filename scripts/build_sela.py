"""Run after select_verses.py. BBE is the en_bbe.json edition from thiagobodruk/bible."""
import json,sys,re,random
from pathlib import Path
root=Path(__file__).resolve().parents[1]
file=root/'assets/verses.json'
d=json.loads(file.read_text())
bible=json.loads(Path(sys.argv[1]).read_text(encoding='utf-8-sig'))
lines=[x for x in (root/'scripts/sela.txt').read_text().splitlines() if x]
assert len(lines)==104
moods=[s.split() for s in ["94:6 39:53 3:139 93:3 26:80 65:7 9:40 70:5","13:28 2:286 3:173 20:25 2:153 112:2 3:159 40:60","1:6 94:8 20:114 96:1 2:45 51:56 92:12 2:216","53:39 74:7 55:60 91:9 3:134 2:186 49:10 93:9","55:13 1:2 108:1 14:7 2:152 93:11 78:9 23:1","78:9 2:286 65:7 2:45 74:7","39:53 94:6 9:40 93:3 13:28","55:13 108:1 1:2 14:7 93:11"]]
for v,en in zip(d['verses'],lines[:40]):
 v.update(sourceCode=0,en=en,moods=[i for i,ids in enumerate(moods) if v['id'] in ids])
 assert v['moods']
books={19:'Mazmur',20:'Amsal',40:'Matius',45:'Roma',52:'1 Tesalonika',62:'1 Yohanes',50:'Filipi'}
d['extras']=[]
for i,row in enumerate(lines[40:]):
 source=i//16+1
 if source==1:
  ref,txt=row.split('|')
  b,c,n=map(int,ref.split(':'))
  en=bible[b-1]['chapters'][c-1][n-1].removeprefix('- NUN - ')
  name=f'{books[b]} {c}:{n}'
  id='b-'+ref
 else:
  txt,en=row.split('|')
  name=['','','Umum','Filosofi','Motivasi'][source]
  id=f'sela-{source}-{i%16}'
 d['extras'].append(dict(id=id,name=name,arabic='',text=txt,en=en,sourceCode=source,moods=[(i%16)//2]))
random.Random(481).shuffle(d['extras'])
file.write_text(json.dumps(d,ensure_ascii=False,indent=1)+'\n')

"""Compile original context notes and prompts, checked against cached EQuran v2 references."""
from pathlib import Path
import json, sys
root=Path(__file__).resolve().parents[1]
catalog=json.loads((root/'assets/verses.json').read_text())
all_ids={v['id'] for v in catalog['verses']+catalog['legacy']}
index={}
sources={}
for row in (root/'scripts/reflections.txt').read_text().splitlines():
    key,context,question=row.split('|')
    chapter,nums=key.split(':')
    if chapter not in sources:
        data=json.loads((Path(sys.argv[1])/(chapter+'.json')).read_text())['data']
        assert str(data['nomor'])==chapter
        sources[chapter]={str(t['ayat']):t['teks'] for t in data['tafsir']}
    for span in nums.split(','):
        lo,*hi=map(int,span.split('-'))
        for n in range(lo,hi[0]+1 if hi else lo+1):
            id=f'{chapter}:{n}'
            assert sources[chapter][str(n)].strip() and id not in index, id
            assert context and question.endswith('?')
            index[id]={'context':context,'prompt':question}
assert set(index)==all_ids,(all_ids-set(index),set(index)-all_ids)
folder=Path(sys.argv[1]).parent
arabic=json.loads((folder/'q-text-uthmani-quran.json').read_text())
indo=json.loads((folder/'q-translations-id-affairs-quran.json').read_text())
for v in catalog['verses']+catalog['legacy']:
    c,n=map(int,v['id'].split(':'))
    a,t=arabic[c-1],indo[c-1]
    assert a['id']==t['id']==c and len(a['verses'])==len(t['verses'])
    excerpt=[]
    for k in range(max(1,n-1),min(n+1,len(a['verses']))+1):
        av,tv=a['verses'][k-1],t['verses'][k-1]
        assert av['id']==tv['id']==k
        if k==n:
            assert av['text']==v['arabic'] and tv['translation']==v['text']
        excerpt.append(dict(id=f'{c}:{k}',arabic=av['text'],text=tv['translation'],notes=tv.get('footnotes')))
    index[v['id']]['passage']=excerpt
print(len(index),'verses',len({v['context'] for v in index.values()}),'passages')
(root/'assets/study.json').write_text(json.dumps(index,ensure_ascii=False,indent=1)+'\n')

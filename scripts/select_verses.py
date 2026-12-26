"""Build the offline calendar from unmodified Quran JSON chapter/verse pairs.

Pass a folder containing q-{chapters,text-uthmani-quran,translations-id-affairs-quran}.json
from https://quran-json.risanb.com/{chapters,text/uthmani/quran,translations/id-affairs/quran}.json.
"""
import json, random, re, sys
from pathlib import Path
base = Path(sys.argv[1])
def read(key):
    return json.loads((base / ('q-' + key + '.json')).read_text())

names = """Al-Fatihah|Al-Baqarah|Ali Imran|An-Nisa|Al-Ma'idah|Al-An'am|Al-A'raf|Al-Anfal|At-Taubah|Yunus|Hud|Yusuf|Ar-Ra'd|Ibrahim|Al-Hijr|An-Nahl|Al-Isra|Al-Kahf|Maryam|Taha|Al-Anbiya|Al-Hajj|Al-Mu'minun|An-Nur|Al-Furqan|Asy-Syu'ara|An-Naml|Al-Qasas|Al-Ankabut|Ar-Rum|Luqman|As-Sajdah|Al-Ahzab|Saba|Fatir|Yasin|As-Saffat|Sad|Az-Zumar|Gafir|Fussilat|Asy-Syura|Az-Zukhruf|Ad-Dukhan|Al-Jasiyah|Al-Ahqaf|Muhammad|Al-Fath|Al-Hujurat|Qaf|Az-Zariyat|At-Tur|An-Najm|Al-Qamar|Ar-Rahman|Al-Waqi'ah|Al-Hadid|Al-Mujadilah|Al-Hasyr|Al-Mumtahanah|As-Saff|Al-Jumu'ah|Al-Munafiqun|At-Tagabun|At-Talaq|At-Tahrim|Al-Mulk|Al-Qalam|Al-Haqqah|Al-Ma'arij|Nuh|Al-Jinn|Al-Muzzammil|Al-Muddassir|Al-Qiyamah|Al-Insan|Al-Mursalat|An-Naba|An-Nazi'at|Abasa|At-Takwir|Al-Infitar|Al-Mutaffifin|Al-Insyiqaq|Al-Buruj|At-Tariq|Al-A'la|Al-Gasyiyah|Al-Fajr|Al-Balad|Asy-Syams|Al-Lail|Ad-Duha|Al-Insyirah|At-Tin|Al-Alaq|Al-Qadr|Al-Bayyinah|Az-Zalzalah|Al-Adiyat|Al-Qari'ah|At-Takasur|Al-Asr|Al-Humazah|Al-Fil|Quraisy|Al-Ma'un|Al-Kausar|Al-Kafirun|An-Nasr|Al-Lahab|Al-Ikhlas|Al-Falaq|An-Nas""".split('|')
arabic = read('text-uthmani-quran')
translations = read('translations-id-affairs-quran')
assert len(names) == len(arabic) == len(translations) == 114
catalog = {}
for i,(a,t,c) in enumerate(zip(arabic,translations,read('chapters')),1):
    assert i == a['id'] == t['id'] == c['id']
    assert len(a['verses']) == len(t['verses']) == c['total_verses']
    for j,(av,tv) in enumerate(zip(a['verses'],t['verses']),1):
        assert av['id'] == tv['id'] == j
        key = f'{i}:{j}'
        v = dict(id=key,name=names[i-1],arabic=av['text'],text=tv['translation'])
        if tv.get('footnotes'): v['notes']=tv['footnotes']
        catalog[key] = v
assert len(catalog) == 6236

# Order is deterministic. References outside the active set remain available to old bookmarks.
root=Path(__file__).resolve().parents[1]
picks="94:6 39:53 3:139 93:3 26:80 65:7 9:40 70:5 13:28 2:286 3:173 20:25 2:153 112:2 3:159 40:60 1:6 94:8 20:114 96:1 2:45 51:56 92:12 2:216 53:39 74:7 55:60 91:9 3:134 2:186 49:10 93:9 55:13 1:2 108:1 14:7 2:152 93:11 78:9 23:1".split()
assert len(picks)==len(set(picks))==40
selected=[catalog[key] for key in picks]
legacy=[catalog[k] for k in (root/'scripts/legacy.txt').read_text().split() if k not in picks]
def letters(s):
    return re.sub('[^ء-غف-يٱ]','',s)
for row in (root/'scripts/excerpts.txt').read_text().splitlines():
    key,quote,phrase=row.split('|')
    v=catalog[key]
    assert key in picks and quote in v['text'],key
    words=[(letters(w.group()),w.start(),w.end()) for w in re.finditer(r'\S+',v['arabic']) if letters(w.group())]
    n=len(phrase.split())
    spans=[(words[i][1],words[i+n-1][2]) for i in range(len(words)-n+1) if ' '.join(w[0] for w in words[i:i+n])==phrase]
    assert len(spans)==1,(key,phrase,words)
    start,end=spans[0]
    v['quote']=quote.rstrip(',')
    v['phrase']=v['arabic'][start:end]
for v in selected:
    if 'quote' not in v:
        # Exclude only trailing footnote markers on small surfaces.
        v['display']=re.sub(r'\d+\)$','',v['text'])
    assert len(v.get('quote') or v['display'])<=80,v
rng=random.Random(1426)
rng.shuffle(selected)
data=dict(notice=arabic[0]['notice'],source='Kementerian Agama RI · QuranEnc.com · indonesian_affairs v1.0.1 · https://quranenc.com/en/browse/indonesian_affairs/',verses=selected,legacy=legacy)
(root/'assets/verses.json').write_text(json.dumps(data,ensure_ascii=False,indent=1)+'\n')
print(len(selected),len(legacy))

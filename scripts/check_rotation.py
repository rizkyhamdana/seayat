from pathlib import Path
import os
import subprocess
from tempfile import TemporaryDirectory
s=Path('ios/SelaWidget/SelaWidget.swift').read_text()
s='import Foundation\n'+s[s.index('private struct Catalog'):s.index('struct Entry:')]
s=s.replace('Bundle.main.url(forResource: "verses", withExtension: "json")','URL(string:CommandLine.arguments[1])')
s+="""
let shared: [String:Any] = ["appRef":"hidden","homeRef":"compact","lockRef":"full"]
precondition(CitationMode.resolve(home:true, shared:shared,local:nil) == .compact)
precondition(CitationMode.resolve(home:false, shared:shared,local:["citation":"inherit"]) == .full)
precondition(CitationMode.resolve(home:false, shared:shared,local:["citation":"hidden","custom":false]) == .hidden)
precondition(CitationMode.resolve(home:true, shared:nil,local:["citation":"compact"]) == .compact)
precondition(CitationMode.resolve(home:false, shared:nil,local:nil) == .full)
for var verse in Verse.all {
 verse.citation = .hidden
 precondition(verse.caption.isEmpty)
 verse.citation = .compact
 let prefix = verse.quote == nil ? "" : "Penggalan · "
 let compact = verse.quran ? prefix + "QS. " + verse.id : verse.name
 precondition(verse.caption == compact)
 verse.citation = .full
 precondition(verse.caption.contains(verse.name))
}
for source in 1...31 {
 for mask in [0,1,2,4,8,16,32,64,128,255] {
  let rows = Verse.rotation(["sources":source,"moods":mask],arabic:false)
  print(rows.map{$0.id}.joined(separator:","))
 }
}
"""
with TemporaryDirectory() as folder:
    source = Path(folder) / 'rotation.swift'
    source.write_text(s)
    output = Path(folder) / 'rotations.txt'
    with output.open('w') as f:
        subprocess.run(['swift', str(source), Path('assets/verses.json').resolve().as_uri()], stdout=f, check=True)
    subprocess.run(['flutter', 'test', '--no-pub', 'test/rotation_test.dart'],
                   env={**os.environ, 'SELA_SWIFT_ROTATIONS': str(output)}, check=True)

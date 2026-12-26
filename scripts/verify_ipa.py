"""Verify the device package before personal signing with AltStore."""
from pathlib import Path
from zipfile import ZipFile
import subprocess, tempfile, hashlib, json, plistlib, re, sys

root = Path(__file__).resolve().parents[1]
archive = Path(sys.argv[1])
release, build = re.search(r'^version: (.+)\+(\d+)$', (root/'pubspec.yaml').read_text(), re.M).groups()
app = 'Payload/Runner.app/'
widget = app+'PlugIns/SelaWidget.appex/'
assets = app+'Frameworks/App.framework/flutter_assets/assets/'
with ZipFile(archive) as ipa:
    assert ipa.testzip() is None
    for bundle in (app, widget):
        info = plistlib.loads(ipa.read(bundle+'Info.plist'))
        assert info['CFBundleDisplayName'] == info['CFBundleName'] == 'Seayat'
        assert info['DTPlatformName'] == 'iphoneos'
        print(info['CFBundleDisplayName'], info['CFBundleExecutable'])
        print(info['CFBundleIdentifier'], info['CFBundleShortVersionString'], info['CFBundleVersion'])
        assert info['CFBundleVersion'] == build and info['CFBundleShortVersionString'] == release
        assert ipa.getinfo(bundle+info['CFBundleExecutable']).file_size > 0
        with tempfile.TemporaryDirectory() as scratch:
            binary = Path(scratch) / info['CFBundleExecutable']
            binary.write_bytes(ipa.read(bundle+info['CFBundleExecutable']))
            rights = subprocess.check_output(['codesign','-d','--entitlements','-','--xml',str(binary)])
            assert plistlib.loads(rights) == {'com.apple.security.application-groups':['group.id.seayat.app']}
            assert bundle+'embedded.mobileprovision' not in ipa.namelist()
            print('Verified Seayat App Group')
        assert not plistlib.loads(ipa.read(bundle+'PrivacyInfo.xcprivacy'))['NSPrivacyTracking']
    assert [n for n in ipa.namelist() if n.endswith('.appex/Info.plist')] == [widget+'Info.plist']
    actions = ipa.read(widget+'Metadata.appintents/extract.actionsdata')
    for field in ('VerseConfiguration', 'citation', 'Rujukan', 'Ikuti preferensi', 'Lengkap', 'Ringkas', 'Sembunyikan'):
        assert field.encode() in actions, field
    for asset in ('verses.json','study.json','light.png','night.png','dawn.png','ocean.png'):
        assert ipa.read(assets+asset) == (root/'assets'/asset).read_bytes(), asset
    assert ipa.read(widget+'verses.json') == ipa.read(assets+'verses.json')
    data = json.loads(ipa.read(assets+'verses.json'))
    study = json.loads(ipa.read(assets+'study.json'))
    assert len(data['verses']) == len({v['id'] for v in data['verses']}) == 40
    assert len(data['verses'] + data['extras']) == len({v['id'] for v in data['verses']+data['extras']}) == 104
    assert set(study) == {v['id'] for v in data['verses']+data['legacy']}
    print(len(study), 'study entries verified')
print('SHA256', hashlib.sha256(archive.read_bytes()).hexdigest())

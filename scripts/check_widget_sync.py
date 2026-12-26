"""Exercise the Foundation-only bridge shared by Runner and the widget."""
from pathlib import Path
import subprocess
import tempfile

source = Path('ios/Shared.swift').read_text().split('enum Shared {')[0]
checks = '''
let base = WidgetBridge.base
let signed = base + ".TESTTEAM01"
let stranger = "group.example.foreign"
precondition(WidgetBridge.resolve(groups:[stranger,signed], accessible:{ _ in true }) == signed)
precondition(WidgetBridge.resolve(groups:[stranger], accessible:{ $0 == stranger }) == nil)
precondition(WidgetBridge.resolve(groups:[], accessible:{ $0 == base }) == base)
precondition(WidgetBridge.resolve(groups:[signed], accessible:{ _ in false }) == nil)
let name = "test.sync." + UUID().uuidString
let app = UserDefaults(suiteName:name+".app")!
let group = UserDefaults(suiteName:name+".widget")!
defer {
    app.removePersistentDomain(forName:name+".app")
    group.removePersistentDomain(forName:name+".widget")
}
app.set(["sources":5,"lockRef":"hidden","homeRef":"compact","history":["1:6"]], forKey:"feed")
app.set(["scene":2,"lock":["primary":"minimal"]], forKey:"style")
precondition(!WidgetBridge.publish(from:app,to:nil))
precondition(WidgetBridge.status(nil)["linked"] == false)
precondition(WidgetBridge.publish(from:app,to:group))
let snapshot = group.dictionary(forKey:WidgetBridge.key)!
let content = snapshot["content"] as! [String:Any]
let feed = content["feed"] as! [String:Any]
precondition(feed["history"] == nil && feed["sources"] as? Int == 5)
precondition((content["style"] as! [String:Any])["scene"] as? Int == 2)
let rev = snapshot["revision"] as! String
WidgetBridge.acknowledge(rev, home:true, in:group)
precondition(WidgetBridge.status(group) == ["linked":true,"home":true,"lock":false])
WidgetBridge.acknowledge(rev, home:false, in:group)
precondition(WidgetBridge.status(group)["lock"] == true)
app.set(["sources":5,"lockRef":"hidden","homeRef":"compact","history":["13:28"]], forKey:"feed")
precondition(!WidgetBridge.publish(from:app,to:group))
app.set(["sources":5,"lockRef":"full","homeRef":"hidden"],forKey:"feed")
precondition(WidgetBridge.publish(from:app,to:group))
WidgetBridge.acknowledge(rev, home:false, in:group)
precondition(WidgetBridge.status(group) == ["linked":true,"home":false,"lock":false])
app.set(["scene":3],forKey:"style")
precondition(WidgetBridge.publish(from:app,to:group))
print("Widget bridge tests passed")
'''
with tempfile.TemporaryDirectory() as folder:
    path = Path(folder) / 'main.swift'
    path.write_text(source + checks)
    subprocess.run(['swift', str(path)], check=True)

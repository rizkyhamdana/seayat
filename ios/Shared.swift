import Foundation

enum WidgetBridge {
    static let base = "group.id.seayat.app"
    static let key = "seayat.sync.v1"

    // AltStore adds the signing team's suffix to each original App Group.
    static func resolve(groups: [String], accessible: (String) -> Bool) -> String? {
        let candidates = groups.filter { $0.hasPrefix(base + ".") && $0.count > base.count + 1 }
        return (candidates + [base]).first(where: accessible)
    }

    @discardableResult
    static func publish(from source: UserDefaults, to target: UserDefaults?) -> Bool {
        guard let target else { return false }
        var content: [String: Any] = [:]
        if var feed = source.dictionary(forKey: "feed") {
            feed.removeValue(forKey: "history")
            content["feed"] = feed
        }
        if let style = source.dictionary(forKey: "style") {
            content["style"] = style
        }
        // A single value keeps the revision and both settings together.
        let old = target.dictionary(forKey: key)
        if let previous = old?["content"] as? NSDictionary, previous.isEqual(to: content) { return false }
        target.set(["revision": UUID().uuidString, "content": content], forKey: key)
        return true
    }

    static func acknowledge(_ revision: String, home: Bool, in store: UserDefaults?) {
        let receipt = home ? "seayat.read.home" : "seayat.read.lock"
        guard let store, store.string(forKey: receipt) != revision,
              store.dictionary(forKey: key)?["revision"] as? String == revision else { return }
        store.set(revision, forKey: receipt)
    }

    static func status(_ store: UserDefaults?) -> [String: Bool] {
        guard let store, let revision = store.dictionary(forKey: key)?["revision"] as? String else {
            return ["linked": false]
        }
        return ["linked": true, "home": store.string(forKey: "seayat.read.home") == revision,
                "lock": store.string(forKey: "seayat.read.lock") == revision]
    }
}

enum Shared {
    static let group = WidgetBridge.resolve(groups: Bundle.main.infoDictionary?["ALTAppGroups"] as? [String] ?? []) {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: $0) != nil
    }
    static let store = group.flatMap { UserDefaults(suiteName: $0) }
    static let kind = "SeayatWidget"
    static let language = "arabic"
}

import SwiftUI

struct ReadingStyle {
    let values: [String: Any]
    func pick<T>(_ key: String, _ choices: [T], _ fallback: Int = 0) -> T {
        let i = values[key] as? Int ?? fallback
        return choices[choices.indices.contains(i) ? i : fallback]
    }
    var asset: String { pick("scene", ["dawn", "light", "night", "ocean"]) }
    var ink: Color { customColor }
    var alignment: TextAlignment { pick("align", [.leading, .center, .trailing], 1) }
    var anchor: HorizontalAlignment { pick("align", [.leading, .center, .trailing], 1) }
    func font(_ size: CGFloat, arabic: Bool = false) -> Font {
        let scale: CGFloat = pick("size", [0.88, 1, 1.12], 1)
        let name = arabic ? pick("script", ["GeezaPro","Damascus","AlNile"]) : pick("face", ["Georgia","","Palatino-Roman","AvenirNext-Regular"])
        return name.isEmpty ? .system(size: size * scale) : .custom(name, fixedSize: size * scale)
    }
}

struct WideReading: View {
    let style: ReadingStyle
    let arabic, text, reference: String
    var poster = false
    var body: some View {
        VStack(alignment: style.anchor, spacing: poster ? 16 : 6) {
            if !arabic.isEmpty { Text(arabic).font(style.font(poster ? 32 : 23, arabic: true)).lineLimit(2) }
            Text(text).font(style.font(poster ? 24 : 17)).lineLimit(poster ? 4 : 3)
            if !reference.isEmpty { Text(reference).font(.system(size: poster ? 14 : 11, weight: .semibold)) }
        }
        .minimumScaleFactor(0.68)
        .multilineTextAlignment(style.alignment)
        .frame(maxWidth: .infinity, alignment: Alignment(horizontal: style.anchor, vertical: .center))
    }
}

import CoreImage

extension ReadingStyle {
    var photo: String? {
        guard let path = values["photo"] as? String, !path.isEmpty else {return nil}
        let file = URL(fileURLWithPath:path)
        guard file.pathExtension == "jpg", UUID(uuidString:file.deletingPathExtension().lastPathComponent) != nil else {return nil}
        return file.lastPathComponent
    }
    var localPhoto: URL? {
        photo.map { Shared.directory.appendingPathComponent($0) }
    }
    var backdrop: UIImage? {
        if let url = localPhoto {return UIImage(contentsOfFile:url.path)}
        return UIImage(named:asset)
    }
    var tint: Int { values["ink"] as? Int ?? 0 }
    var darkText: Bool { tint == 0 ? asset == "light" && photo == nil : [5,6].contains(tint) }
    var customColor: Color {
        let colors = [0xfffaf2,0xffffff,0xffdfa4,0xacffe1,0xffc9d9,0x103f46,0x121729,0xc5caff]
        let i = colors.indices.contains(tint) ? tint : 0
        let rgb = colors[i == 0 && darkText ? 5 : i]
        return Color(red: Double(rgb >> 16)/255,green:Double((rgb >> 8)&255)/255,blue:Double(rgb&255)/255)
    }
    // Render a small, opaque bitmap before handing the timeline to WidgetKit.
    func render(_ image: UIImage, wide: Bool) -> UIImage {
        let size = wide ? CGSize(width:840,height:394) : image.size
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let frame = CGRect(origin:.zero,size:size)
        let bitmap = UIGraphicsImageRenderer(size:size,format:format).image { _ in
            if wide && photo != nil {
                let scale = max(size.width/image.size.width,size.height/image.size.height)
                let w = image.size.width*scale, h = image.size.height*scale
                image.draw(in:CGRect(x:(size.width-w)/2,y:(size.height-h)*CGFloat(values["focus"] as? Int ?? 50)/100,width:w,height:h))
            } else {image.draw(in:frame)}
        }
        let radius = CGFloat(values["blur"] as? Int ?? 0) * size.width / 400
        var result = bitmap
        if radius > 0, let input = CIImage(image:bitmap) {
            let output = input.clampedToExtent().applyingFilter("CIGaussianBlur",parameters:["inputRadius":radius]).cropped(to:input.extent)
            if let cg = CIContext().createCGImage(output,from:input.extent) {result = UIImage(cgImage:cg)}
        }
        let light = CGFloat(values["brightness"] as? Int ?? 0)/100
        return UIGraphicsImageRenderer(size:size,format:format).image { context in
            result.draw(in:frame)
            (light < 0 ? UIColor.black : UIColor.white).withAlphaComponent(abs(light)).setFill()
            context.cgContext.setBlendMode(.normal); context.cgContext.fill(frame)
            if wide {
                (darkText ? UIColor.white : UIColor.black).withAlphaComponent(0.30).setFill()
                context.cgContext.setBlendMode(.normal); context.cgContext.fill(frame)
            }
        }
    }
}

extension Shared {
    static var directory: URL {
        FileManager.default.urls(for:.applicationSupportDirectory,in:.userDomainMask)[0].appendingPathComponent("SeayatPhotos",isDirectory:true)
    }
    static var widgetImage: URL? {
        guard let group else { return nil }
        return FileManager.default.containerURL(forSecurityApplicationGroupIdentifier:group)?.appendingPathComponent("SeayatWide-v2.jpg")
    }
}

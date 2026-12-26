import AppIntents
import SwiftUI
import WidgetKit

private struct Catalog: Decodable {
    let verses, extras: [Verse]
}

enum CitationMode: String, Decodable {
    case inherit, full, compact, hidden

    static func resolve(home: Bool, shared: [String: Any]?, local: [String: Any]?) -> Self {
        if let raw = local?["citation"] as? String, let choice = Self(rawValue: raw), choice != .inherit {
            return choice
        }
        let key = home ? "homeRef" : "lockRef"
        guard let raw = shared?[key] as? String, let choice = Self(rawValue: raw), choice != .inherit else { return .full }
        return choice
    }
}

struct Verse: Decodable {
    var citation: CitationMode? = nil
    let id, name, arabic, text: String
    let quote, phrase, display: String?
    var sourceCode: Int? = nil
    var moods: [Int]? = nil
    var en: String? = nil
    var english: Bool? = nil
    var hide: Bool? = nil
    var quran: Bool { (sourceCode ?? 0) == 0 }
    var shortText: String { english == true ? en ?? text : quote ?? display ?? text }
    var shortArabic: String { phrase ?? arabic }
    var caption: String {
        guard citation != .hidden else { return "" }
        if sourceCode == 1 { return citation == .compact ? name : "Alkitab · " + name }
        if !quran { return hide == true ? "" : (citation == .compact ? name : name + " · Seayat") }
        let label = citation == .compact ? "QS. \(id)" : "QS. \(name) \(id)"
        return quote == nil ? label : "Penggalan · " + label
    }
    static let all: [Verse] = {
        guard let url = Bundle.main.url(forResource: "verses", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let catalog = try? JSONDecoder().decode(Catalog.self, from: data), !catalog.verses.isEmpty
        else { return [Verse(id: "94:6", name: "Al-Insyirah", arabic: "إِنَّ مَعَ الْعُسْرِ يُسْرًا", text: "Sesungguhnya bersama kesulitan ada kemudahan.", quote:nil, phrase:nil, display:nil)] }
        return catalog.verses + catalog.extras
    }()
    static func rotation(_ prefs: [String:Any], arabic:Bool) -> [Verse] {
        let sources = arabic ? 1 : (prefs["sources"] as? Int ?? 1)
        let moods = prefs["moods"] as? Int ?? 0
        var bins = Array(repeating:[Verse](),count:5)
        for var item in all {
            let i = item.sourceCode ?? 0
            guard bins.indices.contains(i), sources & (1 << i) != 0 else {continue}
            guard moods == 0 || (item.moods ?? []).contains(where:{moods & (1 << $0) != 0}) else {continue}
            item.english = prefs["english"] as? Bool
            item.hide = prefs["hide"] as? Bool
            bins[i].append(item)
        }
        var slots: [(rank:Int,count:Int,verse:Verse)] = []
        for bin in bins {
            for (index,verse) in bin.enumerated() {
                slots.append((2*index+1,bin.count,verse))
            }
        }
        slots.sort { a,b in
            let left = a.rank*b.count
            let right = b.rank*a.count
            if left == right { return (a.verse.sourceCode ?? 0) < (b.verse.sourceCode ?? 0) }
            return left < right
        }
        let order = slots.map { $0.verse }
        return order.isEmpty ? [all[0]] : order
    }
}

struct Entry: TimelineEntry {
    let date: Date
    let verse: Verse
    let fixedArabic: Bool
    let arabic: Bool
    let style: ReadingStyle
    let picture: UIImage?
}

struct Provider: TimelineProvider {
    var fixedArabic = false
    func entries(_ family: WidgetFamily, local: [String: Any]? = nil, timeline: Bool = false) -> [Entry] {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        let now = Date()
        let store = Shared.store
        let snapshot = store?.dictionary(forKey: WidgetBridge.key)
        let content = snapshot?["content"] as? [String: Any]
        let shared = content?["feed"] as? [String: Any]
        let custom = local?["custom"] as? Bool == true
        let prefs = custom ? (local ?? [:]) : shared ?? local ?? [:]
        let period = prefs["period"] as? Int ?? 24
        let arabic = fixedArabic
        let citation = CitationMode.resolve(home: family == .systemMedium, shared: shared, local: local)
        let all = Verse.rotation(prefs,arabic:arabic)
        var values = content?["style"] as? [String: Any] ?? [:]
        if let local {values["lock"]=local}
        let style = ReadingStyle(values:values)
        let origin = calendar.date(from: DateComponents(year: 2026, month: 4, day: 6))!
        var picture: UIImage?
        if family == .systemMedium {
            picture = Shared.widgetImage.flatMap { UIImage(contentsOfFile:$0.path) }
            if picture == nil, let original = UIImage(named:style.asset) {
                picture = style.render(original,wide:true)
            }
        }
        // Record reads by real timelines only, never by gallery previews.
        if timeline, let revision = snapshot?["revision"] as? String {
            WidgetBridge.acknowledge(revision, home: family == .systemMedium, in: store)
        }
        var next = now
        return (0...15).map { _ in
            let date = next
            let hour = calendar.component(.hour,from:date)
            let days = calendar.dateComponents([.day],from:origin,to:calendar.startOfDay(for:date)).day!
            let slot = Int(floor(Double(days*24+hour-5)/Double(period)))
            let index = ((slot % all.count) + all.count) % all.count
            let delta = period - ((hour-5+24) % period)
            let target = calendar.date(byAdding:.day,value:(hour+delta)/24,to:date)!
            next = calendar.date(bySettingHour:(hour+delta)%24,minute:0,second:0,of:target)!
            if next <= date { next = date.addingTimeInterval(3600) }
            var verse = all[index]
            verse.citation = citation
            return Entry(date: date, verse: verse, fixedArabic: fixedArabic, arabic: arabic, style: style, picture: picture)
        }
    }

    func placeholder(in context: Context) -> Entry { entries(context.family)[0] }
    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) { completion(entries(context.family)[0]) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        completion(Timeline(entries: entries(context.family, timeline: true), policy: .atEnd))
    }
}

struct VerseView: View {
    let entry: Entry
    @Environment(\.widgetFamily) var family
    @Environment(\.widgetRenderingMode) var mode
    var body: some View {
        let verse = entry.verse
        let style = entry.style
        Group {
            if family == .accessoryInline {
                Text(verse.caption.isEmpty ? verse.shortText : verse.caption)
            } else if family == .accessoryCircular {
                Text(verse.caption.isEmpty ? "“" : verse.caption).font(.system(size: 15, weight: .semibold, design: .rounded)).minimumScaleFactor(0.52).multilineTextAlignment(.center).lineLimit(3)
            } else if family == .systemMedium {
                WideReading(style: style, arabic: verse.shortArabic, text: verse.shortText, reference: verse.caption)
                    .foregroundStyle(mode == .fullColor ? style.ink : Color.primary)
            } else {
                LockReading(entry: entry)
            }
        }.widgetURL(URL(string: "seayat://verse/\(verse.id)"))
    }
}

enum LockStyle: String {
    case minimal, frosted, outline, elegant, arabic, compact
}

private struct LockReading: View {
    let entry: Entry
    var body: some View {
        let data = entry.style.values["lock"] as? [String: Any] ?? [:]
        let style = ReadingStyle(values: data)
        let key = entry.fixedArabic ? "secondary" : "primary"
        let look = LockStyle(rawValue: data[key] as? String ?? "") ?? .minimal
        let ar = entry.verse.quran && (entry.arabic || look == .arabic)
        let compact = look == .compact
        let size: CGFloat = ar ? (compact ? 16 : look == .arabic ? 24 : 20) : (compact ? 11 : 13)
        let shape = RoundedRectangle(cornerRadius: 15, style: .continuous)
        VStack(alignment: style.anchor, spacing: compact ? 0 : 2) {
            Text(ar ? entry.verse.shortArabic : entry.verse.shortText)
                .font(style.font(size, arabic: ar))
                .italic(look == .elegant && !ar)
                .multilineTextAlignment(style.alignment)
                .lineLimit(ar ? 2 : 3).minimumScaleFactor(0.60)
            if !entry.verse.caption.isEmpty {
            HStack(spacing: 4) {
                if look == .elegant { Image(systemName: "sparkle").font(.system(size: 9)) }
                Text(entry.verse.caption)
                    .font(.system(size: compact ? 10 : 11, weight: .semibold))
                    .lineLimit(1).minimumScaleFactor(0.75)
            }.foregroundStyle(.secondary).layoutPriority(1)
            }
        }
        .padding(.horizontal, look == .outline || look == .frosted ? 7 : 1)
        .padding(.vertical, 3)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: Alignment(horizontal: style.anchor, vertical: .center))
        .background { if look == .frosted { shape.fill(Color.primary.opacity(0.20)) } }
        .overlay { if look == .outline { shape.strokeBorder(Color.primary.opacity(0.65), lineWidth: 1) } }
    }
}

struct WidgetSurface: View {
    let entry: Entry
    @Environment(\.widgetFamily) var family
    @ViewBuilder var backdrop: some View {
        if family == .systemMedium {
            if let picture = entry.picture {
                Image(uiImage:picture).resizable().scaledToFill()
            } else { Color(red:0.03,green:0.15,blue:0.21) }
        } else { Color.clear }
    }
    var body: some View {
        if #available(iOS 17, *) {
            VerseView(entry: entry).containerBackground(for: .widget) { backdrop }
        } else {
            VerseView(entry: entry).frame(maxWidth:.infinity,maxHeight:.infinity)
                .padding(family == .systemMedium ? 12 : 0).background { backdrop }
        }
    }
}

@main
enum WidgetLauncher {
    @MainActor static func main() {
        if #available(iOS 17, *) {
            SelaBundle.main()
        } else {
            LegacyBundle.main()
        }
    }
}

@available(iOS 17, *)
struct SelaBundle: WidgetBundle {
    var body: some Widget {
        ConfigurableVerse()
        ConfigurableVerse(fixedArabic: true)
        SelaWidget()
    }
}

struct LegacyBundle: WidgetBundle {
    var body: some Widget {
        SelaWidget()
        SelaWidget(fixedArabic: true)
    }
}

struct SelaWidget: Widget {
    var fixedArabic = false
    var families: [WidgetFamily] {
        if #available(iOS 17, *) { return [.accessoryCircular, .accessoryInline, .systemMedium] }
        return fixedArabic ? [.accessoryRectangular] : [.accessoryRectangular, .accessoryCircular, .accessoryInline, .systemMedium]
    }
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: fixedArabic ? "SeayatArabic" : Shared.kind, provider: Provider(fixedArabic: fixedArabic)) { entry in
            WidgetSurface(entry: entry)
        }
        .configurationDisplayName(fixedArabic ? "Ayat Arab" : "Seayat · Ikuti aplikasi")
        .description("Ketuk untuk membuka bacaan di Seayat.")
        .supportedFamilies(families)
    }
}

@available(iOS 17, *)
extension LockStyle: AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Gaya"
    static let caseDisplayRepresentations: [Self: DisplayRepresentation] = [
        .minimal: "Minimal",
        .frosted: "Frosted",
        .outline: "Outline",
        .elegant: "Elegant",
        .arabic: "Arabic",
        .compact: "Compact",
    ]
}

@available(iOS 17, *)
enum LatinFace: String, AppEnum {
    case georgia, system, palatino, avenir
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Font terjemahan"
    static let caseDisplayRepresentations: [Self: DisplayRepresentation] = [
        .georgia: "Georgia",
        .system: "Sistem",
        .palatino: "Palatino",
        .avenir: "Avenir Next",
    ]
}

@available(iOS 17, *)
enum ArabicFace: String, AppEnum {
    case geeza, damascus, nile
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Font Arab"
    static let caseDisplayRepresentations: [Self: DisplayRepresentation] = [
        .geeza: "Geeza Pro",
        .damascus: "Damascus",
        .nile: "Al Nile",
    ]
}

@available(iOS 17, *)
enum VerseSize: String, AppEnum {
    case small, medium, large
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Ukuran"
    static let caseDisplayRepresentations: [Self: DisplayRepresentation] = [
        .small: "Kecil",
        .medium: "Sedang",
        .large: "Besar",
    ]
}

@available(iOS 17, *)
enum VerseAlignment: String, AppEnum {
    case left, center, right
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Perataan"
    static let caseDisplayRepresentations: [Self: DisplayRepresentation] = [
        .left: "Kiri",
        .center: "Tengah",
        .right: "Kanan",
    ]
}

@available(iOS 17, *)
enum SelaMood: String, AppEnum {
 case auto,sad,anxious,direction,motivation,gratitude,tired,healing,happy
 static let typeDisplayRepresentation: TypeDisplayRepresentation = "Suasana hati"
 static let caseDisplayRepresentations: [Self:DisplayRepresentation] = [.auto:"Otomatis",.sad:"Sedih",.anxious:"Cemas",.direction:"Cari arah",.motivation:"Semangat",.gratitude:"Syukur",.tired:"Lelah",.healing:"Patah hati",.happy:"Bahagia"]
}
@available(iOS 17, *)
enum SelaRate: String, AppEnum {
 case daily,half,six,three
 static let typeDisplayRepresentation: TypeDisplayRepresentation = "Frekuensi"
 static let caseDisplayRepresentations: [Self:DisplayRepresentation] = [.daily:"Harian",.half:"12 jam",.six:"6 jam",.three:"3 jam"]
}
@available(iOS 17, *)
extension CitationMode: AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Rujukan"
    static let caseDisplayRepresentations: [Self: DisplayRepresentation] = [
        .inherit: "Ikuti preferensi", .full: "Lengkap", .compact: "Ringkas", .hidden: "Sembunyikan"
    ]
}
@available(iOS 17, *)
struct VerseConfiguration: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Bacaan Seayat"
    static let description = IntentDescription("Atur rujukan dan tampilan untuk widget ini.")

    @Parameter(title: "Rujukan", default: .inherit) var citation: CitationMode
    @Parameter(title:"Atur bacaan di widget",default:false) var custom: Bool
    @Parameter(title:"Al-Qur’an",default:true) var quran: Bool
    @Parameter(title:"Alkitab",default:false) var bible: Bool
    @Parameter(title:"Umum",default:false) var general: Bool
    @Parameter(title:"Filosofi",default:false) var philosophy: Bool
    @Parameter(title:"Motivasi",default:false) var motivation: Bool
    @Parameter(title:"Suasana hati",default:.auto) var mood: SelaMood
    @Parameter(title:"Frekuensi",default:.daily) var rate: SelaRate
    @Parameter(title:"Bahasa Inggris",default:false) var english: Bool
    @Parameter(title: "Gaya", default: .minimal) var look: LockStyle
    @Parameter(title: "Font terjemahan", default: .system) var latin: LatinFace
    @Parameter(title: "Font Arab", default: .geeza) var script: ArabicFace
    @Parameter(title: "Ukuran", default: .medium) var size: VerseSize
    @Parameter(title: "Perataan", default: .center) var alignment: VerseAlignment
    @Parameter(title: "Tampilkan sumber umum", default: true) var reference: Bool

    // Keep these indices in sync with ReadingStyle in Shared.swift.
    var values: [String: Any] {
        let selected = [quran,bible,general,philosophy,motivation].enumerated().reduce(0) { $0 + ($1.element ? (1 << $1.offset) : 0) }
        let index = SelaMood.allCases.firstIndex(of:mood) ?? 0
        return ["citation":citation.rawValue,"custom":custom,"sources":selected == 0 ? 4 : selected,
         "moods":index==0 ? 0 : 1 << (index-1),"english":english,"hide":!reference,
         "period":[24,12,6,3][SelaRate.allCases.firstIndex(of:rate) ?? 0],
         "primary": look.rawValue, "secondary": look.rawValue,
         "face": LatinFace.allCases.firstIndex(of: latin) ?? 1,
         "script": ArabicFace.allCases.firstIndex(of: script) ?? 0,
         "size": VerseSize.allCases.firstIndex(of: size) ?? 1,
         "align": VerseAlignment.allCases.firstIndex(of: alignment) ?? 1,
         "reference": reference]
    }
}

@available(iOS 17, *)
struct LockProvider: AppIntentTimelineProvider {
    let source: Provider

    func placeholder(in context: Context) -> Entry {
        source.entries(context.family, local: [:])[0]
    }

    func snapshot(for configuration: VerseConfiguration, in context: Context) async -> Entry {
        source.entries(context.family, local: configuration.values)[0]
    }

    func timeline(for configuration: VerseConfiguration, in context: Context) async -> Timeline<Entry> {
        Timeline(entries: source.entries(context.family, local: configuration.values, timeline: true), policy: .atEnd)
    }
}

@available(iOS 17, *)
struct ConfigurableVerse: Widget {
    var fixedArabic = false
    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: fixedArabic ? "SeayatLockArabic" : "SeayatLockDaily",
            intent: VerseConfiguration.self,
            provider: LockProvider(source: Provider(fixedArabic: fixedArabic))
        ) { entry in
            WidgetSurface(entry: entry)
        }
        .configurationDisplayName(fixedArabic ? "Ayat Arab" : "Seayat Hari Ini")
        .description("Ketuk widget saat mengedit Layar Kunci untuk mengatur gaya dan huruf.")
        .supportedFamilies(fixedArabic ? [.accessoryRectangular] : [.accessoryRectangular,.systemMedium])
    }
}

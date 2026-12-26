import PhotosUI
import ImageIO
import SwiftUI
import WidgetKit
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate, PHPickerViewControllerDelegate {
  private var photoReply: FlutterResult?
  private var activeWindow: UIWindow? {
    UIApplication.shared.connectedScenes.compactMap({$0 as? UIWindowScene}).flatMap({$0.windows}).first(where: {$0.isKeyWindow})
  }

  func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
    picker.dismiss(animated:true)
    guard let reply = photoReply else {return}
    photoReply = nil
    guard let result = results.first else {reply(nil);return}
    result.itemProvider.loadFileRepresentation(forTypeIdentifier:"public.image") {url,_ in
      let options: [CFString:Any] = [
        kCGImageSourceCreateThumbnailFromImageAlways:true,
        kCGImageSourceCreateThumbnailWithTransform:true,
        kCGImageSourceThumbnailMaxPixelSize:2160
      ]
      do {
        guard let url,let source = CGImageSourceCreateWithURL(url as CFURL,nil),
              let cg = CGImageSourceCreateThumbnailAtIndex(source,0,options as CFDictionary),
              let data = UIImage(cgImage:cg).jpegData(compressionQuality:0.88) else {
          throw CocoaError(.fileReadCorruptFile)
        }
        try FileManager.default.createDirectory(at:Shared.directory,withIntermediateDirectories:true)
        let name = UUID().uuidString + ".jpg"
        try data.write(to: Shared.directory.appendingPathComponent(name),options:.atomic)
        DispatchQueue.main.async { reply(name) }
      } catch {
        DispatchQueue.main.async { reply(FlutterError(code:"photo",message:"Foto gagal dimuat",details:nil)) }
      }
    }
  }

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let channel = FlutterMethodChannel(name: "id.sela/preferences", binaryMessenger: engineBridge.applicationRegistrar.messenger())
    channel.setMethodCallHandler { [weak self] call, reply in
      guard let self else {reply(FlutterMethodNotImplemented);return}
      let defaults = UserDefaults.standard
      let shared = Shared.store
      switch call.method {
      case "openTanzil":
        UIApplication.shared.open(URL(string:"https://tanzil.net/")!,options:[:]) { ok in reply(ok) }
      case "photo":
        guard self.photoReply == nil, let root = self.activeWindow?.rootViewController,root.presentedViewController == nil else {
          reply(FlutterError(code:"busy",message:"Galeri belum tersedia",details:nil));return
        }
        var config = PHPickerConfiguration()
        config.selectionLimit = 1
        config.filter = .images
        let picker = PHPickerViewController(configuration:config)
        self.photoReply = reply
        picker.delegate = self
        picker.modalPresentationStyle = .fullScreen
        root.present(picker,animated:true)
      case "presets":
        guard let saved = call.arguments as? [[String:Any]] else {reply(FlutterMethodNotImplemented);return}
        defaults.set(saved,forKey:"presets")
        reply(nil)
      case "feed":
        guard let values = call.arguments as? [String:Any] else { reply(FlutterMethodNotImplemented);return }
        defaults.set(values,forKey:"feed")
        if WidgetBridge.publish(from: defaults, to: shared) {
            WidgetCenter.shared.reloadAllTimelines()
        }
        reply(nil)
      case "widgetStatus":
        reply(WidgetBridge.status(shared))
      case "read":
        // Recover existing preferences after an upgrade or a new signing team.
        let changed = WidgetBridge.publish(from: defaults, to: shared)
        if changed || defaults.integer(forKey:"dailyCatalog") != 104 {
            WidgetCenter.shared.reloadAllTimelines()
            defaults.set(104,forKey:"dailyCatalog")
        }
        let presets = defaults.array(forKey:"presets") as? [[String:Any]] ?? []
        let styles = presets + [defaults.dictionary(forKey:"style") ?? [:]]
        let retained = Set(styles.compactMap { ReadingStyle(values:$0).photo })
        if let files = try? FileManager.default.contentsOfDirectory(at:Shared.directory,includingPropertiesForKeys:nil) {
            for file in files where file.pathExtension == "jpg" && !retained.contains(file.lastPathComponent) {
                try? FileManager.default.removeItem(at:file)
            }
        }
        let needsImage = Shared.widgetImage.map { !FileManager.default.fileExists(atPath:$0.path) } ?? false
        reply(["feed":defaults.dictionary(forKey:"feed") as Any? ?? NSNull(),"needsImage":needsImage,"directory":Shared.directory.path,"presets":presets,"saved": defaults.stringArray(forKey: "saved") ?? [],
               "style": defaults.dictionary(forKey:"style") ?? [:],
               "linked": shared != nil,
               "arabic": defaults.object(forKey: Shared.language) as? Bool ?? shared?.bool(forKey: Shared.language) ?? false])
      case "save":
        guard let ids = call.arguments as? [String] else { reply(FlutterMethodNotImplemented); return }
        defaults.set(ids, forKey: "saved")
        reply(nil)
      case "style":
        guard let values = call.arguments as? [String: Any], let arabic = values["arabic"] as? Bool else { reply(FlutterMethodNotImplemented); return }
        let style = ReadingStyle(values:values)
        guard let original = style.backdrop else {
            reply(FlutterError(code:"missing",message:"Foto tidak ditemukan",details:nil));return
        }
        if shared != nil, let target = Shared.widgetImage {
            DispatchQueue.global(qos:.userInitiated).async {
                do {
                    guard let data = style.render(original,wide:true).jpegData(compressionQuality:0.90) else { throw CocoaError(.fileWriteUnknown) }
                    try data.write(to:target, options:.atomic)
                    DispatchQueue.main.async {
                        Self.commit(values, arabic:arabic)
                        reply(nil)
                    }
                } catch {
                    DispatchQueue.main.async {reply(FlutterError(code:"widget",message:"Gagal menyimpan gambar",details:nil))}
                }
            }
        } else {Self.commit(values,arabic:arabic);reply(nil)}
      case "export":
        guard let values = call.arguments as? [String:Any],
              let window = self.activeWindow,
              let root = window.rootViewController, root.presentedViewController == nil
        else { reply(FlutterError(code:"window",message:"Tampilan tidak tersedia", details:nil));return }
        let style = ReadingStyle(values:values)
        let height = 400 * max(window.bounds.height,window.bounds.width) / min(window.bounds.height,window.bounds.width)
        guard let source = style.backdrop else {reply(FlutterError(code:"photo",message:"Foto tidak ditemukan",details:nil)); return}
        let background = style.render(source,wide:false)
        let position = CGFloat(min(0.75,max(0.32,values["position"] as? Double ?? 0.5)))
        let poster = ZStack {
            Image(uiImage:background).resizable().scaledToFill().frame(width:400,height:height).clipped()
            if values["plain"] as? Bool != true {
                WideReading(style:style,arabic:values["arabicText"] as? String ?? "",text:values["text"] as? String ?? "",reference:values["reference"] as? String ?? "",poster:true)
                    .foregroundStyle(style.ink).padding(.horizontal,24).frame(width:400,height:height*0.30).offset(y:height*(position-0.5))
            }
        }.frame(width:400,height:height)
        let renderer = ImageRenderer(content:poster)
        renderer.scale = 3
        guard let image = renderer.uiImage else {reply(FlutterError(code:"image",message:"Gagal membuat gambar",details:nil));return}
        let sheet = UIActivityViewController(activityItems:[image],applicationActivities:nil)
        sheet.popoverPresentationController?.sourceView = root.view
        sheet.popoverPresentationController?.sourceRect = CGRect(x:window.bounds.midX,y:window.bounds.midY,width:1,height:1)
        root.present(sheet,animated:true)
        reply(nil)
      default: reply(FlutterMethodNotImplemented)
      }
    }
  }
  private static func commit(_ values:[String:Any],arabic:Bool) {
        let store = UserDefaults.standard
        store.set(values, forKey: "style")
        store.set(arabic, forKey: Shared.language)
        WidgetBridge.publish(from: store, to: Shared.store)
        WidgetCenter.shared.reloadAllTimelines()
  }
}

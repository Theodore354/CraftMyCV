import Flutter
import PDFKit
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var pdfImportBusy = false

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "CraftCvPdfImport") else {
      return
    }
    FlutterMethodChannel(
      name: "craftmycv/cv_import", binaryMessenger: registrar.messenger()
    ).setMethodCallHandler { [weak self] call, result in
      guard call.method == "readPdf" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard let self,
            let path = (call.arguments as? [String: Any])?["path"] as? String,
            !path.isEmpty, !self.pdfImportBusy else {
        result(Self.importError("document_unreadable"))
        return
      }
      self.pdfImportBusy = true
      DispatchQueue.global(qos: .userInitiated).async {
        let response = Self.readPdf(path)
        DispatchQueue.main.async {
          self.pdfImportBusy = false
          result(response)
        }
      }
    }
  }

  private static func importError(_ code: String) -> FlutterError {
    FlutterError(code: code, message: nil, details: nil)
  }

  private static func readPdf(_ path: String) -> Any {
    let url = URL(fileURLWithPath: path)
    guard let values = try? url.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey]),
          values.isRegularFile == true, let size = values.fileSize, size > 0 else {
      return importError("document_unreadable")
    }
    guard size <= 12 * 1024 * 1024 else { return importError("document_too_long") }
    guard let document = PDFDocument(url: url) else { return importError("document_unreadable") }
    guard !document.isLocked, document.allowsCopying else { return importError("document_locked") }
    guard document.pageCount <= 20 else { return importError("document_too_long") }

    var parts: [String] = []
    var length = 0
    for index in 0..<document.pageCount {
      guard let page = document.page(at: index) else { return importError("document_unreadable") }
      guard let text = page.string?.trimmingCharacters(in: .whitespacesAndNewlines),
            !text.isEmpty else { continue }
      length += text.utf16.count + (parts.isEmpty ? 0 : 2)
      guard length <= 32000 else { return importError("document_too_long") }
      parts.append(text)
    }
    return parts.isEmpty ? importError("document_empty") as Any : parts.joined(separator: "\n\n")
  }
}

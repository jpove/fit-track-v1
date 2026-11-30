import UIKit
import WebKit

@MainActor
final class WorkoutController: UIViewController, WKNavigationDelegate, WKUIDelegate {
    private let timer: RestTimer
    private var workoutPending = false
    private var pageReady = false
    private var webView: WKWebView!
    private let page = Bundle.main.url(forResource: "index", withExtension: "html")

    init(timer: RestTimer) {
        self.timer = timer
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("Use init(timer:)") }

    override func viewDidLoad() {
        super.viewDidLoad()
        let configuration = WKWebViewConfiguration()
        configuration.userContentController.addScriptMessageHandler(Bridge(self), contentWorld: .page, name: "deadset")
        webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = self
        webView.uiDelegate = self
        view.backgroundColor = UIColor(red: 0.06, green: 0.08, blue: 0.07, alpha: 1)
        webView.isOpaque = false
        webView.backgroundColor = view.backgroundColor
        webView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(webView)
        let safe = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            webView.leadingAnchor.constraint(equalTo: safe.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: safe.trailingAnchor),
            webView.topAnchor.constraint(equalTo: safe.topAnchor),
            webView.bottomAnchor.constraint(equalTo: safe.bottomAnchor)
        ])
        if let page { webView.loadFileURL(page, allowingReadAccessTo: page) }
    }

    func openWorkout() {
        workoutPending = true
        if pageReady {
            workoutPending = false
            webView.evaluateJavaScript("location.hash = 'train'") { _, _ in }
        }
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        pageReady = true
        if workoutPending { openWorkout() }
    }

    private func isWorkout(_ url: URL?) -> Bool {
        guard let url, let page, url.isFileURL else { return false }
        return url.standardizedFileURL.path == page.standardizedFileURL.path
    }

    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        decisionHandler(isWorkout(navigationAction.request.url) ? .allow : .cancel)
    }

    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
        guard frame.isMainFrame, presentedViewController == nil else { completionHandler(false); return }
        let alert = UIAlertController(title: "deadset", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in completionHandler(false) })
        alert.addAction(UIAlertAction(title: "Continue", style: .default) { _ in completionHandler(true) })
        present(alert, animated: true)
    }

    private func exportBackup(_ json: String) throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appendingPathComponent("deadset-backup.json")
        try json.write(to: url, atomically: true, encoding: .utf8)
        let share = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        share.popoverPresentationController?.sourceView = view
        share.popoverPresentationController?.sourceRect = CGRect(x: view.bounds.midX, y: view.bounds.midY, width: 1, height: 1)
        share.completionWithItemsHandler = { _, _, _, _ in try? FileManager.default.removeItem(at: folder) }
        present(share, animated: true)
    }

    @MainActor
    private final class Bridge: NSObject, WKScriptMessageHandlerWithReply {
        private weak var owner: WorkoutController?
        init(_ owner: WorkoutController) { self.owner = owner }

        func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage,
                                   replyHandler: @escaping (Any?, String?) -> Void) {
            guard let owner, message.frameInfo.isMainFrame, owner.isWorkout(message.frameInfo.request.url),
                  let body = message.body as? [String: Any], let action = body["action"] as? String
            else { replyHandler(nil, "Invalid workout request"); return }
            let timer = owner.timer
            switch action {
            case "start":
                guard let seconds = body["seconds"] as? Int, [60, 90, 120].contains(seconds) else {
                    replyHandler(nil, "Unsupported duration"); return
                }
                timer.enqueue {
                    let result = await timer.start(seconds: seconds)
                    replyHandler(["end": result.end.timeIntervalSince1970 * 1000, "live": result.live], nil)
                }
            case "stop":
                timer.enqueue { await timer.stop(); replyHandler(true, nil) }
            case "current":
                timer.enqueue { replyHandler((timer.end?.timeIntervalSince1970 ?? 0) * 1000, nil) }
            case "export":
                guard let json = body["json"] as? String, owner.presentedViewController == nil else {
                    replyHandler(nil, "Backup is unavailable"); return
                }
                do { try owner.exportBackup(json); replyHandler(true, nil) }
                catch { replyHandler(nil, "Could not share the backup") }
            default:
                replyHandler(nil, "Unknown workout action")
            }
        }
    }
}

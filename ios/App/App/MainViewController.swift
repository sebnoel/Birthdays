import UIKit
import WebKit
import Capacitor
import WidgetKit

class MainViewController: CAPBridgeViewController, WKScriptMessageHandler {
    private var handlerAttached = false
    private var pollTimer: Timer?
    private var backgroundObserver: NSObjectProtocol?
    private var hasSyncedOnce = false

    override func viewDidLoad() {
        super.viewDidLoad()
        // Write a test value to App Group UserDefaults immediately — no JS dependency
        let suite = "group.com.sebnoel.birthdays"
        let ud = UserDefaults(suiteName: suite)
        ud?.set("viewDidLoad_\(Date().timeIntervalSince1970)", forKey: "appLaunchMarker")
        ud?.synchronize()
    }

    override open func capacitorDidLoad() {
        bridge?.registerPluginInstance(WidgetBridgePlugin())
        attachHandler()
        startSyncPoll()

        // Sync when app goes to background
        backgroundObserver = NotificationCenter.default.addObserver(
            forName: UIApplication.willResignActiveNotification,
            object: nil, queue: .main
        ) { [weak self] _ in
            self?.forceWidgetSync()
        }

        // Also sync when app comes back to foreground (user may have added widget)
        NotificationCenter.default.addObserver(
            forName: UIApplication.didBecomeActiveNotification,
            object: nil, queue: .main
        ) { [weak self] _ in
            self?.forceWidgetSync()
            // Restart poll in case data has changed
            if self?.hasSyncedOnce == true {
                self?.forceWidgetSync()
            } else {
                self?.startSyncPoll()
            }
        }
    }

    deinit {
        if let obs = backgroundObserver {
            NotificationCenter.default.removeObserver(obs)
        }
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        attachHandler()
        if !hasSyncedOnce {
            startSyncPoll()
        }
    }

    private func attachHandler() {
        guard !handlerAttached, let ucc = webView?.configuration.userContentController else { return }
        ucc.add(self, name: "widgetSync")
        handlerAttached = true
    }

    /// Force a one-shot widget sync by evaluating JS and saving the result
    private func forceWidgetSync() {
        let js = """
        (function() {
            if (typeof buildWidgetRows === 'function' && typeof allBirthdays !== 'undefined' && allBirthdays.length > 0) {
                return JSON.stringify({
                    rows: buildWidgetRows(),
                    updatedAt: new Date().toTimeString().slice(0, 8),
                    theme: document.getElementById('widgetTheme')?.value || 'yellow'
                });
            }
            return '';
        })();
        """
        webView?.evaluateJavaScript(js) { [weak self] res, _ in
            if let json = res as? String, json.hasPrefix("{") {
                self?.hasSyncedOnce = true
                MainViewController.saveToSharedContainer(json)
            }
        }
    }

    /// Poll every second until we get valid data — NO LIMIT on first launch
    private func startSyncPoll() {
        pollTimer?.invalidate()
        pollTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] timer in
            guard let self = self else { timer.invalidate(); return }
            self.attachHandler()
            let js = """
            (function() {
                if (typeof buildWidgetRows === 'function' && typeof allBirthdays !== 'undefined' && allBirthdays.length > 0) {
                    return JSON.stringify({
                        rows: buildWidgetRows(),
                        updatedAt: new Date().toTimeString().slice(0, 8),
                        theme: document.getElementById('widgetTheme')?.value || 'yellow'
                    });
                }
                return '';
            })();
            """
            self.webView?.evaluateJavaScript(js) { res, _ in
                if let json = res as? String, json.hasPrefix("{") {
                    self.hasSyncedOnce = true
                    MainViewController.saveToSharedContainer(json)
                    timer.invalidate()
                }
            }
        }
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.name == "widgetSync" else { return }
        var rawJson = ""
        if let dict = message.body as? [String: Any], let p = dict["payload"] as? String {
            rawJson = p
        } else if let s = message.body as? String {
            rawJson = s
        }
        guard !rawJson.isEmpty, !rawJson.contains("\"rows\":[]") else { return }
        hasSyncedOnce = true
        MainViewController.saveToSharedContainer(rawJson)
    }

    /// Write widget data synchronously to both UserDefaults and file
    static func saveToSharedContainer(_ json: String) {
        let suite = "group.com.sebnoel.birthdays"
        guard let data = json.data(using: .utf8) else { return }

        // 1) UserDefaults — synchronous
        if let defaults = UserDefaults(suiteName: suite) {
            defaults.set(json, forKey: "widgetData")
            defaults.synchronize()
        }

        // 2) File — synchronous
        if let containerURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: suite) {
            let fileURL = containerURL.appendingPathComponent("widgetData.json")
            try? data.write(to: fileURL, options: [.atomic, .noFileProtection])

            // DEBUG: also write a marker file so the widget can confirm the app wrote here
            let markerURL = containerURL.appendingPathComponent("appWrote.txt")
            let path = containerURL.path
            try? "saved_at_\(Date())_path:\(path)".write(to: markerURL, atomically: true, encoding: .utf8)
        }

        // 3) Force widget reload
        if #available(iOS 14.0, *) {
            WidgetCenter.shared.reloadTimelines(ofKind: "BirthdayWidget")
            WidgetCenter.shared.reloadAllTimelines()
        }
    }
}

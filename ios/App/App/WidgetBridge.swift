import Foundation
import Capacitor
import WidgetKit

@objc(WidgetBridgePlugin)
public class WidgetBridgePlugin: CAPPlugin, CAPBridgedPlugin {
    public let identifier = "WidgetBridgePlugin"
    public let jsName = "WidgetBridge"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "saveWidgetData", returnType: CAPPluginReturnPromise)
    ]

    @objc func saveWidgetData(_ call: CAPPluginCall) {
        let json = call.getString("json") ?? "{}"
        if let defaults = UserDefaults(suiteName: "group.com.sebnoel.birthdays") {
            defaults.set(json, forKey: "widgetData")
            defaults.synchronize()
        }
        if #available(iOS 14.0, *) {
            WidgetCenter.shared.reloadAllTimelines()
        }
        call.resolve()
    }
}

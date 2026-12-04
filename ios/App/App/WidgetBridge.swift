import Foundation
import Capacitor

@objc(WidgetBridgePlugin)
public class WidgetBridgePlugin: CAPPlugin, CAPBridgedPlugin {
    public let identifier = "WidgetBridgePlugin"
    public let jsName = "WidgetBridge"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "saveWidgetData", returnType: CAPPluginReturnPromise)
    ]

    @objc func saveWidgetData(_ call: CAPPluginCall) {
        let json = call.getString("json") ?? "{}"
        if !json.isEmpty && !json.contains("\"rows\":[]") {
            MainViewController.saveToSharedContainer(json)
        }
        call.resolve()
    }
}

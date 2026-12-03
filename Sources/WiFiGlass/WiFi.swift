import Foundation
import CoreWLAN
import CoreLocation

struct WiFiInfo: Equatable {
    var interfaceName = "en0"
    var powerOn = false
    var connected = false
    var ssid: String?
    var bssid: String?
    var rssi = 0
    var noise = 0
    var txRate = 0.0
    var channel = 0
    var band = ""
    var width = ""
    var phy = ""
    var security = ""

    static func read() -> WiFiInfo {
        var w = WiFiInfo()
        guard let i = CWWiFiClient.shared().interface() else { return w }
        w.interfaceName = i.interfaceName ?? "en0"
        w.powerOn = i.powerOn()
        w.ssid = i.ssid()
        w.bssid = i.bssid()
        w.rssi = i.rssiValue()
        w.noise = i.noiseMeasurement()
        w.txRate = i.transmitRate()
        w.connected = w.powerOn && w.rssi != 0
        if let ch = i.wlanChannel() {
            w.channel = ch.channelNumber
            switch ch.channelBand {
            case .band2GHz: w.band = "2.4 GHz"
            case .band5GHz: w.band = "5 GHz"
            case .band6GHz: w.band = "6 GHz"
            default: w.band = ""
            }
            switch ch.channelWidth {
            case .width20MHz: w.width = "20 MHz"
            case .width40MHz: w.width = "40 MHz"
            case .width80MHz: w.width = "80 MHz"
            case .width160MHz: w.width = "160 MHz"
            default: w.width = ""
            }
        }
        switch i.activePHYMode().rawValue {
        case 1: w.phy = "802.11a"
        case 2: w.phy = "802.11b"
        case 3: w.phy = "802.11g"
        case 4: w.phy = "Wi-Fi 4"
        case 5: w.phy = "Wi-Fi 5"
        case 6: w.phy = w.band == "6 GHz" ? "Wi-Fi 6E" : "Wi-Fi 6"
        case 7: w.phy = "Wi-Fi 7"
        default: w.phy = ""
        }
        switch i.security() {
        case .none: w.security = "Open"
        case .WEP, .dynamicWEP: w.security = "WEP"
        case .wpaPersonal, .wpaPersonalMixed: w.security = "WPA"
        case .wpa2Personal, .personal: w.security = "WPA2"
        case .wpa3Personal: w.security = "WPA3"
        case .wpa3Transition: w.security = "WPA2/3"
        case .wpaEnterprise, .wpaEnterpriseMixed, .wpa2Enterprise, .enterprise: w.security = "Enterprise"
        case .wpa3Enterprise: w.security = "WPA3 Ent."
        case .OWE, .oweTransition: w.security = "Enhanced Open"
        default: w.security = "Secured"
        }
        return w
    }
}

/// macOS only reveals the Wi-Fi name to apps that have Location permission.
final class LocationGate: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    var onChange: ((Bool) -> Void)?

    override init() {
        super.init()
        manager.delegate = self
    }

    var authorized: Bool {
        let raw = manager.authorizationStatus.rawValue
        return raw == 3 || raw == 4 // authorizedAlways / authorizedWhenInUse
    }

    var undetermined: Bool { manager.authorizationStatus == .notDetermined }

    func request() {
        if undetermined { manager.requestWhenInUseAuthorization() }
    }

    func locationManagerDidChangeAuthorization(_ m: CLLocationManager) {
        onChange?(authorized)
    }
}

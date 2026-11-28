import Foundation
import CoreTelephony

/// 「关于本机」里每一行的取值入口。
/// 原始二进制里 `AboutInfo` 是 enum（`11SettingsApp9AboutInfoO`），全部成员都是静态取值器，
/// 这里按同样形态还原：真值优先，取不到才用 `StableValue` 造一个稳定的假值。
enum AboutInfo {
    /// 用户改过的值统一存在这个前缀下（二进制里的字面量就是 `about.gen.*`）
    static let genPrefix = "about.gen."

    private static func override(_ suffix: String) -> String? {
        guard let value = UserDefaults.standard.string(forKey: genPrefix + suffix), !value.isEmpty else { return nil }
        return value
    }

    // MARK: - 容量

    static func capacity() -> String {
        let url = URL(fileURLWithPath: NSHomeDirectory())
        if let values = try? url.resourceValues(forKeys: [.volumeTotalCapacityKey]),
           let total = values.volumeTotalCapacity {
            return DeviceInfo.storage(Int64(total))
        }
        return DeviceInfo.storage(128_000_000_000)
    }

    // MARK: - 设备标识

    static func modelNumber() -> String {
        override("modelNumber") ?? ("M" + StableValue.alnum(4) + "CH/A")
    }

    static func serialNumber() -> String {
        override("serial") ?? StableValue.alnum(10)
    }

    static func wifiAddress() -> String {
        override("wifi") ?? StableValue.mac(MGestalt.answer("WiFiAddress", ""))
    }

    static func bluetoothAddress() -> String {
        override("bluetooth") ?? StableValue.normalizedMAC()
    }

    // MARK: - 蜂窝

    static func imei() -> String {
        override("imei") ?? fallbackIMEI(MGestalt.answer("InternationalMobileEquipmentIdentity", ""))
    }

    static func imei2() -> String {
        override("imei2") ?? fallbackIMEI(MGestalt.answer("InternationalMobileEquipmentIdentity2", ""))
    }

    static func groupedIMEI() -> String {
        let raw = imei().replacingOccurrences(of: " ", with: "")
        guard raw.count == 15 else { return raw }
        let parts = [raw.prefix(2), raw.dropFirst(2).prefix(6), raw.dropFirst(8).prefix(6), raw.suffix(1)]
        return parts.map(String.init).joined(separator: " ")
    }

    static func iccid() -> String {
        let value = MGestalt.answer("IntegratedCircuitCardIdentifier", "")
        return override("iccid") ?? (value.isEmpty ? StableValue.digits(19) : value)
    }

    static func iccid2() -> String {
        let value = MGestalt.answer("IntegratedCircuitCardIdentifier2", "")
        return override("iccid2") ?? (value.isEmpty ? StableValue.digits(20) : value)
    }

    static func seid() -> String {
        let value = MGestalt.answer("SecureElementIdentifier", "")
        return value.isEmpty ? StableValue.hex(32) : value
    }

    static func carrierVersion() -> String {
        override("carrierVersion")
            ?? firstNonEmpty(MGestalt.answer("CarrierBundleVersion", ""), "58.0")
    }

    static func modemFirmware() -> String {
        let value = firstNonEmpty(
            MGestalt.answer("BasebandFirmwareVersion", ""),
            MGestalt.answer("ModemFirmwareVersion", "")
        )
        return value.isEmpty ? "1.00.00" : value
    }

    static func carriers() -> [String] {
        let info = CTTelephonyNetworkInfo()
        let providers = info.serviceSubscriberCellularProviders ?? [:]
        let names = providers.values.compactMap { $0.carrierName }.filter { !$0.isEmpty }
        return names.isEmpty ? ["中国移动"] : names
    }

    static func applicationsCount() -> String {
        override("applications") ?? StableValue.digits(3)
    }

    // MARK: - 保修

    /// 保修到期日：激活状态给“今天 + 1 年”，否则给空串（界面显示“已过期”）。
    static func warrantyDate(active: Bool) -> String {
        if let manual = UserDefaults.standard.string(forKey: "about.warrantyDateManual"), !manual.isEmpty {
            return manual
        }
        guard active else { return "" }
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy/MM/dd"
        formatter.locale = Locale(identifier: "zh_CN")
        let date = Calendar(identifier: .gregorian).date(byAdding: .year, value: 1, to: Date()) ?? Date()
        return formatter.string(from: date)
    }

    // MARK: - helpers

    private static func firstNonEmpty(_ values: String...) -> String {
        values.first { !$0.isEmpty } ?? ""
    }

    private static func fallbackIMEI(_ raw: String) -> String {
        let digits = raw.filter(\.isNumber)
        return digits.count == 15 ? digits : StableValue.luhn()
    }
}
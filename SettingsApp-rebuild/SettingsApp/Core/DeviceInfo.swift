import Foundation

/// 机型表：从二进制 `__cstring` 里逐条取出的营销名（顺序即原包里的顺序）。
enum DeviceInfo {
    /// 机型标识 → 营销名
    static let names: [String: String] = [
        // iPhone
        "iPhone12,3": "iPhone 11 Pro Max",
        "iPhone12,8": "iPhone SE (第 2 代)",
        "iPhone13,3": "iPhone 12 Pro Max",
        "iPhone14,3": "iPhone 13 Pro Max",
        "iPhone14,6": "iPhone SE (第 3 代)",
        "iPhone15,3": "iPhone 14 Pro Max",
        "iPhone16,1": "iPhone 15 Pro Max",
        "iPhone17,2": "iPhone 16 Pro Max",
        "iPhone18,2": "iPhone 17 Pro Max",
        // iPad
        "iPad12,1": "iPad (第 9 代)",
        "iPad13,2": "iPad Air (第 4 代)",
        "iPad14,3": "iPad Pro 11 英寸 (第 3 代)",
        "iPad14,4": "iPad Pro 12.9 英寸 (第 5 代)",
        "iPad14,10": "iPad Air (第 5 代)",
        "iPad13,18": "iPad (第 10 代)",
        "iPad14,1": "iPad mini (第 6 代)",
        "iPad14,5": "iPad Pro 11 英寸 (第 4 代)",
        "iPad14,6": "iPad Pro 12.9 英寸 (第 6 代)",
        "iPad14,8": "iPad Air 11 英寸 (M2)",
        "iPad14,11": "iPad Air 13 英寸 (M2)",
        "iPad16,1": "iPad mini (A17 Pro)",
        "iPad16,3": "iPad Pro 11 英寸 (M4)",
        "iPad16,5": "iPad Pro 13 英寸 (M4)"
    ]

    /// 优先用系统给的营销名（MGCopyAnswer 的 ArtworkDeviceProductDescription），
    /// 取不到再回落到机型表。
    static func marketingName() -> String {
        let gestalt = MGestalt.answer("ArtworkDeviceProductDescription", "")
        if !gestalt.isEmpty { return gestalt }

        var systemInfo = utsname()
        uname(&systemInfo)
        let identifier = withUnsafeBytes(of: &systemInfo.machine) { raw in
            String(decoding: raw.prefix { $0 != 0 }, as: UTF8.self)
        }
        return names[identifier] ?? "iPhone"
    }

    /// 字节数 → “256 GB” 这种容量字符串（原始包里按 1000 进制换算）。
    static func storage(_ bytes: Int64) -> String {
        let units = ["B", "KB", "MB", "GB", "TB"]
        var value = Double(bytes)
        var index = 0
        while value >= 1000, index < units.count - 1 {
            value /= 1000
            index += 1
        }
        let rounded = value.rounded()
        if index >= 3 {
            return String(format: "%.0f %@", rounded, units[index])
        }
        return String(format: "%.1f %@", value, units[index])
    }
}
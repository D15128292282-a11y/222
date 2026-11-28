import Foundation

/// 确定性伪值生成器。
/// “Stable” 的含义：同一台设备、同一系统版本，每次算出来的值完全一致，
/// 所以序列号、MAC、IMEI 看起来像出厂值而不是每次启动都变。
enum StableValue {
    private static let hexAlphabet = Array("0123456789ABCDEF")
    private static let alnumAlphabet = Array("0123456789ABCDEFGHJKLMNPQRSTUVWXYZ")

    /// 种子 = 机型 + 系统版本 + 一个固定盐（原始包里用两段字母表 + 固定前缀的写法做同样的事）
    private static var seed: UInt64 {
        let material = DeviceInfo.marketingName() + ProcessInfo.processInfo.operatingSystemVersionString
        var hash: UInt64 = 0xcbf2_9ce4_8422_2325
        for byte in material.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 0x0000_0100_0000_01b3
        }
        return hash
    }

    private struct Generator {
        var state: UInt64
        mutating func next() -> UInt64 {
            state ^= state << 13
            state ^= state >> 7
            state ^= state << 17
            return state
        }
    }

    private static func make(_ count: Int, from alphabet: [Character]) -> String {
        var gen = Generator(state: seed | 1)
        var out = ""
        for _ in 0..<count {
            out.append(alphabet[Int(gen.next() % UInt64(alphabet.count))])
        }
        return out
    }

    static func digits(_ count: Int) -> String {
        make(count, from: Array("0123456789"))
    }

    static func alnum(_ count: Int) -> String {
        make(count, from: alnumAlphabet)
    }

    static func hex(_ count: Int) -> String {
        make(count, from: hexAlphabet)
    }

    /// 15 位 IMEI：前 14 位随机，第 15 位用 Luhn 校验位补齐，让它“过得了校验”。
    static func luhn() -> String {
        let body = digits(14)
        var sum = 0
        for (index, character) in body.enumerated() {
            guard let digit = character.wholeNumberValue else { continue }
            if index % 2 == 1 {
                let doubled = digit * 2
                sum += doubled > 9 ? doubled - 9 : doubled
            } else {
                sum += digit
            }
        }
        let check = (10 - sum % 10) % 10
        return body + String(check)
    }

    /// 归一化 MAC：全零 / 格式不对时用种子生成，格式统一成 `xx:xx:xx:xx:xx:xx`。
    static func mac(_ raw: String) -> String {
        let cleaned = String(raw.uppercased().filter { $0.isHexDigit })
        let isPlaceholder = cleaned.count != 12
            || cleaned.allSatisfy { $0 == "0" }
            || cleaned == "020000000000"
        let source = isPlaceholder ? hex(12) : cleaned
        return group(source, size: 2, separator: ":")
    }

    /// 把字符串按固定宽度分组，例如 `AABBCCDDEEFF` → `AA:BB:CC:DD:EE:FF`。
    private static func group(_ text: String, size: Int, separator: String) -> String {
        var parts: [String] = []
        var index = text.startIndex
        while index < text.endIndex {
            let next = text.index(index, offsetBy: size, limitedBy: text.endIndex) ?? text.endIndex
            parts.append(String(text[index..<next]))
            index = next
        }
        return parts.joined(separator: separator)
    }

    /// 读取真实蓝牙地址并归一化（原始包里的 normalizedMAC()）。
    static func normalizedMAC() -> String {
        mac(MGestalt.answer("BluetoothAddress", "00:00:00:00:00:00"))
    }
}
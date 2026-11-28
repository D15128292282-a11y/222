import Foundation

/// 对 `/usr/lib/libMobileGestalt.dylib` 的 `MGCopyAnswer` 做动态绑定。
/// 原包二进制里的字符串可直接对上：`libMobileGestalt.dylib` / `MGCopyAnswer`。
/// 注意：这是私有 API，App Store 审核必拒，只能自签侧载。
enum MGestalt {
    private typealias AnswerFn = @convention(c) (CFString) -> Unmanaged<CFString>?

    private static let handle: UnsafeMutableRawPointer? = dlopen("/usr/lib/libMobileGestalt.dylib", RTLD_LAZY)

    private static let answerFn: AnswerFn? = {
        guard let handle, let symbol = dlsym(handle, "MGCopyAnswer") else { return nil }
        return unsafeBitCast(symbol, to: AnswerFn.self)
    }()

    /// 取底层真值；取不到时返回 fallback，保证界面永远不会出现 nil。
    static func answer(_ key: String, _ fallback: String = "") -> String {
        guard let answerFn, let raw = answerFn(key as CFString) else { return fallback }
        let value = raw.takeRetainedValue() as String
        return value.isEmpty ? fallback : value
    }
}
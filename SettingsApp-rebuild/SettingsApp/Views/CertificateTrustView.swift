import SwiftUI

/// 仿「设置 → 通用 → 关于本机 → 证书信任设置」页。
/// 二进制字段：`_trustG3`、`_trustG2`；证书名来自 `__cstring`：
/// `Apple Root CA - G3` / `Apple Root CA - G2` / 标题 `证书信任设置`。
struct CertificateTrustView: View {
    @State private var trustG3 = UserDefaults.standard.object(forKey: "trust.g3") as? Bool ?? true
    @State private var trustG2 = UserDefaults.standard.object(forKey: "trust.g2") as? Bool ?? true

    var body: some View {
        List {
            Section {
                Toggle("Apple Root CA - G3", isOn: $trustG3)
            } footer: {
                Text("完全信任此根证书。")
                    .font(.footnote)
            }

            Section {
                Toggle("Apple Root CA - G2", isOn: $trustG2)
            } footer: {
                Text("完全信任此根证书。")
                    .font(.footnote)
            }

            Section {
                Text("此页面仅做界面演示，开关不会改变系统的证书校验行为。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("证书信任设置")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: trustG3) { _, newValue in
            UserDefaults.standard.set(newValue, forKey: "trust.g3")
        }
        .onChange(of: trustG2) { _, newValue in
            UserDefaults.standard.set(newValue, forKey: "trust.g2")
        }
    }
}
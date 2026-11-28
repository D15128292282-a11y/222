import SwiftUI

/// 仿「设置 → 通用 → 关于本机 → 保修」页。
/// 二进制字段：`_active`、`_dateText`、`_editing`、`_draft`。
struct WarrantyView: View {
    @State private var active: Bool =
        UserDefaults.standard.object(forKey: "about.warrantyActive") as? Bool ?? true
    @State private var dateText: String = UserDefaults.standard.string(forKey: "about.warrantyDateManual") ?? ""
    @State private var editing = false
    @State private var draft = Date()

    var body: some View {
        List {
            Section {
                Toggle("保修有效期", isOn: $active)
            }

            Section {
                if dateText.isEmpty {
                    Text("已过期")
                        .foregroundStyle(.secondary)
                } else {
                    HStack {
                        Text("到期日期")
                        Spacer()
                        Text(dateText)
                            .foregroundStyle(.secondary)
                    }
                }
            } footer: {
                Text("仅本地展示，不会同步到 Apple 服务器。")
                    .font(.footnote)
            }

            Section {
                Button("修改到期日期") {
                    editing = true
                }
            }
        }
        .navigationTitle("保修")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $editing) {
            NavigationStack {
                DatePicker("到期日期", selection: $draft, displayedComponents: .date)
                    .datePickerStyle(.graphical)
                    .padding()
                    .navigationTitle("修改到期日期")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .topBarLeading) {
                            Button("取消") { editing = false }
                        }
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("完成") {
                                dateText = Self.formatter.string(from: draft)
                                UserDefaults.standard.set(dateText, forKey: "about.warrantyDateManual")
                                editing = false
                            }
                            .fontWeight(.semibold)
                        }
                    }
            }
            .presentationDetents([.medium, .large])
        }
        .onAppear {
            if dateText.isEmpty {
                dateText = AboutInfo.warrantyDate(active: active)
                UserDefaults.standard.set(dateText, forKey: "about.warrantyDateManual")
            }
        }
        .onChange(of: active) { _, newValue in
            UserDefaults.standard.set(newValue, forKey: "about.warrantyActive")
            dateText = AboutInfo.warrantyDate(active: newValue)
            UserDefaults.standard.set(dateText, forKey: "about.warrantyDateManual")
        }
    }

    private static let formatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy/MM/dd"
        formatter.locale = Locale(identifier: "zh_CN")
        return formatter
    }()
}
import SwiftUI

/// 单项数值编辑弹窗。
/// 二进制里的存储属性：`title`、`_text`(@State)、`_focused`(@FocusState)、`_dismiss`(@Environment)。
/// 这里的 `target` 就是原来的单属性 `title`，改成携带 key/显示名/默认值，用来闭合“改完要写回哪”的链路。
struct EditValueView: View {
    let target: EditTarget

    @State private var text: String
    @FocusState private var focused: Bool
    @Environment(\.dismiss) private var dismiss

    init(target: EditTarget) {
        self.target = target
        _text = State(initialValue: target.defaultValue)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField(target.title, text: $text)
                        .focused($focused)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                } footer: {
                    Text("留空则恢复为真机读取值；写入位置：\(AboutInfo.genPrefix)\(target.key)")
                        .font(.footnote)
                }

                Section {
                    Button("恢复默认值") {
                        text = ""
                    }
                    .foregroundStyle(.red)
                }
            }
            .navigationTitle(target.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("存储") { save() }
                        .fontWeight(.semibold)
                }
            }
            .task {
                focused = true
            }
        }
    }

    private func save() {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let key = AboutInfo.genPrefix + target.key
        if trimmed.isEmpty {
            UserDefaults.standard.removeObject(forKey: key)
        } else {
            UserDefaults.standard.set(trimmed, forKey: key)
        }
        dismiss()
    }
}
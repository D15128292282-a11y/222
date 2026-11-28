import SwiftUI

/// 公告弹窗。
/// 二进制里只有两个存储属性：`_dismiss`（@Environment(\.dismiss)）与 `_countdown`；
/// body 的类型是 TupleView<Text, 修饰过的 Text, VStack<...>> —— 即「标题 + 正文 + 按钮组」。
///
/// ★ 本次改造：按钮组里原来的两个选项（官网 / 官方群）已整段删除。
///   原包地址（已被抹成 127.0.0.1）：`https://6778.top`、`https://qm.qq.com/q/WVEPSkVrKS`。
struct AnnouncementView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var countdown = 5

    /// 正文：原包是 78 字节的免责声明 + 群号，上一轮已整段替换为这句。
    private static let message = "你爸爸到此一游"

    var body: some View {
        VStack(spacing: 14) {
            Text("公告")
                .font(.headline)

            Text(Self.message)
                .font(.footnote)
                .fixedSize(horizontal: false, vertical: true)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)

            // ───────── 已删除的两个选项（保留原文便于核对 / 需要时回填）─────────
            // Button("官网") {
            //     open(URL(string: "http://127.0.0.1")!)
            // }
            // .buttonStyle(.bordered)
            //
            // Button("官方群") {
            //     open(URL(string: "http://127.0.0.1/0000000000000")!)
            // }
            // .buttonStyle(.bordered)
            // .disabled(countdown > 0)
            // ────────────────────────────────────────────────────────────

            Button("关闭") {
                dismiss()
            }
            .buttonStyle(.borderedProminent)
            .frame(width: 240, height: 40)
            .disabled(countdown > 0)
        }
        .padding(24)
        .presentationDetents([.height(280)])
        .presentationDragIndicator(.visible)
        .task {
            while countdown > 0 {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                if Task.isCancelled { return }
                countdown -= 1
            }
        }
    }
}
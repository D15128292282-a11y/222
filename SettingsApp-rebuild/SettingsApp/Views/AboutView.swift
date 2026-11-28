import SwiftUI

/// 单项编辑目标。二进制里是 AboutView.swift 内的 file-private 结构体（`EditTarget33_4A88…LLV`），
/// 三个字段：`key`、`title`、`defaultValue`，并实现了 Hashable。
struct EditTarget: Hashable, Identifiable {
    let key: String
    let title: String
    let defaultValue: String

    var id: String { key }
}

/// 「关于本机」主界面。
/// 结构照二进制里的 body 类型还原：4 个 Section —— 设备信息 / 保修 / SIM / 证书信任设置。
struct AboutView: View {
    @State private var counts = MediaCounts()
    @State private var overrides: [String: String] = [:]
    @State private var warrantyActive: Bool =
        UserDefaults.standard.object(forKey: "about.warrantyActive") as? Bool ?? true
    @State private var editTarget: EditTarget?
    @State private var showAnnouncement = false
    @State private var announcementShown = UserDefaults.standard.bool(forKey: "announcement.shown")

    private static let warrantyDateKey = "about.warrantyDateManual"

    var body: some View {
        List {
            Section {
                row("型号名称", DeviceInfo.marketingName())
                editRow("型号", key: "modelNumber")
                editRow("序列号", key: "serial")
                row("容量", AboutInfo.capacity())
                row("无线局域网地址", AboutInfo.wifiAddress())
                editRow("蓝牙", key: "bluetooth")
                row("调制解调器固件", AboutInfo.modemFirmware())
                row("应用程序", AboutInfo.applicationsCount())
            }

            Section {
                NavigationLink {
                    WarrantyView()
                } label: {
                    HStack {
                        Text("保修")
                        Spacer()
                        Text(warrantyDateText)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Section {
                simSections
            }

            Section {
                NavigationLink {
                    CertificateTrustView()
                } label: {
                    HStack {
                        Text("证书信任设置")
                        Spacer()
                        Text("信任")
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Section {
                row("照片", "\(counts.photos)")
                row("视频", "\(counts.videos)")
                row("歌曲", "\(counts.songs)")
            }
        }
        .navigationTitle("关于本机")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showAnnouncement = true
                } label: {
                    Image(systemName: "megaphone")
                }
            }
        }
        .task {
            counts = await MediaCounts.load()
            ensureWarrantyDate()
            if !announcementShown {
                announcementShown = true
                UserDefaults.standard.set(true, forKey: "announcement.shown")
                showAnnouncement = true
            }
        }
        .sheet(item: $editTarget) { target in
            EditValueView(target: target)
        }
        .sheet(isPresented: $showAnnouncement) {
            AnnouncementView()
        }
    }

    // MARK: - 行

    private func row(_ title: String, _ value: String, chevron: String? = nil) -> some View {
        HStack(spacing: 8) {
            Text(title)
            Spacer(minLength: 12)
            Text(value)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)
            if let chevron {
                Image(systemName: chevron)
                    .font(.footnote)
                    .foregroundStyle(.tertiary)
            }
        }
    }

    private func editRow(_ title: String, key: String, chevron: String? = nil) -> some View {
        Button {
            editTarget = EditTarget(key: key, title: title, defaultValue: value(for: key))
        } label: {
            row(title, value(for: key), chevron: chevron)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func value(for key: String) -> String {
        if let local = overrides[key] { return local }
        switch key {
        case "modelNumber": return AboutInfo.modelNumber()
        case "serial": return AboutInfo.serialNumber()
        case "bluetooth": return AboutInfo.bluetoothAddress()
        case "wifi": return AboutInfo.wifiAddress()
        case "iccid2": return AboutInfo.iccid2()
        case "carrierVersion": return AboutInfo.carrierVersion()
        case "imei": return AboutInfo.imei()
        case "imei2": return AboutInfo.imei2()
        default:
            return UserDefaults.standard.string(forKey: AboutInfo.genPrefix + key) ?? ""
        }
    }

    /// 生成带写回的 Binding：写入 UserDefaults（`about.gen.<key>`）并刷新界面。
    private func editBinding(_ key: String) -> Binding<String> {
        Binding(
            get: { self.value(for: key) },
            set: { newValue in
                let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
                if trimmed.isEmpty {
                    UserDefaults.standard.removeObject(forKey: AboutInfo.genPrefix + key)
                    self.overrides.removeValue(forKey: key)
                } else {
                    UserDefaults.standard.set(trimmed, forKey: AboutInfo.genPrefix + key)
                    self.overrides[key] = trimmed
                }
            }
        )
    }

    // MARK: - SIM 段

    private var simSections: some View {
        // 注意：ForEach 的内容闭包只接收一个元素，不能写成 `{ index, _ in }`
        // （Swift 早已取消元组拆包，那样写会直接编译失败）。
        ForEach(Array(AboutInfo.carriers().enumerated()), id: \.offset) { item in
            row("运营商", carrierLabel(index: item.offset))
            row("运营商版本", AboutInfo.carrierVersion())
            row("IMEI", AboutInfo.groupedIMEI())
            editRow("ICCID", key: "iccid")
            row("SEID", AboutInfo.seid())
            if item.offset == 1 {
                editRow("IMEI2", key: "imei2")
                editRow("ICCID2", key: "iccid2")
            }
        }
    }

    private func carrierLabel(index: Int) -> String {
        let carriers = AboutInfo.carriers()
        guard index >= 0, index < carriers.count else { return "无 SIM 卡限制" }
        return carriers[index]
    }

    // MARK: - 保修

    private var warrantyDateText: String {
        let text = AboutInfo.warrantyDate(active: warrantyActive)
        return text.isEmpty ? "已过期" : text
    }

    private func setWarrantyDate(_ text: String) {
        UserDefaults.standard.set(text, forKey: Self.warrantyDateKey)
        overrides["warrantyDate"] = text
    }

    private func setWarrantyActive(_ active: Bool) {
        warrantyActive = active
        UserDefaults.standard.set(active, forKey: "about.warrantyActive")
    }

    /// 首次进入时把保修到期日补齐为“今天 + 1 年”，避免页面出现空白。
    private func ensureWarrantyDate() {
        if let existing = UserDefaults.standard.string(forKey: Self.warrantyDateKey), !existing.isEmpty {
            return
        }
        setWarrantyDate(AboutInfo.warrantyDate(active: true))
    }
}
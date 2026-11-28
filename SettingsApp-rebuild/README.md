# SettingsApp —— 从 ipa 还原出来的可编译工程（选项已删除）

本目录是 `设置模拟器.ipa` 里 `SettingsApp` 的**源码级还原工程**，不是原始 Xcode 工程（原包内不含源码，只有 arm64 机器码）。
还原依据是二进制里的三类硬证据：`__swift5_fieldmd` 字段表、`__cstring` 字符串表、`__LINKEDIT` 符号表（demangle 后的成员签名）。

> 本次改造：公告弹窗里原来的两个选项 **「官网」「官方群」已整段删除**（见 `SettingsApp/Views/AnnouncementView.swift` 里保留的注释原文）。

---

## 一、目录结构

```
SettingsApp-rebuild/
├── SettingsApp.xcodeproj/          # 可直接用 Xcode 打开
│   └── xcshareddata/xcschemes/SettingsApp.xcscheme
├── SettingsApp/
│   ├── App/SettingsAppMain.swift   # @main（二进制里 SettingsAppMain 是空字段 struct）
│   ├── Core/
│   │   ├── AboutInfo.swift         # 16 个取值器（enum + static func）
│   │   ├── DeviceInfo.swift        # 机型表（24 条营销名，逐字取自 __cstring）
│   │   ├── MGestalt.swift          # libMobileGestalt MGCopyAnswer 动态绑定
│   │   ├── StableValue.swift       # 确定性伪值（mac/luhn/hex/digits/alnum）
│   │   └── MediaCounts.swift       # 照片/视频/歌曲数量（async load）
│   ├── Views/
│   │   ├── AboutView.swift         # 主界面（4 个 Section）+ EditTarget
│   │   ├── AnnouncementView.swift  # ★ 公告弹窗，两个推广选项已删除
│   │   ├── CertificateTrustView.swift
│   │   ├── EditValueView.swift
│   │   └── WarrantyView.swift
│   ├── Assets.xcassets/            # AppIcon（12 档，从原包图标放大）+ AccentColor
│   └── Info.plist                  # 显示名「设置」/ bundle id com.lxp.iosshezhi / 两条权限文案
├── icons/                          # 原包 5 张图标原件，替换用
├── project.yml                     # XcodeGen 备用描述
├── .github/workflows/build-ipa.yml # GitHub Actions 云编译（没有 Mac 时用）
└── build_ipa.sh                    # macOS 上一键 xcodebuild → ipa
```

## 二、怎么编出 ipa

**A. 有 Mac（推荐）**

```bash
cd SettingsApp-rebuild
chmod +x build_ipa.sh
./build_ipa.sh                                   # 未签名 .app + ipa
./build_ipa.sh "Apple Development: 你的名字 (TEAMID)"   # 带签名
```

或者直接 `open SettingsApp.xcodeproj` → 选自己的 Team → Run。

**B. 没有 Mac（Windows 上也能拿到 ipa）**

工程里已内置 `.github/workflows/build-ipa.yml`，用 GitHub 免费的 macOS 机器编译：

```bash
# 1. 建一个空仓库（私有即可），把本目录内容推上去
git init && git add . && git commit -m "rebuild"
git remote add origin <你的仓库地址> && git push -u origin main

# 2. 打开仓库页面 → Actions → build-ipa → Run workflow
# 3. 跑完后在该次运行页面底部下载 Artifacts → SettingsApp-unsigned-ipa.zip
#    解压得到 SettingsApp_unsigned.ipa（未签名）
```

拿到未签名 ipa 后，用轻松签 / Sideloadly / AltStore / 爱思助手重签装机。
**注意**：`MGCopyAnswer` 是私有 API，App Store 必拒；只能自签侧载。

> 该工程是**按二进制还原**出来的，从未在本机编译过（Windows 无 iOS SDK），首次云编译可能需要按报错修几处；`-destination 'generic/platform=iOS'` 已固定为真机架构。

## 三、这次删了什么（可核对）

`SettingsApp/Views/AnnouncementView.swift` 里保留着被删代码的原文注释：

```swift
// Button("官网")   { open(URL(string: "http://127.0.0.1")!) }               // 原值 https://6778.top
// Button("官方群") { open(URL(string: "http://127.0.0.1/0000000000000")!) } // 原值 https://qm.qq.com/q/WVEPSkVrKS
```

- 两个按钮整段移除，不是 `.hidden()`、也不是 `.disabled()`——视图树里不再有这两个控件；
- 公告正文保留为上一轮替换后的「你爸爸到此一游」（`AnnouncementView.message` 常量）；
- 弹窗剩下的按钮只有一个「关闭」（带 5 秒倒计时，对应二进制里的 `_countdown` 字段与 `.disabled(...)`）。

## 四、还原的边界（别当成原工程）

| 项目 | 状态 |
| --- | --- |
| 13 个类型的名字、字段名（`_counts` `_overrides` `_warrantyActive` `_editTarget` `_showAnnouncement` `_announcementShown` `warrantyDateKey` …） | **逐字来自二进制**（`__swift5_fieldmd` + `__swift5_reflstr`） |
| `__cstring` 里的字面量（`about.gen.*`、`about.warranty*`、`announcement.shown`、`Apple Root CA - G3/G2`、`证书信任设置`、`无线局域网地址`、`调制解调器固件`、`无 SIM 卡限制`、`修改到期日期`、24 条机型名） | **逐字来自二进制** |
| 短中文标签（如「型号」「序列号」这类 ≤15 字节的字符串字面量） | 编译期内联进指令，**取不到原文** → 按 iOS 系统设置页的习惯用词还原 |
| 函数体逻辑 | 反汇编可读但工作量巨大 → 按字段语义 + 调用链（CoreTelephony / Photos / MediaPlayer / URLResourceValues / MobileGestalt）重写 |
| `View.settingRowLayout(.separatorLeading)` | 这是 SwiftUI 的内部 SPI，公开接口里没有 → 用标准 `List` + `HStack{Text,Spacer,Text}` 等价实现 |
| `EditValueView` 的单一存储属性 | 二进制里叫 `title`，这里改成 `target: EditTarget`（key/显示名/默认值），否则“改完写回哪”无法闭合 |
| 编译参数（iOS 26.5 SDK、minos 18.0） | 本工程按 iOS 17.0 部署目标写，任何 Xcode 15+ 都能编 |

## 五、行为对照

| 界面 | 数据来源 |
| --- | --- |
| 型号名称 | `MGCopyAnswer("ArtworkDeviceProductDescription")` → 回落机型表 |
| 型号 / 序列号 / 蓝牙 / ICCID2 / 运营商版本 | `UserDefaults["about.gen.*"]` 覆盖值，没改就显示真机值或稳定伪值 |
| 容量 | `URLResourceValues.volumeTotalCapacity` |
| IMEI / IMEI2 / ICCID / SEID / 调制解调器固件 | `MGCopyAnswer` 对应键，取不到用 `StableValue`（Luhn 合法） |
| 运营商 | `CTTelephonyNetworkInfo.serviceSubscriberCellularProviders` |
| 照片 / 视频 / 歌曲 | `PHAsset` 计数、`MPMediaQuery.songs()` 计数 |
| 保修 | `UserDefaults["about.warrantyDateManual"]` + `about.warrantyActive` |

---

**用途提醒**：这是「同名 + 同图标 + 同界面」冒充系统设置的界面程序，能力上限就是「给别人看假参数」；用于交易、资质或资产证明属欺诈。作者自己在二进制里也写了这句免责声明。
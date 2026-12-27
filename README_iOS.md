# 食物热量计算器 · Flutter / iOS 版

与微信小程序功能对齐的跨平台 App（**iOS 17.0+**）。纯本地存储、无服务器、无接口订阅费用；可选把膳食数据写入苹果自带“健康”App。

功能：早餐 / 午餐 / 晚餐 / 加餐四餐分区、每日目标进度、千焦↔千卡换算、拍照/相册记餐、60 种内置食物与自定义食物、快捷份量、三大营养素、7/30 天统计与三餐占比、历史按日分组、JSON 备份导出/导入、**苹果健康（HealthKit）同步**。

> 本仓库只包含 Flutter/Dart 源码与一键配置脚本，**不包含 `ios/` 平台壳**（该目录由 Flutter 生成，体积大且与本机 Xcode 版本相关）。首次在 Mac 上执行脚本会自动生成。

## 一、构建环境（必须是 Mac）

- macOS（建议较新版本）+ Xcode 15 或更高；
- **Flutter 3.44+ / Dart 3.12+**（健康插件 `health 14` 的要求；旧版本请先执行 `flutter upgrade`）；
- CocoaPods（`sudo gem install cocoapods` 或 `brew install cocoapods`）；
- 一部 iOS 17.0 以上的 iPhone，或 iOS 17 模拟器。

Windows / Linux **不能编译 iOS 安装包**。没有 Mac 时可使用云 Mac（如 MacinCloud、Codemagic 等），或继续使用微信小程序版本。

## 二、一键配置并运行

```bash
cd food-calorie-ios
bash setup_ios.sh
```

脚本会自动：

1. `flutter create --platforms=ios` 生成 `ios/` 工程；
2. 把 Podfile 与 Xcode 部署目标设为 **iOS 17.0**；
3. 写入相机、相册、健康（读取/写入）用途说明，并设置主屏幕名称为“热量计算”；
4. `flutter pub get` 并执行 `pod install`。

脚本结束后，**还需手动开启一次 HealthKit 能力**（见下一节），然后：

```bash
# 数据线连接 iPhone，信任电脑后：
flutter run
```

也可以直接用 Xcode 打开 `ios/Runner.xcworkspace`，选择真机后点运行。

## 三、接入苹果“健康”App（HealthKit）

### 1. 在 Xcode 开启能力（只需一次）

1. 用 Xcode 打开 `ios/Runner.xcworkspace`；
2. 左侧文件导航点最上方的 **Runner** 项目，中间选择 **TARGETS → Runner**；
3. 打开 **Signing & Capabilities** 标签页；
4. 点左上角 **＋ Capability**，搜索 **HealthKit**，双击添加（Xcode 会自动生成 entitlement）；
5. 确认 Team 已选择你的开发者账号，重新 `flutter run`。

> 脚本已经在 `Info.plist` 写好 `NSHealthUpdateUsageDescription` / `NSHealthShareUsageDescription` 授权弹窗文案；但 **HealthKit 能力（entitlement）必须在 Xcode 勾选**，脚本不直接改写 Xcode 工程文件，以免损坏工程配置。

### 2. 在 App 内使用

- 打开底部「**记录**」标签 →「**苹果健康**」卡片；
- 打开「**保存餐次时自动同步**」，首次会弹出系统授权页，允许写入“膳食能量、蛋白质、脂肪、碳水化合物”；
- 也可以点「**立即同步未上传的 N 餐**」，把历史餐次按用餐时间补写入健康 App；
- 写入后打开 iPhone 自带「健康」App → 浏览 → 营养，即可看到对应记录。

### 3. 同步规则与限制（请知悉）

- 只写入**膳食热量与三大营养素**，不读取步数、心率等其他健康数据；
- 每一餐按记录 ID **去重**，已成功写入的餐不会重复同步；同步标记会随 JSON 备份一起导出，同 Apple ID 换设备恢复后不会重复写入；
- 在本 App 删除餐次，**不会删除已写入健康 App 的样本**（HealthKit 删除需单独的样本删除能力）；如需修改或删除，请在「健康」App 中操作；
- 若某一餐写入失败（如未授权、系统限制），该餐会保留在“未上传”数量中，可稍后重试；
- JSON 备份仍**不含照片二进制**。

### 4. 关于 Apple 开发者账号与 HealthKit

- 用数据线 + Xcode/`flutter run` 直装到**自己的 iPhone** 时，免费 Apple ID 通常也能添加 HealthKit 并在本机调试；免费签名 App 约 **7 天失效**，到期重新安装即可。
- 如果 Xcode 在添加 HealthKit 或签名时明确报错，例如：
  - *Provisioning profile doesn't support the HealthKit capability*
  - *doesn't include the com.apple.developer.healthkit entitlement*
  - *Your account does not have sufficient permissions…*

  说明当前账号/签名策略不允许该能力，通常需要 **付费 Apple Developer Program（约 99 美元/年）**，这是 Apple 的账号与签名限制，代码无法绕过。
- **不要用第三方侧载/重签名工具（AltStore、Sideloadly 等）安装带 HealthKit 的包**：这类工具会剥离 HealthKit 等 entitlement，可能导致 App 无法授权或启动异常。

## 四、签名安装到自己的 iPhone

### 免费 Apple ID（自用，0 元）

1. Xcode → 左侧 `Runner` → **Signing & Capabilities**；
2. Team 选 **Add Account…**，用自己的 Apple ID 登录；
3. Bundle Identifier 改成唯一值，例如 `com.你的名字.foodcalorie`；
4. iPhone 上：设置 → 通用 → VPN与设备管理，**信任该开发者证书**；
5. 免费证书签名的 App 约 **7 天失效**，到期后重新 `flutter run` 安装；同一 Apple ID 同时签名的 App 数量也有限制。

### 付费苹果开发者账号（长期 / 给家人 / 上架）

- 加入 Apple Developer Program（约 99 美元/年），在 Xcode 选择对应 Team 即可获得一年有效签名，HealthKit 等能力也不受免费账号策略限制；
- 分发：`flutter build ipa`，再通过 App Store Connect / TestFlight 或 Ad Hoc 安装；
- 若要上架 App Store，需补充隐私清单（PrivacyInfo）、App 隐私标签，并说明健康数据仅用于本地膳食记录、不用于追踪或广告。

## 五、数据与备份

- 文字记录、目标、自定义食物、健康同步开关与已同步 ID 保存在本机 `shared_preferences`（JSON）；
- 餐食照片拷贝到 App 文档目录 `meal_photos/`，记录中保存文件名；
- **JSON 备份不含照片二进制**：导出的文件可通过系统分享（微信/文件/邮件）保存，换设备后用「记录 → 导入备份」恢复文字数据；照片不随 JSON 迁移；
- 卸载 App 会清除本机数据与照片，重要记录请先导出备份。

## 六、目录结构

```
lib/
├── main.dart                    # 入口、主题、三 Tab 框架
├── data/foods.dart              # 内置食物与分类
├── core/nutrition.dart          # 换算、餐次、日期、目标、统计
├── core/backup.dart             # 备份组装/校验/按 ID 合并
├── state/app_store.dart         # 全局状态、持久化、照片、备份、健康同步调度
├── services/health_service.dart # HealthKit 授权与膳食写入（health 插件）
├── widgets/common.dart          # 卡片、对话框、照片查看等通用组件
└── pages/
    ├── home_page.dart           # 计算首页（四餐/换算/拍照/自定义）
    ├── stats_page.dart          # 统计
    └── history_page.dart        # 记录、苹果健康同步、备份
```

## 七、与小程序版的差异

- 交互改为 iOS 原生 Material 3 风格，数据口径与小程序完全一致；
- 拍照使用 `image_picker`，备份分享使用 `share_plus`、导入使用系统文件选择器；
- 新增 iOS 专属的苹果健康同步；安卓上该卡片显示“仅 iPhone 可用”；
- 同样**不包含**自动识别食物的收费接口；拍照为“留图 + 手动选菜/填克数”。

## 常见问题

- **添加 HealthKit 后签名报错**：见第三节第 4 点；确认 Xcode 已登录账号、Bundle ID 唯一，必要时 `Product → Clean Build Folder` 后重试；仍报 entitlement/provisioning 错误则需付费开发者账号。
- **健康授权弹窗没出现 / 写入失败**：确认已添加 HealthKit 能力、`Info.plist` 两个健康文案存在；到 iPhone「设置 → 隐私与安全性 → 健康」中检查本 App 的写入开关；模拟器可改用真机验证。
- **`pod install` 失败**：`cd ios && pod repo update && pod install`，或按提示更新 CocoaPods / Ruby。
- **提示最低系统版本过低**：确认 `ios/Podfile` 为 `platform :ios, '17.0'`，且 Xcode 中 Deployment Target 为 17.0，重新 `pod install`。
- **真机无法安装/不受信任**：在 iPhone「VPN与设备管理」中信任开发者，并确认描述文件与设备日期正常。
- **依赖版本解析失败 / 提示 Dart 版本过低**：执行 `flutter upgrade` 升级到最新稳定版后再 `flutter pub get`；也可按 Flutter 提示调整 `pubspec.yaml` 中插件版本。

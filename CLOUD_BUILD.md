# 免费云编译（GitHub Actions）出包步骤

没有 Mac 时，可以用 GitHub 免费提供的 macOS 云机器编译。每次推送代码，云端会自动生成 iOS 工程、安装依赖并构建。

> 重要：云端在**没有 Apple 开发者证书**时产出的是 **未签名 IPA**，主要用于验证“代码能否在真实 Xcode 下编译通过”，**不能直接安装到 iPhone**。要装到手机仍需签名（见文末）。

## 一、把代码放到 GitHub

### 方式 A：网页上传（不用装 Git）

1. 注册/登录 <https://github.com>；
2. 右上角 **＋ → New repository**；
3. 仓库名填 `food-calorie-ios`，按需要选择可见性后点 **Create repository**：
   - **Public（公开）**：标准 GitHub 托管 runner 可免费使用，适合想无限次云编译；代价是代码任何人可见（本项目不含密钥，主要是界面、食物数据和本地存储逻辑）；
   - **Private（私有）**：代码不公开，消耗账号每月免费计算额度；macOS 机器单价较高，免费额度通常只够少数几次完整构建；
4. 在新仓库页面点 **uploading an existing file** 链接；
5. 把解压后的 `food-calorie-ios` 目录里的**全部文件和文件夹**（含隐藏的 `.github` 文件夹、`lib` 文件夹等）拖进去；
6. 底部点 **Commit changes**。

> 注意：`.github/workflows/ios-build.yml` 必须在仓库里，Actions 才会触发。若看不到 `.github`，在系统“查看”里打开“显示隐藏项目”。

### 方式 B：用 Git 命令

```bash
cd food-calorie-ios
git init
git add .
git commit -m "iOS calorie app with HealthKit"
git branch -M main
git remote add origin https://github.com/<你的用户名>/food-calorie-ios.git
git push -u origin main
```

## 二、查看云构建并下载产物

1. 打开仓库顶部的 **Actions** 标签；
2. 左侧点 **build-ios**，应能看到一次正在运行（黄色圆点）的工作流；首次约 10–25 分钟（要装 Flutter 和 CocoaPods）；
3. 变绿勾即成功。点进这次运行，拉到页面底部 **Artifacts**：
   - 下载 `food-calorie-ios-unsigned-ipa`（它本身是个 zip，解压后得到 `food-calorie-ios-unsigned.ipa`）；
4. 若变红叉，点进失败步骤，把红色报错整段复制发给助手排查。

也可以在 **Actions → build-ios → Run workflow** 手动触发。

## 三、关于“能不能直接装手机”

- 未签名 IPA **无法直接安装**，用爱思助手/Sideloadly/AltStore 等重签属于第三方侧载：
  - 免费 Apple ID 签名约 7 天失效；
  - 这类工具可能剥离 **HealthKit** 能力，导致“苹果健康”同步不可用。
- 想在云端直接产出可安装/可分发的包，需要以下任一条件，之后可让助手补签名流水线：
  1. **付费 Apple Developer 账号（99 美元/年）** + 发布/Ad Hoc 证书与描述文件（或 App Store Connect API Key），把证书存到 GitHub Secrets；
  2. 或借一台 Mac，用数据线连 iPhone + 免费 Apple ID 自签安装（见 `README_iOS.md`），这是零费用且 HealthKit 可用的最稳方式。

## 四、计费说明（以 GitHub 官方为准）

- **公开仓库**使用标准 GitHub 托管 runner 继续免费；
- 私有仓库改为按“每月免费计算金额”抵扣，macOS runner 单价明显高于 Linux（参考价约 0.06 美元/分钟，一次 15–25 分钟构建约 1–1.5 美元）；
- 因此想零成本反复云编译，可使用**公开仓库**；若必须私有，建议只在需要出包时手动触发（Actions → Run workflow），避免频繁 push 触发；
- 具体额度、单价与 2026 年后的计费调整以 GitHub 官方文档为准。

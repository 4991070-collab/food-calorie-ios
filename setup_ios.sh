#!/bin/bash
# 在 macOS 上执行：为源码补齐 iOS 平台工程，并设置 iOS 17.0、相机/相册/健康权限。
# 用法：
#   cd food-calorie-ios
#   bash setup_ios.sh
set -e

echo "==> 1/4 生成 iOS 平台目录（若已存在则跳过）"
if [ ! -d "ios" ]; then
  flutter create --platforms=ios --org com.personal --project-name food_calorie_app .
else
  echo "ios/ 已存在，跳过 flutter create"
fi

echo "==> 2/4 设置最低系统版本为 iOS 17.0"
PODFILE="ios/Podfile"
if [ -f "$PODFILE" ]; then
  # 替换被注释的 platform 行；若没有则在顶部插入
  if grep -q "platform :ios" "$PODFILE"; then
    sed -i '' -E "s/#?\s*platform :ios, '[0-9.]+'/platform :ios, '17.0'/" "$PODFILE"
  else
    printf "platform :ios, '17.0'\n\n" | cat - "$PODFILE" > "$PODFILE.tmp" && mv "$PODFILE.tmp" "$PODFILE"
  fi
fi

PBXPROJ="ios/Runner.xcodeproj/project.pbxproj"
if [ -f "$PBXPROJ" ]; then
  sed -i '' -E 's/IPHONEOS_DEPLOYMENT_TARGET = [0-9.]+;/IPHONEOS_DEPLOYMENT_TARGET = 17.0;/g' "$PBXPROJ"
fi

echo "==> 3/4 写入相机、相册、健康权限说明与主屏幕名称"
PLIST="ios/Runner/Info.plist"
if [ -f "$PLIST" ]; then
  add_key() {
    local key="$1"; local val="$2"
    if ! /usr/libexec/PlistBuddy -c "Print :$key" "$PLIST" >/dev/null 2>&1; then
      /usr/libexec/PlistBuddy -c "Add :$key string $val" "$PLIST"
    fi
  }
  add_key "NSCameraUsageDescription" "用于拍摄餐食照片并随餐次保存在本机。"
  add_key "NSPhotoLibraryUsageDescription" "用于从相册选择餐食照片并随餐次保存。"
  add_key "NSHealthUpdateUsageDescription" "用于把每餐热量与蛋白质、脂肪、碳水写入苹果“健康”App 的膳食记录。"
  add_key "NSHealthShareUsageDescription" "用于在同步膳食记录时与苹果“健康”App 交互。本应用不读取你的其他健康数据。"
  # 主屏幕显示名
  if /usr/libexec/PlistBuddy -c "Print :CFBundleDisplayName" "$PLIST" >/dev/null 2>&1; then
    /usr/libexec/PlistBuddy -c "Set :CFBundleDisplayName 热量计算" "$PLIST"
  else
    /usr/libexec/PlistBuddy -c "Add :CFBundleDisplayName string 热量计算" "$PLIST"
  fi
fi

echo "==> 4/4 拉取依赖并安装 Pods"
flutter pub get
( cd ios && pod install ) || echo "pod install 未成功，可稍后手动执行：cd ios && pod install"

echo ""
echo "================================================================"
echo "基础配置完成。还需手动开启 HealthKit 能力（否则无法写入健康）："
echo "  1. 用 Xcode 打开 ios/Runner.xcworkspace"
echo "  2. 左侧点 Runner 项目 → TARGETS Runner → Signing & Capabilities"
echo "  3. 点左上角 + Capability，搜索 HealthKit 并双击添加"
echo "  4. 选择你的 Apple ID 团队后，回到终端执行 flutter run"
echo ""
echo "若添加 HealthKit 时提示 provisioning profile / entitlement 错误，"
echo "说明当前免费账号可能不支持该能力，需付费 Apple Developer 账号。"
echo "================================================================"
echo ""
echo "运行："
echo "  flutter run            # 数据线连接 iPhone 后安装运行"
echo "或："
echo "  flutter build ipa      # 构建安装包（发布需付费开发者账号）"

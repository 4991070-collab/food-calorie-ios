#!/bin/bash
# 在 macOS 上执行：为源码补齐 iOS 平台工程，并设置 iOS 17.0、权限文案、应用名，安装 Pods。
# 用法：cd food-calorie-ios && bash setup_ios.sh
set -e

echo "==> 1/4 生成 iOS 平台目录（CocoaPods 模式）"
# Flutter 3.50 起默认启用 Swift Package Manager（模板里没有 Podfile）。
# 为兼容全部插件并使用成熟的 CocoaPods 集成，显式关闭 SPM。
flutter config --no-enable-swift-package-manager || true
if [ ! -f "ios/Podfile" ]; then
  flutter create --platforms=ios --org com.personal --project-name food_calorie_app .
else
  echo "ios/Podfile 已存在，跳过 flutter create"
fi

echo "==> 2/4 设置最低系统版本为 iOS 17.0"
PODFILE="ios/Podfile"
if [ -f "$PODFILE" ]; then
  # 匹配被注释或未注释的 platform 行；用 perl 避免 macOS BSD sed 对 \s 支持不一致。
  if grep -qE "platform[[:space:]]*:[[:space:]]*ios" "$PODFILE"; then
    perl -i -pe "s{^\s*#?\s*platform\s*:\s*ios\s*,\s*'[0-9.]+'}{platform :ios, '17.0'}" "$PODFILE"
  else
    printf "platform :ios, '17.0'\n\n" | cat - "$PODFILE" > "$PODFILE.tmp" && mv "$PODFILE.tmp" "$PODFILE"
  fi
fi

PBXPROJ="ios/Runner.xcodeproj/project.pbxproj"
if [ -f "$PBXPROJ" ]; then
  perl -i -pe "s/IPHONEOS_DEPLOYMENT_TARGET = [0-9.]+;/IPHONEOS_DEPLOYMENT_TARGET = 17.0;/g" "$PBXPROJ"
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
( cd ios && pod install )

echo ""
echo "================================================================"
echo "基础配置完成。HealthKit 能力说明："
echo "  未签名 CI 构建不需要 entitlement 即可编译出 .app；"
echo "  但若要真机使用“同步到苹果健康”，需用 Xcode 打开"
echo "  ios/Runner.xcworkspace，在 Signing & Capabilities 中添加"
echo "  HealthKit，并使用你的 Apple ID 团队签名后安装。"
echo "================================================================"

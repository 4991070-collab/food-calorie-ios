import 'dart:io';

import 'package:health/health.dart';

import '../core/nutrition.dart';

/// 把餐次营养写入苹果“健康”App（HealthKit）。
///
/// 仅在 iOS 上可用；只申请膳食营养的写入/读取授权，
/// 不读取步数、心率等其他健康数据。
class HealthService {
  Health? _health;
  bool _configured = false;

  static const List<HealthDataType> _types = [
    HealthDataType.DIETARY_ENERGY_CONSUMED,
    HealthDataType.DIETARY_PROTEIN_CONSUMED,
    HealthDataType.DIETARY_FATS_CONSUMED,
    HealthDataType.DIETARY_CARBS_CONSUMED,
  ];

  bool get isSupported => Platform.isIOS;

  Future<Health> _instance() async {
    final h = _health ??= Health();
    if (!_configured) {
      await h.configure();
      _configured = true;
    }
    return h;
  }

  /// 请求膳食营养读写授权；用户拒绝或设备不支持时返回 false。
  Future<bool> requestWritePermission() async {
    if (!Platform.isIOS) return false;
    try {
      final h = await _instance();
      final permissions =
          List<HealthDataAccess>.filled(_types.length, HealthDataAccess.READ_WRITE);
      final granted =
          await h.requestAuthorization(_types, permissions: permissions);
      return granted == true;
    } catch (_) {
      // 缺少 HealthKit entitlement / 用户拒绝 / 模拟器未配置等情况
      return false;
    }
  }

  /// 写入一餐的热量与三大营养素，全部成功才返回 true。
  Future<bool> writeMeal(MealRecord record) async {
    if (!Platform.isIOS) return false;
    try {
      final h = await _instance();
      final start = DateTime.fromMillisecondsSinceEpoch(record.time);
      final end = start.add(const Duration(seconds: 1));
      final t = record.totals;

      final samples = <MapEntry<HealthDataType, double>>[
        MapEntry(HealthDataType.DIETARY_ENERGY_CONSUMED, t.kcal),
        if (t.protein > 0)
          MapEntry(HealthDataType.DIETARY_PROTEIN_CONSUMED, t.protein),
        if (t.fat > 0)
          MapEntry(HealthDataType.DIETARY_FATS_CONSUMED, t.fat),
        if (t.carb > 0)
          MapEntry(HealthDataType.DIETARY_CARBS_CONSUMED, t.carb),
      ];

      if (samples.isEmpty) return true;

      final results = await Future.wait(
        samples.map((e) => h.writeHealthData(
              value: e.value,
              type: e.key,
              startTime: start,
              endTime: end,
            )),
      );
      return results.every((ok) => ok == true);
    } catch (_) {
      return false;
    }
  }
}

import 'nutrition.dart';

const String kBackupApp = 'food-calorie-backup';
const int kBackupVersion = 1;

String _pad2(int n) => n < 10 ? '0$n' : '$n';

/// 备份文件名时间戳，如 20261227-1930
String fileStamp([int? ms]) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms ?? DateTime.now().millisecondsSinceEpoch);
  return '${d.year}${_pad2(d.month)}${_pad2(d.day)}-${_pad2(d.hour)}${_pad2(d.minute)}';
}

Map<String, dynamic> buildBackup({
  required List<Map<String, dynamic>> mealHistory,
  required List<Map<String, dynamic>> customFoods,
  required double dailyGoal,
  int? now,
}) {
  final goal = dailyGoal > 0 ? dailyGoal : kDefaultGoal;
  return {
    'app': kBackupApp,
    'version': kBackupVersion,
    'exportedAt': now ?? DateTime.now().millisecondsSinceEpoch,
    'data': {
      'mealHistory': mealHistory,
      'dailyGoal': goal,
      'customFoods': customFoods,
    },
  };
}

class BackupCheck {
  final bool ok;
  final String error;
  final String warning;
  const BackupCheck(this.ok, this.error, [this.warning = '']);
}

BackupCheck validateBackup(dynamic obj) {
  if (obj is! Map) {
    return const BackupCheck(false, '文件内容不是有效的备份对象');
  }
  final m = obj.cast<String, dynamic>();
  if (m['app'] != kBackupApp) {
    return const BackupCheck(false, '这不是本应用导出的备份文件');
  }
  final d = m['data'];
  if (d is! Map) {
    return const BackupCheck(false, '备份文件缺少数据区，可能已损坏');
  }
  final data = d.cast<String, dynamic>();
  final hasMeals = data['mealHistory'] is List;
  final hasFoods = data['customFoods'] is List;
  final hasGoal = data['dailyGoal'] is num;
  if (!hasMeals && !hasFoods && !hasGoal) {
    return const BackupCheck(false, '备份中没有可恢复的餐次、食物或目标数据');
  }
  var warning = '';
  final version = m['version'];
  if (version is num && version > kBackupVersion) {
    warning = '备份来自更新版本，部分新字段可能无法识别';
  }
  return BackupCheck(true, '', warning);
}

class BackupSummary {
  final String timeText;
  final int mealCount;
  final int foodCount;
  final double? goal;
  final String warning;
  const BackupSummary({
    required this.timeText,
    required this.mealCount,
    required this.foodCount,
    required this.goal,
    required this.warning,
  });
}

BackupSummary summarizeBackup(Map<String, dynamic> obj) {
  final d = (obj['data'] as Map?)?.cast<String, dynamic>() ?? const {};
  final goal = (d['dailyGoal'] is num) ? (d['dailyGoal'] as num).toDouble() : null;
  final exportedAt = obj['exportedAt'];
  return BackupSummary(
    timeText: exportedAt is num ? formatTime(exportedAt.toInt()) : '未知时间',
    mealCount: d['mealHistory'] is List ? (d['mealHistory'] as List).length : 0,
    foodCount: d['customFoods'] is List ? (d['customFoods'] as List).length : 0,
    goal: (goal != null && goal > 0) ? goal : null,
    warning: (obj['version'] is num && (obj['version'] as num) > kBackupVersion)
        ? '备份来自更新版本'
        : '',
  );
}

class _MergeResult {
  final List<Map<String, dynamic>> list;
  final int added;
  final int updated;
  _MergeResult(this.list, this.added, this.updated);
}

_MergeResult mergeById(List<Map<String, dynamic>> current, List incoming) {
  final list = <Map<String, dynamic>>[];
  final indexById = <String, int>{};
  var added = 0;
  var updated = 0;

  for (final raw in current) {
    final item = Map<String, dynamic>.from(raw);
    final id = item['id']?.toString();
    if (id != null) indexById[id] = list.length;
    list.add(item);
  }

  for (final raw in incoming) {
    if (raw is! Map) continue;
    final item = Map<String, dynamic>.from(raw.cast<String, dynamic>());
    final id = item['id']?.toString();
    if (id != null && indexById.containsKey(id)) {
      list[indexById[id]!] = item;
      updated++;
    } else {
      if (id != null) indexById[id] = list.length;
      list.add(item);
      added++;
    }
  }
  return _MergeResult(list, added, updated);
}

class BackupMerge {
  final List<Map<String, dynamic>> mealHistory;
  final List<Map<String, dynamic>> customFoods;
  final double dailyGoal;
  final int addedMeals;
  final int updatedMeals;
  final int addedFoods;
  final int updatedFoods;

  BackupMerge({
    required this.mealHistory,
    required this.customFoods,
    required this.dailyGoal,
    required this.addedMeals,
    required this.updatedMeals,
    required this.addedFoods,
    required this.updatedFoods,
  });
}

/// 餐次/食物按 id 合并；备份含合法目标时采用备份值。
BackupMerge mergeBackup({
  required List<Map<String, dynamic>> currentMeals,
  required List<Map<String, dynamic>> currentFoods,
  required double currentGoal,
  required Map<String, dynamic> backup,
}) {
  final data = (backup['data'] as Map?)?.cast<String, dynamic>() ?? const {};
  final incomingMeals = (data['mealHistory'] as List?) ?? const [];
  final incomingFoods = (data['customFoods'] as List?) ?? const [];

  final meals = mergeById(currentMeals, incomingMeals);
  final foods = mergeById(currentFoods, incomingFoods);

  final backupGoal = data['dailyGoal'] is num ? (data['dailyGoal'] as num).toDouble() : 0.0;
  final dailyGoal = (backupGoal > 0
      ? backupGoal
      : (currentGoal > 0 ? currentGoal : kDefaultGoal)).toDouble();

  return BackupMerge(
    mealHistory: meals.list,
    customFoods: foods.list,
    dailyGoal: dailyGoal,
    addedMeals: meals.added,
    updatedMeals: meals.updated,
    addedFoods: foods.added,
    updatedFoods: foods.updated,
  );
}

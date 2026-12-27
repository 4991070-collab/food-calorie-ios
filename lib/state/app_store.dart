import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/backup.dart' as backup;
import '../core/nutrition.dart';
import '../data/foods.dart';
import '../services/health_service.dart';

const String _kHistoryKey = 'mealHistory';
const String _kGoalKey = 'dailyGoal';
const String _kFoodsKey = 'customFoods';

class AppStore extends ChangeNotifier {
  final SharedPreferences prefs;

  AppStore(this.prefs);

  final List<MealRecord> history = [];
  final List<Food> customFoods = [];
  double goal = kDefaultGoal;
  String mealType = guessMealType();

  /// 四餐未保存草稿与照片（仅内存，与小程序一致）
  final Map<String, List<DraftItem>> drafts = {
    for (final t in kMealTypes) t.key: [],
  };
  final Map<String, String> photos = {
    for (final t in kMealTypes) t.key: '',
  };

  late final Directory _photoDir;
  final ImagePicker _picker = ImagePicker();

  // ---------- 苹果健康同步状态 ----------
  static const String _kHealthEnabledKey = 'healthSyncEnabled';
  static const String _kSyncedMealsKey = 'syncedMealIds';
  final HealthService _health = HealthService();
  bool healthSyncEnabled = false;
  bool healthBusy = false;
  final Set<String> _syncedMealIds = {};
  bool _syncing = false;
  bool _syncQueued = false;

  Future<void> load() async {
    _photoDir = Directory('${(await getApplicationDocumentsDirectory()).path}/meal_photos');
    if (!await _photoDir.exists()) {
      await _photoDir.create(recursive: true);
    }

    goal = prefs.getDouble(_kGoalKey) ?? kDefaultGoal;
    healthSyncEnabled = prefs.getBool(_kHealthEnabledKey) ?? false;
    _syncedMealIds
      ..clear()
      ..addAll(prefs.getStringList(_kSyncedMealsKey) ?? const []);

    final rawHistory = prefs.getString(_kHistoryKey);
    if (rawHistory != null && rawHistory.isNotEmpty) {
      final list = jsonDecode(rawHistory) as List;
      history
        ..clear()
        ..addAll(list.whereType<Map>().map(
            (e) => MealRecord.fromJson(e.cast<String, dynamic>())));
    }

    final rawFoods = prefs.getString(_kFoodsKey);
    if (rawFoods != null && rawFoods.isNotEmpty) {
      final list = jsonDecode(rawFoods) as List;
      customFoods
        ..clear()
        ..addAll(list.whereType<Map>().map(
            (e) => Food.fromJson(e.cast<String, dynamic>())));
    }
    notifyListeners();
  }

  // ---------- 持久化 ----------
  void _saveHistory() {
    prefs.setString(
      _kHistoryKey,
      jsonEncode(history.map((e) => e.toJson()).toList()),
    );
  }

  void _saveFoods() {
    prefs.setString(
      _kFoodsKey,
      jsonEncode(customFoods.map((e) => e.toJson()).toList()),
    );
  }

  void _saveSyncedIds() {
    prefs.setStringList(_kSyncedMealsKey, _syncedMealIds.toList());
  }

  void setGoal(double v) {
    if (v <= 0) return;
    goal = v.roundToDouble();
    prefs.setDouble(_kGoalKey, goal);
    notifyListeners();
  }

  // ---------- 食物库 ----------
  List<Food> get allFoods => [...kFoods, ...customFoods];

  Food? findFood(String id) {
    for (final f in allFoods) {
      if (f.id == id) return f;
    }
    return null;
  }

  /// 新增或编辑自定义食物；返回保存后的食物
  Food upsertCustom({
    String? id,
    required String name,
    required String cat,
    required double kcal,
    required double p,
    required double f,
    required double c,
    required double gram,
    required String unitLabel,
  }) {
    final g = gram > 0 ? gram : 100.0;
    final label = unitLabel.isEmpty ? '一份' : unitLabel;
    final data = Food(
      id: id ?? 'custom_${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      cat: cat,
      kcal: round1(kcal),
      p: round1(p),
      f: round1(f),
      c: round1(c),
      gram: g,
      unitLabel: label,
      portion: '$label约${g.round()}g',
      custom: true,
    );

    final idx = customFoods.indexWhere((e) => e.id == id);
    if (idx >= 0) {
      customFoods[idx] = data;
    } else {
      customFoods.add(data);
    }
    _saveFoods();
    notifyListeners();
    return data;
  }

  void deleteCustom(String id) {
    customFoods.removeWhere((f) => f.id == id);
    for (final t in kMealTypes) {
      drafts[t.key]!.removeWhere((d) => d.id == id);
    }
    _saveFoods();
    notifyListeners();
  }

  // ---------- 餐区与草稿 ----------
  void switchMeal(String key) {
    if (key == mealType) return;
    mealType = key;
    notifyListeners();
  }

  List<MealRecord> todayRecords() {
    final tk = todayKey();
    return history.where((r) => dayKey(r.time) == tk).toList();
  }

  Nutrition savedTodayTotal() =>
      sumNutrition(todayRecords().map((r) => r.totals));

  Map<String, double> savedByMealToday() => mealSubtotals(todayRecords());

  DraftLine decorate(DraftItem d) {
    final food = findFood(d.id);
    final gram = toNumber(d.gramText);
    final nutr = food == null
        ? Nutrition.zero
        : nutritionAt(food, gram);
    final units = food == null
        ? const [PortionUnit('100g', 100)]
        : unitsOf(food);
    var active = '';
    for (final u in units) {
      if ((u.gram - gram).abs() < 0.001) active = u.label;
    }
    return DraftLine(
      draft: d,
      gram: gram,
      nutrition: nutr,
      units: units,
      activeUnit: active,
    );
  }

  List<DraftLine> linesOf(String key) =>
      drafts[key]!.map(decorate).toList();

  Nutrition draftTotal(String key) =>
      sumNutrition(linesOf(key).map((e) => e.nutrition));

  Nutrition allDraftTotal() {
    final all = <Nutrition>[];
    for (final t in kMealTypes) {
      all.addAll(linesOf(t.key).map((e) => e.nutrition));
    }
    return sumNutrition(all);
  }

  GoalView goalView() => buildGoal(savedTodayTotal(), allDraftTotal(), goal);

  double mealTabKcal(String key) {
    final saved = savedByMealToday()[key] ?? 0;
    return round1(saved + draftTotal(key).kcal);
  }

  void addFood(Food food) {
    final arr = drafts[mealType]!;
    final idx = arr.indexWhere((d) => d.id == food.id);
    if (idx >= 0) {
      final cur = toNumber(arr[idx].gramText);
      arr[idx] = arr[idx].copyWith(gramText: '${cur + food.gram}');
    } else {
      arr.add(DraftItem(
        uid: '${food.id}_${DateTime.now().microsecondsSinceEpoch}',
        id: food.id,
        name: food.name,
        gramText: '${food.gram.round()}',
      ));
    }
    notifyListeners();
  }

  void updateGram(String uid, String text) {
    final arr = drafts[mealType]!;
    final idx = arr.indexWhere((d) => d.uid == uid);
    if (idx >= 0) {
      arr[idx] = arr[idx].copyWith(gramText: text);
      notifyListeners();
    }
  }

  void stepGram(String uid, double delta) {
    final arr = drafts[mealType]!;
    final idx = arr.indexWhere((d) => d.uid == uid);
    if (idx >= 0) {
      final next = (toNumber(arr[idx].gramText) + delta).clamp(0, 100000);
      arr[idx] = arr[idx].copyWith(gramText: '${next.round()}');
      notifyListeners();
    }
  }

  void setGram(String uid, double gram) {
    final arr = drafts[mealType]!;
    final idx = arr.indexWhere((d) => d.uid == uid);
    if (idx >= 0) {
      arr[idx] = arr[idx].copyWith(gramText: '${gram.round()}');
      notifyListeners();
    }
  }

  void removeDraft(String uid) {
    drafts[mealType]!.removeWhere((d) => d.uid == uid);
    notifyListeners();
  }

  void clearDraft() {
    drafts[mealType]!.clear();
    notifyListeners();
  }

  Future<void> saveMeal() async {
    final key = mealType;
    final lines = linesOf(key);
    if (lines.isEmpty) return;

    final record = MealRecord(
      id: 'meal_${DateTime.now().millisecondsSinceEpoch}',
      time: DateTime.now().millisecondsSinceEpoch,
      mealType: key,
      image: photos[key] ?? '',
      items: lines
          .map((l) => MealItem(
                name: l.draft.name,
                gram: l.gram,
                kcal: l.nutrition.kcal,
                protein: l.nutrition.protein,
                fat: l.nutrition.fat,
                carb: l.nutrition.carb,
              ))
          .toList(),
      totals: sumNutrition(lines.map((e) => e.nutrition)),
    );

    history.insert(0, record);
    _saveHistory();

    drafts[key]!.clear();
    photos[key] = '';
    notifyListeners();

    // 开启自动同步时，后台把未同步餐次写入苹果健康
    _kickHealthSync();
  }

  // ---------- 餐食照片 ----------
  Future<String?> pickAndSavePhoto(ImageSource source) async {
    try {
      final x = await _picker.pickImage(source: source, imageQuality: 80);
      if (x == null) return null;
      final name = 'meal_${DateTime.now().millisecondsSinceEpoch}.jpg';
      await File(x.path).copy('${_photoDir.path}/$name');
      photos[mealType] = name;
      notifyListeners();
      return name;
    } catch (_) {
      return null;
    }
  }

  Future<void> removePhoto() async {
    final key = mealType;
    final stored = photos[key] ?? '';
    photos[key] = '';
    notifyListeners();
    final f = imageFile(stored);
    if (f != null && f.path.startsWith(_photoDir.path)) {
      try {
        await f.delete();
      } catch (_) {}
    }
  }

  /// 记录页删除整餐时，若照片在应用目录则删除文件
  Future<void> _deletePhotoFile(String stored) async {
    final f = imageFile(stored);
    if (f != null && f.path.startsWith(_photoDir.path)) {
      try {
        await f.delete();
      } catch (_) {}
    }
  }

  File? imageFile(String stored) {
    if (stored.isEmpty) return null;
    final absolute = File(stored);
    if (stored.contains('/') && absolute.existsSync()) return absolute;
    final f = File('${_photoDir.path}/$stored');
    return f.existsSync() ? f : null;
  }

  // ---------- 历史删除 ----------
  Future<void> deleteMeal(String id) async {
    final idx = history.indexWhere((r) => r.id == id);
    if (idx >= 0) {
      await _deletePhotoFile(history[idx].image);
      history.removeAt(idx);
      _syncedMealIds.remove(id);
      _saveHistory();
      _saveSyncedIds();
      notifyListeners();
    }
  }

  Future<void> clearHistory() async {
    for (final r in history) {
      await _deletePhotoFile(r.image);
    }
    history.clear();
    _syncedMealIds.clear();
    _saveHistory();
    _saveSyncedIds();
    notifyListeners();
  }

  // ---------- 苹果健康同步 ----------

  /// 尚未写入健康的餐次数（按餐 ID 去重）
  int get pendingHealthCount =>
      history.where((r) => !_syncedMealIds.contains(r.id)).length;

  /// 打开/关闭自动同步。打开时先请求授权，被拒绝则保持关闭并返回 false。
  Future<bool> setHealthSync(bool enable) async {
    if (!enable) {
      healthSyncEnabled = false;
      await prefs.setBool(_kHealthEnabledKey, false);
      notifyListeners();
      return true;
    }

    final granted = await _health.requestWritePermission();
    if (!granted) return false;

    healthSyncEnabled = true;
    await prefs.setBool(_kHealthEnabledKey, true);
    notifyListeners();
    return true;
  }

  /// 保存餐次后的后台触发；若正在同步则标记结束后再补跑一次。
  void _kickHealthSync() {
    if (!healthSyncEnabled) return;
    if (_syncing) {
      _syncQueued = true;
      return;
    }
    syncPendingMeals();
  }

  /// 把所有未同步餐次按时间顺序写入健康。
  /// 返回 {success, failed, denied}。
  Future<Map<String, dynamic>> syncPendingMeals() async {
    if (!_health.isSupported) {
      return const {'success': 0, 'failed': 0, 'denied': true};
    }
    if (_syncing) {
      return const {'success': 0, 'failed': 0, 'denied': false};
    }

    // 手动点“立即同步”且开关未开时，先请求一次授权
    if (!healthSyncEnabled) {
      final granted = await _health.requestWritePermission();
      if (!granted) {
        return const {'success': 0, 'failed': 0, 'denied': true};
      }
      healthSyncEnabled = true;
      await prefs.setBool(_kHealthEnabledKey, true);
    }

    _syncing = true;
    healthBusy = true;
    notifyListeners();

    var success = 0;
    var failed = 0;
    try {
      final pending = history
          .where((r) => !_syncedMealIds.contains(r.id))
          .toList()
        ..sort((a, b) => a.time.compareTo(b.time));

      for (final r in pending) {
        final ok = await _health.writeMeal(r);
        if (ok) {
          _syncedMealIds.add(r.id);
          success++;
        } else {
          failed++;
        }
      }
      _saveSyncedIds();
    } finally {
      _syncing = false;
      healthBusy = false;
      notifyListeners();
    }

    if (_syncQueued) {
      _syncQueued = false;
      syncPendingMeals();
    }

    return {'success': success, 'failed': failed, 'denied': false};
  }

  // ---------- 备份 / 恢复 ----------
  Map<String, dynamic> _currentBackupData() => {
        'mealHistory': history.map((e) => e.toJson()).toList(),
        'customFoods': customFoods.map((e) => e.toJson()).toList(),
        'dailyGoal': goal,
      };

  Future<void> shareBackupFile() async {
    final data = _currentBackupData();
    final obj = backup.buildBackup(
      mealHistory: (data['mealHistory'] as List).cast<Map<String, dynamic>>(),
      customFoods: (data['customFoods'] as List).cast<Map<String, dynamic>>(),
      dailyGoal: goal,
    );
    // 额外携带已同步健康的餐次 ID，换机同 Apple ID 恢复后避免重复写入
    (obj['data'] as Map<String, dynamic>)['syncedMealIds'] =
        _syncedMealIds.toList();

    final dir = await getTemporaryDirectory();
    final path = '${dir.path}/food-calorie-backup-${backup.fileStamp()}.json';
    final f = File(path);
    await f.writeAsString(const JsonEncoder.withIndent('  ').convert(obj));
    await Share.shareXFiles(
      [XFile(path, mimeType: 'application/json')],
      text: '食物热量记录备份',
    );
  }

  /// 选择并解析备份文件，返回原始 JSON；用户取消返回 null。
  Future<Map<String, dynamic>?> pickBackupFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
      withData: false,
    );
    final path = result?.files.single.path;
    if (path == null) return null;
    final text = await File(path).readAsString();
    final decoded = jsonDecode(text);
    if (decoded is Map) return decoded.cast<String, dynamic>();
    throw const FormatException('备份内容不是有效 JSON 对象');
  }

  /// 校验通过后合并导入
  backup.BackupMerge applyImport(Map<String, dynamic> backupObj) {
    final merged = backup.mergeBackup(
      currentMeals: history.map((e) => e.toJson()).toList(),
      currentFoods: customFoods.map((e) => e.toJson()).toList(),
      currentGoal: goal,
      backup: backupObj,
    );

    history
      ..clear()
      ..addAll(merged.mealHistory.map(
          (m) => MealRecord.fromJson(m.cast<String, dynamic>())));
    customFoods
      ..clear()
      ..addAll(merged.customFoods.map(
          (m) => Food.fromJson(m.cast<String, dynamic>())));
    goal = merged.dailyGoal;

    for (final t in kMealTypes) {
      drafts[t.key]!.clear();
      photos[t.key] = '';
    }

    // 合并备份中的健康同步标记（旧备份无此字段则忽略）
    final data = backupObj['data'];
    if (data is Map && data['syncedMealIds'] is List) {
      _syncedMealIds
          .addAll((data['syncedMealIds'] as List).map((e) => e.toString()));
    }

    _saveHistory();
    _saveFoods();
    _saveSyncedIds();
    prefs.setDouble(_kGoalKey, goal);
    notifyListeners();
    return merged;
  }
}

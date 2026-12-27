import '../data/foods.dart';

const double kDefaultGoal = 2000;
const double kKcalToKj = 4.184;

class MealType {
  final String key;
  final String name;
  final String emoji;
  const MealType(this.key, this.name, this.emoji);
}

const List<MealType> kMealTypes = [
  MealType('breakfast', '早餐', '🌅'),
  MealType('lunch', '午餐', '☀️'),
  MealType('dinner', '晚餐', '🌙'),
  MealType('snack', '加餐', '🍪'),
];

const Map<String, MealType> kMealMeta = {
  'breakfast': MealType('breakfast', '早餐', '🌅'),
  'lunch': MealType('lunch', '午餐', '☀️'),
  'dinner': MealType('dinner', '晚餐', '🌙'),
  'snack': MealType('snack', '加餐', '🍪'),
  'other': MealType('other', '未分类', '🍽️'),
};

MealType mealMeta(String? key) => kMealMeta[key] ?? kMealMeta['other']!;

/// 营养合计
class Nutrition {
  final double kcal;
  final double protein;
  final double fat;
  final double carb;

  const Nutrition({
    this.kcal = 0,
    this.protein = 0,
    this.fat = 0,
    this.carb = 0,
  });

  static const zero = Nutrition();

  Nutrition operator +(Nutrition o) => Nutrition(
        kcal: kcal + o.kcal,
        protein: protein + o.protein,
        fat: fat + o.fat,
        carb: carb + o.carb,
      );

  Map<String, dynamic> toJson() => {
        'kcal': kcal,
        'protein': protein,
        'fat': fat,
        'carb': carb,
      };

  factory Nutrition.fromJson(Map<String, dynamic>? j) {
    if (j == null) return Nutrition.zero;
    return Nutrition(
      kcal: _d(j['kcal']),
      protein: _d(j['protein']),
      fat: _d(j['fat']),
      carb: _d(j['carb']),
    );
  }
}

/// 已保存餐次中的单个食物
class MealItem {
  final String name;
  final double gram;
  final double kcal;
  final double protein;
  final double fat;
  final double carb;

  const MealItem({
    required this.name,
    required this.gram,
    required this.kcal,
    required this.protein,
    required this.fat,
    required this.carb,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'gram': gram,
        'kcal': kcal,
        'protein': protein,
        'fat': fat,
        'carb': carb,
      };

  factory MealItem.fromJson(Map<String, dynamic> j) => MealItem(
        name: (j['name'] ?? '').toString(),
        gram: _d(j['gram']),
        kcal: _d(j['kcal']),
        protein: _d(j['protein']),
        fat: _d(j['fat']),
        carb: _d(j['carb']),
      );
}

/// 一条已保存餐次
class MealRecord {
  final String id;
  final int time;
  final String mealType;
  final String image;
  final List<MealItem> items;
  final Nutrition totals;

  const MealRecord({
    required this.id,
    required this.time,
    required this.mealType,
    required this.image,
    required this.items,
    required this.totals,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'time': time,
        'mealType': mealType,
        'image': image,
        'items': items.map((e) => e.toJson()).toList(),
        'totals': totals.toJson(),
      };

  factory MealRecord.fromJson(Map<String, dynamic> j) => MealRecord(
        id: (j['id'] ?? '').toString(),
        time: (j['time'] is num) ? (j['time'] as num).toInt() : DateTime.now().millisecondsSinceEpoch,
        mealType: (j['mealType'] ?? 'other').toString(),
        image: (j['image'] ?? '').toString(),
        items: ((j['items'] as List?) ?? [])
            .whereType<Map>()
            .map((e) => MealItem.fromJson(e.cast<String, dynamic>()))
            .toList(),
        totals: Nutrition.fromJson((j['totals'] as Map?)?.cast<String, dynamic>()),
      );
}

/// 首页正在编辑的草稿项（克数为文本，允许输入中间态）
class DraftItem {
  final String uid;
  final String id;
  final String name;
  final String gramText;

  const DraftItem({
    required this.uid,
    required this.id,
    required this.name,
    required this.gramText,
  });

  DraftItem copyWith({String? gramText}) => DraftItem(
        uid: uid,
        id: id,
        name: name,
        gramText: gramText ?? this.gramText,
      );
}

/// 草稿项结合食物库计算后的展示行
class DraftLine {
  final DraftItem draft;
  final double gram;
  final Nutrition nutrition;
  final List<PortionUnit> units;
  final String activeUnit;

  const DraftLine({
    required this.draft,
    required this.gram,
    required this.nutrition,
    required this.units,
    required this.activeUnit,
  });
}

class PortionUnit {
  final String label;
  final double gram;
  const PortionUnit(this.label, this.gram);
}

double _d(dynamic v) {
  if (v is num) return v.toDouble();
  return double.tryParse('$v') ?? 0;
}

/// 与小程序 toNumber 一致：无法解析或 <=0 均为 0
double toNumber(dynamic v) {
  final n = _d(v);
  return n > 0 ? n : 0;
}

double round1(double n) => (n * 10).round() / 10;

/// 整数不带 .0，非整数保留 1 位
String fmt1(double n) {
  final r = round1(n);
  if (r == r.roundToDouble()) return r.toInt().toString();
  return r.toStringAsFixed(1);
}

String _pad2(int n) => n < 10 ? '0$n' : '$n';

String dayKeyFromDate(DateTime d) =>
    '${d.year}-${_pad2(d.month)}-${_pad2(d.day)}';

String dayKey(int ms) => dayKeyFromDate(DateTime.fromMillisecondsSinceEpoch(ms));

String todayKey() => dayKeyFromDate(DateTime.now());

String formatTime(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  return '${dayKeyFromDate(d)} ${_pad2(d.hour)}:${_pad2(d.minute)}';
}

String formatHM(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  return '${_pad2(d.hour)}:${_pad2(d.minute)}';
}

String guessMealType([int? ms]) {
  final h = DateTime.fromMillisecondsSinceEpoch(ms ?? DateTime.now().millisecondsSinceEpoch).hour;
  if (h >= 5 && h < 10) return 'breakfast';
  if (h >= 10 && h < 14) return 'lunch';
  if (h >= 17 && h < 21) return 'dinner';
  return 'snack';
}

Nutrition nutritionAt(Food f, double gram) {
  final ratio = toNumber(gram) / 100;
  return Nutrition(
    kcal: round1(f.kcal * ratio),
    protein: round1(f.p * ratio),
    fat: round1(f.f * ratio),
    carb: round1(f.c * ratio),
  );
}

Nutrition sumNutrition(Iterable<Nutrition> items) {
  var t = Nutrition.zero;
  for (final n in items) {
    t = t + n;
  }
  return Nutrition(
    kcal: round1(t.kcal),
    protein: round1(t.protein),
    fat: round1(t.fat),
    carb: round1(t.carb),
  );
}

List<PortionUnit> unitsOf(Food f) {
  final units = <PortionUnit>[const PortionUnit('100g', 100)];
  final g = f.gram;
  if (g > 0 && (g != 100 || f.unitLabel.isNotEmpty)) {
    units.add(PortionUnit(f.displayUnit, g));
  }
  return units;
}

class GoalView {
  final Nutrition totals;
  final double goal;
  final double percent;
  final bool over;
  final double remain;
  const GoalView({
    required this.totals,
    required this.goal,
    required this.percent,
    required this.over,
    required this.remain,
  });
}

GoalView buildGoal(Nutrition saved, Nutrition editing, double goal) {
  final totals = sumNutrition([saved, editing]);
  final g = goal > 0 ? goal : kDefaultGoal;
  final percent = g > 0 ? round1((totals.kcal / g * 100).clamp(0, 100).toDouble()) : 0.0;
  final over = totals.kcal > g;
  final remain = round1(g - totals.kcal);
  return GoalView(totals: totals, goal: g, percent: percent, over: over, remain: remain);
}

/// 今日各餐已保存热量
Map<String, double> mealSubtotals(List<MealRecord> meals) {
  final result = {for (final t in kMealTypes) t.key: 0.0};
  for (final m in meals) {
    if (result.containsKey(m.mealType)) {
      result[m.mealType] = result[m.mealType]! + m.totals.kcal;
    }
  }
  result.updateAll((k, v) => round1(v));
  return result;
}

String dayLabel(String key) {
  final today = todayKey();
  if (key == today) return '今天';
  final yest = DateTime.now().subtract(const Duration(days: 1));
  if (key == dayKeyFromDate(yest)) return '昨天';
  final parts = key.split('-');
  final y = int.parse(parts[0]);
  final m = int.parse(parts[1]);
  final d = int.parse(parts[2]);
  if (y == DateTime.now().year) return '$m月$d日';
  return '$y年$m月$d日';
}

class DayGroup {
  final String key;
  final String label;
  final Nutrition total;
  final List<MealRecord> meals;
  DayGroup({required this.key, required this.label, required this.total, required this.meals});
}

List<DayGroup> groupByDay(List<MealRecord> records) {
  final sorted = [...records]..sort((a, b) => b.time.compareTo(a.time));
  final mealsByDay = <String, List<MealRecord>>{};
  final totalsByDay = <String, Nutrition>{};
  for (final r in sorted) {
    final key = dayKey(r.time);
    mealsByDay.putIfAbsent(key, () => <MealRecord>[]).add(r);
    totalsByDay[key] = (totalsByDay[key] ?? Nutrition.zero) + r.totals;
  }
  final groups = <DayGroup>[];
  for (final key in mealsByDay.keys) {
    groups.add(DayGroup(
      key: key,
      label: dayLabel(key),
      total: sumNutrition([totalsByDay[key]!]),
      meals: mealsByDay[key]!,
    ));
  }
  return groups;
}

List<String> lastNDays(int n) {
  final base = DateTime.now();
  final arr = <String>[];
  for (var i = n - 1; i >= 0; i--) {
    final d = DateTime(base.year, base.month, base.day - i);
    arr.add(dayKeyFromDate(d));
  }
  return arr;
}

class DayTotal {
  final String key;
  final String label;
  final Nutrition total;
  final bool hasRecord;
  final String status; // none/meet/over/under
  DayTotal({
    required this.key,
    required this.label,
    required this.total,
    required this.hasRecord,
    required this.status,
  });
}

List<DayTotal> dailyTotals(List<MealRecord> records, int n, double goal) {
  final g = goal > 0 ? goal : kDefaultGoal;
  final keys = lastNDays(n);
  final map = <String, Nutrition>{};
  for (final r in records) {
    final k = dayKey(r.time);
    if (!keys.contains(k)) continue;
    map[k] = (map[k] ?? Nutrition.zero) + r.totals;
  }

  return List.generate(keys.length, (idx) {
    final k = keys[idx];
    final total = sumNutrition([map[k] ?? Nutrition.zero]);
    final has = map.containsKey(k);
    var status = 'none';
    if (has) {
      if (total.kcal > g) {
        status = 'over';
      } else if (total.kcal >= g * 0.9) {
        status = 'meet';
      } else {
        status = 'under';
      }
    }
    final parts = k.split('-');
    return DayTotal(
      key: k,
      label: '${int.parse(parts[1])}/${int.parse(parts[2])}',
      total: total,
      hasRecord: has,
      status: status,
    );
  });
}

class MealDist {
  final String key;
  final String name;
  final String emoji;
  final double kcal;
  final double percent;
  MealDist({
    required this.key,
    required this.name,
    required this.emoji,
    required this.kcal,
    required this.percent,
  });
}

class PeriodStats {
  final List<DayTotal> days;
  final double goal;
  final double totalKcal;
  final Nutrition totalMacro;
  final double avgKcal;
  final int recordedDays;
  final int meetDays;
  final int overDays;
  final int underDays;
  final List<MealDist> mealDist;
  final double maxKcal;
  final double goalLinePercent;

  PeriodStats({
    required this.days,
    required this.goal,
    required this.totalKcal,
    required this.totalMacro,
    required this.avgKcal,
    required this.recordedDays,
    required this.meetDays,
    required this.overDays,
    required this.underDays,
    required this.mealDist,
    required this.maxKcal,
    required this.goalLinePercent,
  });
}

PeriodStats periodStats(List<MealRecord> records, int n, double goal) {
  final g = goal > 0 ? goal : kDefaultGoal;
  final days = dailyTotals(records, n, g);
  final recorded = days.where((d) => d.hasRecord).toList();
  final totalMacro = sumNutrition(recorded.map((d) => d.total));

  int countStatus(String s) => recorded.where((d) => d.status == s).length;

  final keySet = days.map((d) => d.key).toSet();
  final distMap = {for (final t in kMealTypes) t.key: 0.0};
  for (final r in records) {
    if (!keySet.contains(dayKey(r.time))) continue;
    // 旧的未分类记录并入加餐
    final k = distMap.containsKey(r.mealType) ? r.mealType : 'snack';
    distMap[k] = distMap[k]! + r.totals.kcal;
  }

  final mealDist = kMealTypes.map((t) {
    final kcal = round1(distMap[t.key]!);
    return MealDist(
      key: t.key,
      name: t.name,
      emoji: t.emoji,
      kcal: kcal,
      percent: totalMacro.kcal > 0 ? round1(kcal / totalMacro.kcal * 100) : 0,
    );
  }).toList();

  final dayMax = <double>[g, 1, ...days.map((d) => d.total.kcal)]
      .reduce((a, b) => a > b ? a : b);

  return PeriodStats(
    days: days,
    goal: g,
    totalKcal: totalMacro.kcal,
    totalMacro: totalMacro,
    avgKcal: recorded.isEmpty ? 0 : round1(totalMacro.kcal / recorded.length),
    recordedDays: recorded.length,
    meetDays: countStatus('meet'),
    overDays: countStatus('over'),
    underDays: countStatus('under'),
    mealDist: mealDist,
    maxKcal: round1(dayMax),
    goalLinePercent: round1(g / dayMax * 100),
  );
}

String _trimNumber(double x, int digits) {
  final p = _pow10(digits);
  var s = ((x * p).round() / p).toStringAsFixed(digits);
  if (s.contains('.')) {
    s = s.replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
  }
  return s;
}

double _pow10(int n) {
  var r = 1.0;
  for (var i = 0; i < n; i++) {
    r *= 10;
  }
  return r;
}

/// 千焦/千卡换算：from = kcal | kj；返回文本（空输入为空串）
({String kcal, String kj}) convertEnergy(String raw, String from) {
  final n = double.tryParse(raw.trim());
  if (raw.trim().isEmpty || n == null) return (kcal: '', kj: '');
  double kcal;
  if (from == 'kj') {
    kcal = n / kKcalToKj;
  } else {
    kcal = n;
  }
  return (
    kcal: _trimNumber(kcal, 3),
    kj: _trimNumber(kcal * kKcalToKj, 3),
  );
}

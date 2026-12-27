/// 内置常见食物营养数据（每 100g 近似值），与小程序版保持一致。
class Food {
  final String id;
  final String name;
  final String cat;
  final double kcal;
  final double p;
  final double f;
  final double c;
  final double gram;
  final String unitLabel;
  final String portion;
  final bool custom;

  const Food({
    required this.id,
    required this.name,
    required this.cat,
    required this.kcal,
    required this.p,
    required this.f,
    required this.c,
    required this.gram,
    this.unitLabel = '',
    this.portion = '',
    this.custom = false,
  });

  String get displayUnit => unitLabel.isEmpty ? '一份' : unitLabel;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'cat': cat,
        'kcal': kcal,
        'p': p,
        'f': f,
        'c': c,
        'gram': gram,
        'unitLabel': unitLabel,
        'portion': portion,
        'custom': custom,
      };

  factory Food.fromJson(Map<String, dynamic> j) => Food(
        id: (j['id'] ?? '').toString(),
        name: (j['name'] ?? '').toString(),
        cat: (j['cat'] ?? 'snack').toString(),
        kcal: _d(j['kcal']),
        p: _d(j['p']),
        f: _d(j['f']),
        c: _d(j['c']),
        gram: _d(j['gram']) <= 0 ? 100 : _d(j['gram']),
        unitLabel: (j['unitLabel'] ?? '').toString(),
        portion: (j['portion'] ?? '').toString(),
        custom: j['custom'] == true,
      );

  Food copyWith({
    String? name,
    String? cat,
    double? kcal,
    double? p,
    double? f,
    double? c,
    double? gram,
    String? unitLabel,
    String? portion,
  }) =>
      Food(
        id: id,
        name: name ?? this.name,
        cat: cat ?? this.cat,
        kcal: kcal ?? this.kcal,
        p: p ?? this.p,
        f: f ?? this.f,
        c: c ?? this.c,
        gram: gram ?? this.gram,
        unitLabel: unitLabel ?? this.unitLabel,
        portion: portion ?? this.portion,
        custom: custom,
      );

  static double _d(dynamic v) {
    if (v is num) return v.toDouble();
    return double.tryParse('$v') ?? 0;
  }
}

const List<Map<String, String>> kCategories = [
  {'key': 'all', 'name': '全部'},
  {'key': 'staple', 'name': '主食谷薯'},
  {'key': 'meat', 'name': '肉蛋奶豆'},
  {'key': 'veg', 'name': '蔬菜菌藻'},
  {'key': 'fruit', 'name': '水果'},
  {'key': 'snack', 'name': '零食饮料'},
];

const List<Map<String, String>> kFormCategories = [
  {'key': 'staple', 'name': '主食谷薯'},
  {'key': 'meat', 'name': '肉蛋奶豆'},
  {'key': 'veg', 'name': '蔬菜菌藻'},
  {'key': 'fruit', 'name': '水果'},
  {'key': 'snack', 'name': '零食饮料'},
];

const List<Food> kFoods = [
  // —— 主食谷薯 ——
  Food(id: 'rice', name: '米饭(熟)', cat: 'staple', kcal: 116, p: 2.6, f: 0.3, c: 25.9, gram: 150, portion: '1碗约150g'),
  Food(id: 'porridge', name: '白粥', cat: 'staple', kcal: 46, p: 1.1, f: 0.1, c: 10.0, gram: 250, portion: '1碗约250g'),
  Food(id: 'noodle', name: '面条(煮)', cat: 'staple', kcal: 110, p: 3.5, f: 0.6, c: 24.2, gram: 200, portion: '1碗约200g'),
  Food(id: 'bun', name: '馒头', cat: 'staple', kcal: 223, p: 7.0, f: 1.1, c: 47.0, gram: 100, portion: '1个约100g'),
  Food(id: 'meatbun', name: '肉包子', cat: 'staple', kcal: 227, p: 9.0, f: 8.0, c: 30.0, gram: 80, portion: '1个约80g'),
  Food(id: 'friedrice', name: '蛋炒饭', cat: 'staple', kcal: 174, p: 5.5, f: 6.0, c: 25.0, gram: 250, portion: '1份约250g'),
  Food(id: 'youtiao', name: '油条', cat: 'staple', kcal: 388, p: 6.9, f: 17.6, c: 51.0, gram: 60, portion: '1根约60g'),
  Food(id: 'bread', name: '白面包', cat: 'staple', kcal: 313, p: 8.3, f: 5.1, c: 58.6, gram: 40, portion: '1片约40g'),
  Food(id: 'wholewheat', name: '全麦面包', cat: 'staple', kcal: 246, p: 9.0, f: 3.4, c: 45.0, gram: 40, portion: '1片约40g'),
  Food(id: 'oat', name: '燕麦片(干)', cat: 'staple', kcal: 367, p: 15.0, f: 6.7, c: 61.6, gram: 40, portion: '1份约40g'),
  Food(id: 'sweetpotato', name: '红薯', cat: 'staple', kcal: 86, p: 1.6, f: 0.1, c: 20.1, gram: 150, portion: '1个约150g'),
  Food(id: 'corn', name: '玉米(鲜)', cat: 'staple', kcal: 112, p: 4.0, f: 1.2, c: 22.8, gram: 150, portion: '1根可食约150g'),
  Food(id: 'potato', name: '土豆', cat: 'staple', kcal: 77, p: 2.0, f: 0.2, c: 17.2, gram: 150, portion: '1个约150g'),

  // —— 肉蛋奶豆 ——
  Food(id: 'chickenbreast', name: '鸡胸肉', cat: 'meat', kcal: 133, p: 19.4, f: 5.0, c: 2.5, gram: 100, portion: '1块约100g'),
  Food(id: 'chickenleg', name: '鸡腿', cat: 'meat', kcal: 181, p: 16.0, f: 13.0, c: 0.0, gram: 120, portion: '1只约120g'),
  Food(id: 'porklean', name: '猪瘦肉', cat: 'meat', kcal: 143, p: 20.3, f: 6.2, c: 1.5, gram: 100, portion: '1份约100g'),
  Food(id: 'beeflean', name: '牛瘦肉', cat: 'meat', kcal: 106, p: 20.2, f: 2.3, c: 1.2, gram: 100, portion: '1份约100g'),
  Food(id: 'salmon', name: '三文鱼', cat: 'meat', kcal: 139, p: 17.2, f: 7.8, c: 0.0, gram: 100, portion: '1块约100g'),
  Food(id: 'shrimp', name: '虾', cat: 'meat', kcal: 93, p: 18.6, f: 0.8, c: 2.8, gram: 100, portion: '约10只100g'),
  Food(id: 'tuna', name: '金枪鱼(水浸)', cat: 'meat', kcal: 105, p: 23.0, f: 0.8, c: 0.0, gram: 80, portion: '1罐约80g'),
  Food(id: 'ham', name: '火腿肠', cat: 'meat', kcal: 212, p: 14.0, f: 14.0, c: 8.0, gram: 50, portion: '1根约50g'),
  Food(id: 'egg', name: '鸡蛋', cat: 'meat', kcal: 144, p: 13.3, f: 8.8, c: 2.8, gram: 50, portion: '1个约50g'),
  Food(id: 'eggwhite', name: '鸡蛋白', cat: 'meat', kcal: 60, p: 11.6, f: 0.1, c: 3.1, gram: 33, portion: '1个约33g'),
  Food(id: 'milk', name: '全脂牛奶', cat: 'meat', kcal: 54, p: 3.0, f: 3.2, c: 3.4, gram: 250, portion: '1盒约250ml'),
  Food(id: 'yogurt', name: '无糖酸奶', cat: 'meat', kcal: 72, p: 2.5, f: 2.7, c: 9.3, gram: 150, portion: '1杯约150g'),
  Food(id: 'soymilk', name: '无糖豆浆', cat: 'meat', kcal: 31, p: 3.0, f: 1.6, c: 1.2, gram: 300, portion: '1杯约300ml'),
  Food(id: 'tofu', name: '北豆腐', cat: 'meat', kcal: 98, p: 12.2, f: 4.8, c: 2.0, gram: 150, portion: '1块约150g'),

  // —— 蔬菜菌藻 ——
  Food(id: 'broccoli', name: '西兰花', cat: 'veg', kcal: 36, p: 4.1, f: 0.6, c: 4.3, gram: 150, portion: '1份约150g'),
  Food(id: 'tomato', name: '番茄', cat: 'veg', kcal: 20, p: 0.9, f: 0.2, c: 4.0, gram: 150, portion: '1个约150g'),
  Food(id: 'cucumber', name: '黄瓜', cat: 'veg', kcal: 16, p: 0.8, f: 0.2, c: 2.9, gram: 150, portion: '1根约150g'),
  Food(id: 'lettuce', name: '生菜', cat: 'veg', kcal: 15, p: 1.4, f: 0.2, c: 2.0, gram: 100, portion: '1份约100g'),
  Food(id: 'cabbage', name: '大白菜', cat: 'veg', kcal: 17, p: 1.5, f: 0.1, c: 3.2, gram: 200, portion: '1份约200g'),
  Food(id: 'spinach', name: '菠菜', cat: 'veg', kcal: 28, p: 2.6, f: 0.3, c: 4.5, gram: 150, portion: '1份约150g'),
  Food(id: 'carrot', name: '胡萝卜', cat: 'veg', kcal: 39, p: 1.0, f: 0.2, c: 8.8, gram: 100, portion: '1根约100g'),
  Food(id: 'pepper', name: '青椒', cat: 'veg', kcal: 22, p: 1.0, f: 0.2, c: 5.4, gram: 100, portion: '1个约100g'),
  Food(id: 'eggplant', name: '茄子', cat: 'veg', kcal: 23, p: 1.1, f: 0.2, c: 4.9, gram: 150, portion: '1根约150g'),
  Food(id: 'mushroom', name: '香菇(鲜)', cat: 'veg', kcal: 26, p: 2.2, f: 0.3, c: 5.2, gram: 100, portion: '1份约100g'),

  // —— 水果 ——
  Food(id: 'apple', name: '苹果', cat: 'fruit', kcal: 53, p: 0.2, f: 0.2, c: 13.5, gram: 200, portion: '1个约200g'),
  Food(id: 'banana', name: '香蕉', cat: 'fruit', kcal: 93, p: 1.4, f: 0.2, c: 22.0, gram: 120, portion: '1根约120g'),
  Food(id: 'orange', name: '橙子', cat: 'fruit', kcal: 48, p: 0.8, f: 0.2, c: 11.1, gram: 150, portion: '1个约150g'),
  Food(id: 'watermelon', name: '西瓜', cat: 'fruit', kcal: 31, p: 0.6, f: 0.1, c: 7.6, gram: 300, portion: '1块约300g'),
  Food(id: 'grape', name: '葡萄', cat: 'fruit', kcal: 44, p: 0.5, f: 0.2, c: 10.3, gram: 100, portion: '约15颗100g'),
  Food(id: 'strawberry', name: '草莓', cat: 'fruit', kcal: 32, p: 1.0, f: 0.2, c: 7.1, gram: 150, portion: '约10颗150g'),
  Food(id: 'pear', name: '梨', cat: 'fruit', kcal: 51, p: 0.3, f: 0.1, c: 13.3, gram: 200, portion: '1个约200g'),
  Food(id: 'mango', name: '芒果', cat: 'fruit', kcal: 35, p: 0.6, f: 0.2, c: 8.3, gram: 150, portion: '1个约150g'),
  Food(id: 'blueberry', name: '蓝莓', cat: 'fruit', kcal: 57, p: 0.7, f: 0.3, c: 14.5, gram: 100, portion: '1盒约100g'),
  Food(id: 'avocado', name: '牛油果', cat: 'fruit', kcal: 171, p: 2.0, f: 15.3, c: 7.5, gram: 100, portion: '半个约100g'),

  // —— 零食饮料 ——
  Food(id: 'peanut', name: '花生(生)', cat: 'snack', kcal: 574, p: 24.8, f: 44.3, c: 21.7, gram: 30, portion: '1小把约30g'),
  Food(id: 'walnut', name: '核桃(干)', cat: 'snack', kcal: 646, p: 14.9, f: 58.8, c: 19.1, gram: 15, portion: '2个仁约15g'),
  Food(id: 'cashew', name: '腰果', cat: 'snack', kcal: 559, p: 17.0, f: 36.7, c: 41.6, gram: 30, portion: '1小把约30g'),
  Food(id: 'chips', name: '薯片', cat: 'snack', kcal: 536, p: 7.0, f: 35.0, c: 50.0, gram: 70, portion: '1包约70g'),
  Food(id: 'chocolate', name: '黑巧克力', cat: 'snack', kcal: 586, p: 4.9, f: 40.0, c: 53.0, gram: 40, portion: '半板约40g'),
  Food(id: 'cookie', name: '饼干', cat: 'snack', kcal: 433, p: 9.0, f: 12.0, c: 72.0, gram: 50, portion: '1小包约50g'),
  Food(id: 'cake', name: '奶油蛋糕', cat: 'snack', kcal: 347, p: 7.0, f: 15.0, c: 48.0, gram: 100, portion: '1块约100g'),
  Food(id: 'icecream', name: '冰淇淋', cat: 'snack', kcal: 207, p: 3.5, f: 11.0, c: 24.0, gram: 80, portion: '1球约80g'),
  Food(id: 'cola', name: '可乐', cat: 'snack', kcal: 43, p: 0.0, f: 0.0, c: 10.8, gram: 500, portion: '1瓶约500ml'),
  Food(id: 'milktea', name: '含糖奶茶', cat: 'snack', kcal: 90, p: 1.5, f: 3.0, c: 14.0, gram: 500, portion: '1大杯约500ml'),
  Food(id: 'orangejuice', name: '橙汁饮料', cat: 'snack', kcal: 45, p: 0.2, f: 0.0, c: 11.0, gram: 300, portion: '1瓶约300ml'),
  Food(id: 'beer', name: '啤酒', cat: 'snack', kcal: 32, p: 0.4, f: 0.0, c: 3.5, gram: 500, portion: '1瓶约500ml'),
];

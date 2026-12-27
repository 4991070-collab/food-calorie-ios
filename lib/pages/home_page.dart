import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../core/nutrition.dart';
import '../data/foods.dart';
import '../state/app_store.dart';
import '../widgets/common.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String keyword = '';
  String activeCat = 'all';

  // 千焦 / 千卡输入文本（保留输入中间态）
  String convKj = '';
  String convKcal = '';

  Future<void> _editGoal(AppStore store) async {
    final controller = TextEditingController(text: fmt1(store.goal));
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('设置每日热量目标'),
        content: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(hintText: '如 2000', suffixText: 'kcal'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: kPrimary),
            child: const Text('保存'),
          ),
        ],
      ),
    );
    if (ok == true) {
      final v = double.tryParse(controller.text.trim());
      if (v != null && v > 0) {
        store.setGoal(v);
      } else if (mounted) {
        showToast(context, '请输入大于 0 的数字');
      }
    }
  }

  Future<void> _pickPhoto(AppStore store) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('拍照'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('从相册选择'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    final name = await store.pickAndSavePhoto(source);
    if (name == null && mounted) {
      showToast(context, '未选择图片或保存失败');
    }
  }

  void _fillToday(AppStore store) {
    final v = store.goalView().totals.kcal;
    if (v <= 0) {
      showToast(context, '今日还没有热量数据');
      return;
    }
    final r = convertEnergy(fmt1(v), 'kcal');
    setState(() {
      convKcal = r.kcal;
      convKj = r.kj;
    });
  }

  Future<void> _openForm(AppStore store, {Food? editing}) async {
    final saved = await showModalBottomSheet<Food>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => FoodFormSheet(editing: editing),
    );
    if (saved != null) {
      if (editing == null) {
        store.addFood(saved);
        if (mounted) {
          showToast(context, '已加入${mealMeta(store.mealType).name} · ${saved.name}');
        }
      } else if (mounted) {
        showToast(context, '已保存修改');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final goalView = store.goalView();
    final mealKey = store.mealType;
    final meta = mealMeta(mealKey);
    final lines = store.linesOf(mealKey);
    final draftTotal = store.draftTotal(mealKey);
    final savedKcal = store.savedByMealToday()[mealKey] ?? 0;
    final photoPath = store.photos[mealKey] ?? '';
    final photoFile = store.imageFile(photoPath);

    final kw = keyword.trim().toLowerCase();
    final foods = store.allFoods.where((f) {
      final matchCat = activeCat == 'all' || f.cat == activeCat;
      final matchKw = kw.isEmpty || f.name.toLowerCase().contains(kw);
      return matchCat && matchKw;
    }).toList();

    return Container(
      color: kPageBg,
      child: ListView(
        padding: const EdgeInsets.only(top: 12, bottom: 24),
        children: [
          // ===== 目标卡 =====
          Container(
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFF8A4C), kPrimary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text('今日摄入',
                        style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => _editGoal(store),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text('目标 ${fmt1(store.goal)} kcal · 调整',
                            style: const TextStyle(color: Colors.white, fontSize: 12)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(fmt1(goalView.totals.kcal),
                        style: const TextStyle(color: Colors.white, fontSize: 44, fontWeight: FontWeight.w800)),
                    const SizedBox(width: 6),
                    Text('/ ${fmt1(goalView.goal)} kcal',
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 15)),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        goalView.over
                            ? '已超出 ${fmt1(-goalView.remain)} kcal'
                            : '还可摄入 ${fmt1(goalView.remain)} kcal',
                        style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: (goalView.percent / 100).clamp(0, 1).toDouble(),
                    minHeight: 10,
                    backgroundColor: Colors.white.withValues(alpha: 0.28),
                    valueColor: const AlwaysStoppedAnimation(Colors.white),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _macro('蛋白质', goalView.totals.protein),
                    const SizedBox(width: 18),
                    _macro('脂肪', goalView.totals.fat),
                    const SizedBox(width: 18),
                    _macro('碳水', goalView.totals.carb),
                  ],
                ),
                const SizedBox(height: 6),
                Text('含今日已保存餐次与四个餐区中尚未保存的内容',
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 11.5)),
              ],
            ),
          ),

          // ===== 千焦 / 千卡换算 =====
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text('热量单位换算', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kTextMain)),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => _fillToday(store),
                      child: Text('填入今日 ${fmt1(goalView.totals.kcal)} kcal',
                          style: const TextStyle(color: kPrimary, fontSize: 12.5)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _convRow(
                  value: convKj,
                  unit: '千焦 kJ',
                  onChanged: (v) {
                    final r = convertEnergy(v, 'kj');
                    setState(() {
                      convKj = v;
                      convKcal = r.kcal;
                    });
                  },
                ),
                const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 2),
                    child: Text('≈ ÷ 4.184', style: TextStyle(color: Color(0xFFC9CDD4), fontSize: 12)),
                  ),
                ),
                _convRow(
                  value: convKcal,
                  unit: '千卡 kcal（大卡）',
                  onChanged: (v) {
                    final r = convertEnergy(v, 'kcal');
                    setState(() {
                      convKcal = v;
                      convKj = r.kj;
                    });
                  },
                ),
              ],
            ),
          ),

          // ===== 四餐清单 =====
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: kMealTypes.map((t) {
                    final selected = t.key == mealKey;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => store.switchMeal(t.key),
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: selected ? kPrimaryLight : const Color(0xFFF7F8FA),
                            borderRadius: BorderRadius.circular(14),
                            border: selected ? Border.all(color: kPrimary.withValues(alpha: 0.5)) : null,
                          ),
                          child: Column(
                            children: [
                              Text('${t.emoji} ${t.name}',
                                  style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                                      color: selected ? kPrimary : kTextMain)),
                              const SizedBox(height: 3),
                              Text('${fmt1(store.mealTabKcal(t.key))} kcal',
                                  style: TextStyle(
                                      fontSize: 11,
                                      color: selected ? kPrimary : kTextSub)),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Text('${meta.name}清单',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kTextMain)),
                    const Spacer(),
                    if (lines.isNotEmpty)
                      Text('待保存 ${fmt1(draftTotal.kcal)} 千卡',
                          style: const TextStyle(color: kPrimary, fontSize: 13, fontWeight: FontWeight.w600))
                    else if (savedKcal > 0)
                      Text('今日已存 ${fmt1(savedKcal)} 千卡',
                          style: const TextStyle(color: kTextSub, fontSize: 13)),
                  ],
                ),

                if (photoFile != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8F9FB),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: () => viewPhotoFile(context, photoFile),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.file(photoFile, width: 64, height: 64, fit: BoxFit.cover),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('已添加餐食照片', style: TextStyle(fontSize: 13, color: kTextMain)),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  GestureDetector(
                                    onTap: () => _pickPhoto(store),
                                    child: const Text('重拍', style: TextStyle(color: Color(0xFF3F6FD6), fontSize: 12.5)),
                                  ),
                                  const SizedBox(width: 22),
                                  GestureDetector(
                                    onTap: () async {
                                      if (await confirmDialog(context,
                                          title: '移除照片',
                                          content: '确定移除这一餐的照片吗？（不影响已添加的食物）',
                                          confirmText: '移除',
                                          danger: true)) {
                                        await store.removePhoto();
                                      }
                                    },
                                    child: const Text('移除', style: TextStyle(color: Color(0xFFF53F3F), fontSize: 12.5)),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                if (lines.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  ...lines.map((line) => _DraftTile(
                        key: ValueKey(line.draft.uid),
                        line: line,
                        onGram: (v) => store.updateGram(line.draft.uid, v),
                        onStep: (d) => store.stepGram(line.draft.uid, d),
                        onUnit: (g) => store.setGram(line.draft.uid, g),
                        onRemove: () => store.removeDraft(line.draft.uid),
                      )),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            if (await confirmDialog(context,
                                title: '清空${meta.name}', content: '确定移除该餐已添加的全部食物吗？')) {
                              store.clearDraft();
                            }
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: kTextSub,
                            side: const BorderSide(color: Color(0xFFE5E6EB)),
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          child: const Text('清空'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: FilledButton(
                          onPressed: () async {
                            await store.saveMeal();
                            if (mounted) showToast(context, '${meta.name}已保存');
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: kPrimary,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          child: Text('保存${meta.name}'),
                        ),
                      ),
                    ],
                  ),
                ] else ...[
                  const SizedBox(height: 12),
                  Text(
                    '还没有添加${meta.name}食物，从下方食物库选择；也可以点「拍照记餐」先留张照片～',
                    style: const TextStyle(color: kTextSub, fontSize: 13, height: 1.6),
                  ),
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: () => _pickPhoto(store),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFAF7),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFFFC7A8), style: BorderStyle.solid),
                      ),
                      child: const Center(
                        child: Text('📷 拍照 / 相册记一张',
                            style: TextStyle(color: kPrimary, fontSize: 13.5)),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // ===== 食物库 =====
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text('食物库', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => _pickPhoto(store),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(
                          color: kPrimaryLight,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text('📷 拍照记餐', style: TextStyle(color: kPrimary, fontSize: 12.5)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () => _openForm(store),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(
                          color: kPrimary,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text('＋ 自定义', style: TextStyle(color: Colors.white, fontSize: 12.5)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  onChanged: (v) => setState(() => keyword = v),
                  decoration: InputDecoration(
                    hintText: '搜索食物，如 米饭、鸡胸肉',
                    hintStyle: const TextStyle(color: Color(0xFFB4B9C2)),
                    prefixIcon: const Icon(Icons.search, size: 20, color: kTextSub),
                    suffixIcon: keyword.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: () => setState(() => keyword = ''),
                          ),
                    filled: true,
                    fillColor: const Color(0xFFF5F6F8),
                    contentPadding: const EdgeInsets.symmetric(vertical: 4),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 38,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: kCategories.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final c = kCategories[i];
                      final on = activeCat == c['key'];
                      return GestureDetector(
                        onTap: () => setState(() => activeCat = c['key']!),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: on ? kPrimary : const Color(0xFFF5F6F8),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(c['name']!,
                              style: TextStyle(
                                  fontSize: 13,
                                  color: on ? Colors.white : kTextSub,
                                  fontWeight: on ? FontWeight.w600 : FontWeight.w400)),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 6),
                if (foods.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: Text('没有找到相关食物，可点右上角「自定义」添加',
                          style: TextStyle(color: kTextSub, fontSize: 13)),
                    ),
                  )
                else
                  ...foods.map((f) => _FoodTile(
                        food: f,
                        onAdd: () {
                          store.addFood(f);
                          showToast(context, '已加入${meta.name} · ${f.name}');
                        },
                        onEdit: f.custom ? () => _openForm(store, editing: f) : null,
                        onLongPress: f.custom
                            ? () async {
                                if (await confirmDialog(context,
                                    title: '删除自定义食物',
                                    content: '确定删除「${f.name}」吗？已保存的历史记录不受影响。',
                                    confirmText: '删除',
                                    danger: true)) {
                                  store.deleteCustom(f.id);
                                }
                              }
                            : null,
                      )),
              ],
            ),
          ),

          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            child: Text(
              '营养数值为常见近似值，因品种与做法不同会有差异，仅供日常估算。照片仅保存在本机；长按「自定」食物可删除。',
              style: TextStyle(color: Color(0xFFB4B9C2), fontSize: 11.5, height: 1.6),
            ),
          ),
        ],
      ),
    );
  }

  Widget _macro(String label, double v) {
    return Text('$label ${fmt1(v)}g',
        style: TextStyle(color: Colors.white.withValues(alpha: 0.95), fontSize: 12.5));
  }

  Widget _convRow({
    required String value,
    required String unit,
    required ValueChanged<String> onChanged,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 3),
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F8FA),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: _ConvField(value: value, onChanged: onChanged),
          ),
          const SizedBox(width: 10),
          Text(unit, style: const TextStyle(color: kTextSub, fontSize: 12.5)),
        ],
      ),
    );
  }
}

class _DraftTile extends StatelessWidget {
  final DraftLine line;
  final ValueChanged<String> onGram;
  final ValueChanged<double> onStep;
  final ValueChanged<double> onUnit;
  final VoidCallback onRemove;

  const _DraftTile({
    super.key,
    required this.line,
    required this.onGram,
    required this.onStep,
    required this.onUnit,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFF2F3F5))),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(line.draft.name,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: kTextMain)),
                    const SizedBox(height: 2),
                    Text('${fmt1(line.nutrition.kcal)} 千卡',
                        style: const TextStyle(color: kTextSub, fontSize: 12.5)),
                  ],
                ),
              ),
              _stepBtn('−', () => onStep(-10)),
              SizedBox(
                width: 64,
                child: _GramField(initial: line.draft.gramText, onChanged: onGram),
              ),
              const Text('g', style: TextStyle(color: kTextSub, fontSize: 13)),
              _stepBtn('＋', () => onStep(10)),
              IconButton(
                icon: const Icon(Icons.close, size: 18, color: Color(0xFFC9CDD4)),
                onPressed: onRemove,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: line.units.map((u) {
              final on = line.activeUnit == u.label;
              return GestureDetector(
                onTap: () => onUnit(u.gram),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: on ? kPrimaryLight : const Color(0xFFF7F8FA),
                    borderRadius: BorderRadius.circular(14),
                    border: on ? Border.all(color: kPrimary.withValues(alpha: 0.5)) : null,
                  ),
                  child: Text('${u.label} ${fmt1(u.gram)}g',
                      style: TextStyle(fontSize: 11.5, color: on ? kPrimary : kTextSub)),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _stepBtn(String t, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 30,
        height: 30,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0xFFF2F3F5),
          borderRadius: BorderRadius.circular(15),
        ),
        child: Text(t, style: const TextStyle(fontSize: 18, color: kTextMain, height: 1)),
      ),
    );
  }
}

class _GramField extends StatefulWidget {
  final String initial;
  final ValueChanged<String> onChanged;
  const _GramField({required this.initial, required this.onChanged});

  @override
  State<_GramField> createState() => _GramFieldState();
}

class _GramFieldState extends State<_GramField> {
  late final TextEditingController controller = TextEditingController(text: widget.initial);

  @override
  void didUpdateWidget(covariant _GramField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (controller.text != widget.initial) {
      controller.value = TextEditingValue(
        text: widget.initial,
        selection: TextSelection.collapsed(offset: widget.initial.length),
      );
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      decoration: const InputDecoration(
        isCollapsed: true,
        contentPadding: EdgeInsets.symmetric(vertical: 8),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(10)),
          borderSide: BorderSide(color: Color(0xFFE5E6EB)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(10)),
          borderSide: BorderSide(color: Color(0xFFE5E6EB)),
        ),
      ),
      onChanged: widget.onChanged,
    );
  }
}

/// 千焦/千卡换算输入框：外部联动改值时同步文本，正在输入时保留光标。
class _ConvField extends StatefulWidget {
  final String value;
  final ValueChanged<String> onChanged;
  const _ConvField({required this.value, required this.onChanged});

  @override
  State<_ConvField> createState() => _ConvFieldState();
}

class _ConvFieldState extends State<_ConvField> {
  late final TextEditingController controller =
      TextEditingController(text: widget.value);

  @override
  void didUpdateWidget(covariant _ConvField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (controller.text != widget.value) {
      controller.value = TextEditingValue(
        text: widget.value,
        selection: TextSelection.collapsed(offset: widget.value.length),
      );
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: kTextMain),
      decoration: const InputDecoration(
        border: InputBorder.none,
        hintText: '0',
        isCollapsed: true,
        contentPadding: EdgeInsets.symmetric(vertical: 14),
      ),
      onChanged: widget.onChanged,
    );
  }
}

class _FoodTile extends StatelessWidget {
  final Food food;
  final VoidCallback onAdd;
  final VoidCallback? onEdit;
  final VoidCallback? onLongPress;

  const _FoodTile({
    required this.food,
    required this.onAdd,
    this.onEdit,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onAdd,
      onLongPress: onLongPress,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(food.name,
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: kTextMain)),
                      ),
                      if (food.custom) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                          decoration: BoxDecoration(
                            color: kPrimaryLight,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text('自定', style: TextStyle(color: kPrimary, fontSize: 10)),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text('${fmt1(food.kcal)} kcal/100g · ${food.portion}',
                      style: const TextStyle(color: kTextSub, fontSize: 12)),
                ],
              ),
            ),
            if (onEdit != null)
              TextButton(
                onPressed: onEdit,
                child: const Text('编辑', style: TextStyle(color: Color(0xFF3F6FD6), fontSize: 13)),
              ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: kPrimaryLight,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Text('添加', style: TextStyle(color: kPrimary, fontSize: 13, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ),
    );
  }
}

class FoodFormSheet extends StatefulWidget {
  final Food? editing;
  const FoodFormSheet({super.key, this.editing});

  @override
  State<FoodFormSheet> createState() => _FoodFormSheetState();
}

class _FoodFormSheetState extends State<FoodFormSheet> {
  late String formCat = widget.editing?.cat ?? 'snack';
  late final name = TextEditingController(text: widget.editing?.name ?? '');
  late final kcal = TextEditingController(text: widget.editing != null ? fmt1(widget.editing!.kcal) : '');
  late final p = TextEditingController(text: widget.editing != null ? fmt1(widget.editing!.p) : '');
  late final f = TextEditingController(text: widget.editing != null ? fmt1(widget.editing!.f) : '');
  late final c = TextEditingController(text: widget.editing != null ? fmt1(widget.editing!.c) : '');
  late final gram = TextEditingController(text: widget.editing != null ? fmt1(widget.editing!.gram) : '100');
  late final unit = TextEditingController(text: widget.editing?.unitLabel ?? '');

  @override
  void dispose() {
    for (final c in [name, kcal, p, f, c, gram, unit]) {
      c.dispose();
    }
    super.dispose();
  }

  double _num(TextEditingController c) => double.tryParse(c.text.trim()) ?? 0;

  void _submit() {
    final n = name.text.trim();
    if (n.isEmpty) {
      showToast(context, '请填写食物名称');
      return;
    }
    final k = double.tryParse(kcal.text.trim());
    if (k == null || k < 0) {
      showToast(context, '请填写每 100g 热量');
      return;
    }
    final g = double.tryParse(gram.text.trim());
    final store = context.read<AppStore>();
    final saved = store.upsertCustom(
      id: widget.editing?.id,
      name: n,
      cat: formCat,
      kcal: k,
      p: _num(p),
      f: _num(f),
      c: _num(c),
      gram: (g != null && g > 0) ? g : 100,
      unitLabel: unit.text.trim(),
    );
    Navigator.pop(context, saved);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.editing != null ? '编辑自定义食物' : '添加自定义食物',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            _label('食物名称'),
            TextField(controller: name, decoration: const InputDecoration(hintText: '如 妈妈牌红烧肉')),
            const SizedBox(height: 12),
            _label('分类'),
            Wrap(
              spacing: 8,
              children: kFormCategories.map((c) {
                final on = formCat == c['key'];
                return ChoiceChip(
                  label: Text(c['name']!),
                  selected: on,
                  selectedColor: kPrimaryLight,
                  labelStyle: TextStyle(color: on ? kPrimary : kTextSub, fontSize: 12.5),
                  onSelected: (_) => setState(() => formCat = c['key']!),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _numField(kcal, '热量 kcal/100g*')),
                const SizedBox(width: 10),
                Expanded(child: _numField(p, '蛋白质 g')),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _numField(f, '脂肪 g')),
                const SizedBox(width: 10),
                Expanded(child: _numField(c, '碳水 g')),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _numField(gram, '一份克数 g')),
                const SizedBox(width: 10),
                Expanded(child: _numField(unit, '单位名（碗/个/勺）', decimal: false)),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: const Text('取消'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: _submit,
                    style: FilledButton.styleFrom(
                      backgroundColor: kPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Text(widget.editing != null ? '保存修改' : '保存并添加'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(t, style: const TextStyle(fontSize: 13, color: kTextSub, fontWeight: FontWeight.w600)),
      );

  Widget _numField(TextEditingController c, String hint, {bool decimal = true}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(hint),
        TextField(
          controller: c,
          keyboardType: decimal
              ? const TextInputType.numberWithOptions(decimal: true)
              : TextInputType.text,
          decoration: const InputDecoration(
            isDense: true,
            border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
          ),
        ),
      ],
    );
  }
}

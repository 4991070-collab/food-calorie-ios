import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/backup.dart';
import '../core/nutrition.dart';
import '../state/app_store.dart';
import '../widgets/common.dart';

class HistoryPage extends StatefulWidget {
  final VoidCallback onGoCalc;
  const HistoryPage({super.key, required this.onGoCalc});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  String filter = 'all';

  Future<void> _export(AppStore store) async {
    try {
      await store.shareBackupFile();
    } catch (e) {
      if (mounted) showToast(context, '导出失败：$e');
    }
  }

  Future<void> _import(AppStore store) async {
    try {
      final obj = await store.pickBackupFile();
      if (obj == null) return;

      final check = validateBackup(obj);
      if (!check.ok) {
        if (mounted) showToast(context, check.error);
        return;
      }
      final s = summarizeBackup(obj);
      final ok = await confirmDialog(
        context,
        title: '确认导入备份',
        content: '备份时间：${s.timeText}\n'
            '餐次 ${s.mealCount} 条 · 自定义食物 ${s.foodCount} 个'
            '${s.goal != null ? '\n每日目标 ${fmt1(s.goal!)} kcal' : ''}'
            '${s.warning.isNotEmpty ? '\n\n${s.warning}' : ''}\n\n'
            '相同 ID 的记录将被更新，其余数据保留（合并导入）。',
        confirmText: '合并导入',
      );
      if (!ok) return;

      final m = store.applyImport(obj);
      if (mounted) {
        showToast(context,
            '导入完成：餐次 +${m.addedMeals}/更新${m.updatedMeals}，食物 +${m.addedFoods}/更新${m.updatedFoods}');
      }
    } catch (e) {
      if (mounted) showToast(context, '导入失败：$e');
    }
  }

  Future<void> _syncHealth(AppStore store) async {
    final result = await store.syncPendingMeals();
    if (!mounted) return;
    if (result['denied'] == true) {
      showToast(context, '未获得健康写入授权，可在系统“健康”App 设置中开启');
    } else {
      showToast(context,
          '同步完成：成功 ${result['success']} 餐${result['failed'] > 0 ? '，失败 ${result['failed']} 餐' : ''}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();

    final todays = store.todayRecords();
    final subtotal = mealSubtotals(todays);

    final filtered = filter == 'all'
        ? store.history
        : store.history.where((r) => r.mealType == filter).toList();
    final groups = groupByDay(filtered);

    return Container(
      color: kPageBg,
      child: ListView(
        padding: const EdgeInsets.only(top: 12, bottom: 24),
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Text('记录',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: kTextMain)),
          ),

          // 今日四餐小计
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('今日四餐',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                Row(
                  children: kMealTypes.map((t) {
                    return Expanded(
                      child: Column(
                        children: [
                          Text('${t.emoji} ${t.name}',
                              style: const TextStyle(fontSize: 12, color: kTextSub)),
                          const SizedBox(height: 4),
                          Text(fmt1(subtotal[t.key] ?? 0),
                              style: const TextStyle(
                                  fontSize: 15, fontWeight: FontWeight.w800, color: kTextMain)),
                          const Text('kcal', style: TextStyle(fontSize: 10, color: kTextSub)),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),

          // 筛选
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: Wrap(
              spacing: 8,
              children: [
                _filterChip('all', '全部'),
                ...kMealTypes.map((t) => _filterChip(t.key, '${t.emoji} ${t.name}')),
              ],
            ),
          ),

          if (groups.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 50),
              child: Column(
                children: [
                  const Text('暂无餐次记录', style: TextStyle(color: kTextSub, fontSize: 14)),
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: widget.onGoCalc,
                    style: FilledButton.styleFrom(backgroundColor: kPrimary),
                    child: const Text('去记录一餐'),
                  ),
                ],
              ),
            )
          else
            ...groups.map((g) => SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(g.label,
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                          const Spacer(),
                          Text('${fmt1(g.total.kcal)} kcal',
                              style: const TextStyle(
                                  color: kPrimary, fontSize: 14, fontWeight: FontWeight.w700)),
                        ],
                      ),
                      const Divider(height: 20, color: Color(0xFFF2F3F5)),
                      ...g.meals.map((m) => _MealCard(
                            record: m,
                            photoFile: store.imageFile(m.image),
                            onDelete: () async {
                              if (await confirmDialog(context,
                                  title: '删除该餐记录',
                                  content: '确定删除这条${mealMeta(m.mealType).name}记录吗？',
                                  confirmText: '删除',
                                  danger: true)) {
                                await store.deleteMeal(m.id);
                              }
                            },
                          )),
                    ],
                  ),
                )),

          // 苹果健康同步
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.favorite, color: Color(0xFFFF3B30), size: 20),
                    const SizedBox(width: 8),
                    const Text('苹果健康',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                    const Spacer(),
                    if (!Platform.isIOS)
                      const Text('仅 iPhone 可用', style: TextStyle(color: kTextSub, fontSize: 12)),
                  ],
                ),
                const SizedBox(height: 6),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: store.healthSyncEnabled,
                  onChanged: Platform.isIOS
                      ? (v) async {
                          final ok = await store.setHealthSync(v);
                          if (!ok && context.mounted) {
                            showToast(context, '未获得健康写入授权');
                          }
                        }
                      : null,
                  title: const Text('保存餐次时自动同步', style: TextStyle(fontSize: 14)),
                  subtitle: const Text(
                    '把每餐热量与蛋白质、脂肪、碳水写入系统“健康”App 的膳食营养。',
                    style: TextStyle(fontSize: 12, height: 1.5),
                  ),
                  activeThumbColor: kPrimary,
                ),
                const SizedBox(height: 4),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: (!Platform.isIOS || store.healthBusy || store.pendingHealthCount == 0)
                        ? null
                        : () => _syncHealth(store),
                    icon: const Icon(Icons.sync),
                    label: Text(store.healthBusy
                        ? '同步中…'
                        : '立即同步未上传的 ${store.pendingHealthCount} 餐'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: kPrimary,
                      side: const BorderSide(color: Color(0xFFFFC7A8)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  '已同步的餐次按记录 ID 去重；在本 App 删除记录不会删除已写入健康的样本，如需修改请在“健康”App 中管理。',
                  style: TextStyle(color: Color(0xFFB4B9C2), fontSize: 11.5, height: 1.5),
                ),
              ],
            ),
          ),

          // 备份与恢复
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('备份与恢复',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                const Text('导出 JSON 文件（可发微信/存网盘），换手机后合并导入；照片不包含在备份内。',
                    style: TextStyle(color: kTextSub, fontSize: 12.5, height: 1.6)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _export(store),
                        icon: const Icon(Icons.ios_share),
                        label: const Text('导出备份'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: kPrimary,
                          side: const BorderSide(color: Color(0xFFFFC7A8)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _import(store),
                        icon: const Icon(Icons.file_open),
                        label: const Text('导入恢复'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF3F6FD6),
                          side: const BorderSide(color: Color(0xFFC9D8FF)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                  ],
                ),
                if (store.history.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Center(
                    child: TextButton(
                      onPressed: () async {
                        if (await confirmDialog(context,
                            title: '清空全部记录',
                            content: '将删除本机所有餐次记录与餐食照片，且不可恢复。建议先导出备份。',
                            confirmText: '全部清空',
                            danger: true)) {
                          await store.clearHistory();
                        }
                      },
                      child: const Text('清空全部记录',
                          style: TextStyle(color: Color(0xFFF53F3F), fontSize: 13)),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(String key, String label) {
    final on = filter == key;
    return GestureDetector(
      onTap: () => setState(() => filter = key),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: on ? kPrimary : Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 12.5,
                color: on ? Colors.white : kTextSub,
                fontWeight: on ? FontWeight.w700 : FontWeight.w400)),
      ),
    );
  }
}

class _MealCard extends StatelessWidget {
  final MealRecord record;
  final File? photoFile;
  final VoidCallback onDelete;

  const _MealCard({required this.record, required this.photoFile, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final meta = mealMeta(record.mealType);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('${meta.emoji} ${meta.name}',
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
              const SizedBox(width: 8),
              Text(formatHM(record.time),
                  style: const TextStyle(color: kTextSub, fontSize: 12)),
              const Spacer(),
              Text('${fmt1(record.totals.kcal)} kcal',
                  style: const TextStyle(color: kPrimary, fontWeight: FontWeight.w700, fontSize: 13.5)),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.delete_outline, size: 19, color: Color(0xFFC9CDD4)),
                onPressed: onDelete,
              ),
            ],
          ),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: record.items.map((f) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F6F8),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text('${f.name} ${fmt1(f.gram)}g · ${fmt1(f.kcal)}kcal',
                    style: const TextStyle(fontSize: 11.5, color: Color(0xFF4E5969))),
              );
            }).toList(),
          ),
          if (photoFile != null) ...[
            const SizedBox(height: 10),
            GestureDetector(
              onTap: () => viewPhotoFile(context, photoFile!),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(photoFile!, width: 110, height: 110, fit: BoxFit.cover),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

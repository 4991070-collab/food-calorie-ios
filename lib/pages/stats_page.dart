import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/nutrition.dart';
import '../state/app_store.dart';
import '../widgets/common.dart';

class StatsPage extends StatefulWidget {
  const StatsPage({super.key});

  @override
  State<StatsPage> createState() => _StatsPageState();
}

class _StatsPageState extends State<StatsPage> {
  int range = 7;

  Color _statusColor(String s) {
    switch (s) {
      case 'meet':
        return const Color(0xFF23C343);
      case 'over':
        return const Color(0xFFF53F3F);
      case 'under':
        return const Color(0xFFFF9A2E);
      default:
        return const Color(0xFFE5E6EB);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final stats = periodStats(store.history, range, store.goal);

    return Container(
      color: kPageBg,
      child: ListView(
        padding: const EdgeInsets.only(top: 12, bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Row(
              children: [
                const Text('统计',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: kTextMain)),
                const Spacer(),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [7, 30].map((n) {
                      final on = range == n;
                      return GestureDetector(
                        onTap: () => setState(() => range = n),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: on ? kPrimary : Colors.transparent,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text('近$n天',
                              style: TextStyle(
                                  fontSize: 13,
                                  color: on ? Colors.white : kTextSub,
                                  fontWeight: on ? FontWeight.w700 : FontWeight.w400)),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),

          if (stats.recordedDays == 0)
            const Padding(
              padding: EdgeInsets.only(top: 80),
              child: Center(
                child: Text('还没有已保存的记录，先去计算页保存一餐吧',
                    style: TextStyle(color: kTextSub, fontSize: 14)),
              ),
            )
          else ...[
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('近$range天总摄入',
                      style: const TextStyle(color: kTextSub, fontSize: 13)),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(fmt1(stats.totalKcal),
                          style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w800, color: kTextMain)),
                      const SizedBox(width: 6),
                      const Text('kcal', style: TextStyle(color: kTextSub, fontSize: 14)),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      _statBox('日均', '${fmt1(stats.avgKcal)} kcal'),
                      _statBox('记录天数', '${stats.recordedDays} 天'),
                      _statBox('达标', '${stats.meetDays} 天', color: const Color(0xFF23C343)),
                      _statBox('超标', '${stats.overDays} 天', color: const Color(0xFFF53F3F)),
                      _statBox('不足', '${stats.underDays} 天', color: const Color(0xFFFF9A2E)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text('达标区间为目标的 90%～100%（目标 ${fmt1(stats.goal)} kcal）',
                      style: const TextStyle(color: Color(0xFFB4B9C2), fontSize: 11.5)),
                ],
              ),
            ),

            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('每日热量趋势',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kTextMain)),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 170,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: List.generate(stats.days.length, (i) {
                        final d = stats.days[i];
                        final factor = (d.total.kcal / stats.maxKcal).clamp(0.0, 1.0).toDouble();
                        final showLabel = range <= 14 || i % 5 == 0 || i == stats.days.length - 1;
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 1.5),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                if (d.hasRecord && d.total.kcal > 0)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 3),
                                    child: Text(
                                      fmt1(d.total.kcal),
                                      maxLines: 1,
                                      style: const TextStyle(fontSize: 8, color: kTextSub),
                                    ),
                                  ),
                                Container(
                                  height: (118 * factor)
                                      .clamp(d.hasRecord ? 3.0 : 0.0, 118)
                                      .toDouble(),
                                  decoration: BoxDecoration(
                                    color: _statusColor(d.status),
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                ),
                                const SizedBox(height: 5),
                                SizedBox(
                                  height: 14,
                                  child: showLabel
                                      ? Text(d.label,
                                          maxLines: 1,
                                          style: const TextStyle(fontSize: 8.5, color: kTextSub))
                                      : null,
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                ],
              ),
            ),

            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('三餐热量占比',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kTextMain)),
                  const SizedBox(height: 14),
                  ...stats.mealDist.map((m) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text('${m.emoji} ${m.name}',
                                  style: const TextStyle(fontSize: 13.5, color: kTextMain)),
                              const Spacer(),
                              Text('${fmt1(m.kcal)} kcal · ${fmt1(m.percent)}%',
                                  style: const TextStyle(fontSize: 12.5, color: kTextSub)),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: (m.percent / 100).clamp(0, 1).toDouble(),
                              minHeight: 9,
                              backgroundColor: const Color(0xFFF2F3F5),
                              valueColor: const AlwaysStoppedAnimation(kPrimary),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _statBox(String label, String value, {Color? color}) {
    return Expanded(
      child: Column(
        children: [
          Text(value,
              style: TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w800, color: color ?? kTextMain)),
          const SizedBox(height: 3),
          Text(label, style: const TextStyle(fontSize: 11.5, color: kTextSub)),
        ],
      ),
    );
  }
}

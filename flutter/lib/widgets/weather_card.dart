/// 工时娘 · 升级版天气卡片（实况 + 5 日预报 + 通勤贴士 + 城市搜索选择弹窗）
library;

import 'package:flutter/material.dart';
import '../theme.dart';
import '../app_controller.dart';
import '../logic/pay.dart';
import '../logic/weather.dart';
import 'seaside_widgets.dart';

class WeatherCard extends StatelessWidget {
  final AppController controller;
  const WeatherCard({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final w = controller.weather;

    return SeasideCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: '通勤天气',
            accent: AppColors.sky,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                InkWell(
                  onTap: () => showCityPickerSheet(context, controller),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.paperTint,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.ink, width: 1.1),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.location_on_outlined,
                            size: 13, color: AppColors.sea),
                        const SizedBox(width: 3),
                        Text(
                          controller.city,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                        const Icon(Icons.keyboard_arrow_down,
                            size: 14, color: AppColors.inkSoft),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                InkWell(
                  onTap: controller.weatherLoading ? null : controller.refreshWeather,
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: AppColors.paperTint,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: controller.weatherLoading
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.refresh, size: 15, color: AppColors.ink),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (w == null && controller.weatherLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (w == null)
            InkWell(
              onTap: controller.refreshWeather,
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.paperTint,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.line),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.cloud_off, color: AppColors.inkSoft),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        controller.weatherError ?? '天气暂时获取不到，点按刷新重试',
                        style: const TextStyle(fontSize: 13, color: AppColors.inkSoft),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            // 主实况区
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: AppColors.paperTint,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.ink, width: 1.3),
                  ),
                  child: Icon(
                    weatherIconData(w.iconKey),
                    size: 32,
                    color: weatherIconColor(w.iconKey),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            '${w.temp.round()}°',
                            style: const TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink,
                              height: 1.0,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            w.desc,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                            ),
                          ),
                          if (w.todayMin != null && w.todayMax != null) ...[
                            const SizedBox(width: 8),
                            Text(
                              '${w.todayMin!.round()}° / ${w.todayMax!.round()}°',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.inkSoft,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '体感 ${w.feels.round()}° · 湿度 ${w.humidity}%'
                        '${w.wind != null ? ' · 风 ${w.wind!.toStringAsFixed(1)}km/h' : ''}'
                        '${w.todayPrecipProb != null ? ' · 降水 ${w.todayPrecipProb}%' : ''}',
                        style: const TextStyle(fontSize: 11, color: AppColors.inkSoft),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            // 通勤小贴士
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.paperTint,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.line),
              ),
              child: Row(
                children: [
                  const Icon(Icons.tips_and_updates_outlined,
                      size: 15, color: AppColors.coral),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      w.commuteTip,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // 未来 5 日预报条
            if (w.daily.isNotEmpty) ...[
              const SizedBox(height: 12),
              Row(
                children: List.generate(w.daily.length.clamp(0, 5), (idx) {
                  final day = w.daily[idx];
                  return Expanded(
                    child: Container(
                      margin: EdgeInsets.only(right: idx == w.daily.length - 1 ? 0 : 4),
                      padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 3),
                      decoration: BoxDecoration(
                        color: idx == 0 ? AppColors.weekendBg : AppColors.paperTint,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: idx == 0 ? AppColors.sea : AppColors.line,
                          width: idx == 0 ? 1.2 : 0.9,
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            _dayLabel(day.date, idx),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: idx == 0 ? AppColors.seaDeep : AppColors.inkSoft,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Icon(
                            weatherIconData(day.iconKey),
                            size: 18,
                            color: weatherIconColor(day.iconKey),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${day.tempMax.round()}°',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink,
                            ),
                          ),
                          Text(
                            '${day.tempMin.round()}°',
                            style: const TextStyle(
                              fontSize: 10,
                              color: AppColors.inkSoft,
                            ),
                          ),
                          if (day.precipProb >= 20)
                            Text(
                              '${day.precipProb}%',
                              style: const TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                color: AppColors.sea,
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ],
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  w.fromCache ? '离线缓存数据' : 'Open-Meteo 实时更新',
                  style: const TextStyle(fontSize: 10, color: AppColors.inkSoft),
                ),
                Text(
                  '更新于 ${Pay.pad2(w.updatedAt.hour)}:${Pay.pad2(w.updatedAt.minute)}',
                  style: const TextStyle(fontSize: 10, color: AppColors.inkSoft),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  String _dayLabel(String dateStr, int index) {
    if (index == 0) return '今天';
    if (index == 1) return '明天';
    final d = DateTime.tryParse(dateStr);
    if (d == null) return dateStr;
    const wk = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
    return wk[d.weekday - 1];
  }
}

IconData weatherIconData(String key) {
  switch (key) {
    case 'sun':
      return Icons.wb_sunny_rounded;
    case 'cloud':
      return Icons.wb_cloudy_rounded;
    case 'fog':
      return Icons.foggy;
    case 'rain':
      return Icons.water_drop_rounded;
    case 'snow':
      return Icons.ac_unit_rounded;
    case 'storm':
      return Icons.thunderstorm_rounded;
    default:
      return Icons.wb_cloudy_rounded;
  }
}

Color weatherIconColor(String key) {
  switch (key) {
    case 'sun':
      return AppColors.coral;
    case 'rain':
      return AppColors.sea;
    case 'storm':
      return AppColors.ink;
    case 'snow':
      return AppColors.sky;
    default:
      return AppColors.sea;
  }
}

/// 城市选择与在线搜索弹窗
Future<void> showCityPickerSheet(BuildContext context, AppController controller) {
  final searchCtrl = TextEditingController();
  List<CityInfo> remoteResults = [];
  bool searching = false;
  String? searchHint;

  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      side: BorderSide(color: AppColors.ink, width: 1.6),
    ),
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setModalState) {
          Future<void> doSearch() async {
            final q = searchCtrl.text.trim();
            if (q.isEmpty) return;
            setModalState(() {
              searching = true;
              searchHint = null;
            });
            try {
              final list = await searchCities(q);
              setModalState(() {
                remoteResults = list;
                searching = false;
                if (list.isEmpty) searchHint = '未找到「$q」，试试输入地级市或区县名';
              });
            } catch (_) {
              setModalState(() {
                searching = false;
                searchHint = '在线搜索失败，请检查网络或直接选择下方预设城市';
              });
            }
          }

          final otherCities = cities.skip(dongguanTowns.length).toList();

          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.72,
            minChildSize: 0.45,
            maxChildSize: 0.9,
            builder: (_, scrollCtrl) => Padding(
              padding: EdgeInsets.only(
                left: 18,
                right: 18,
                top: 16,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
              ),
              child: ListView(
                controller: scrollCtrl,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        '切换天气城市',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: AppColors.ink),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: searchCtrl,
                          textInputAction: TextInputAction.search,
                          onSubmitted: (_) => doSearch(),
                          decoration: const InputDecoration(
                            hintText: '搜索任意城市或区县（如：常平、顺德、苏州）',
                            prefixIcon: Icon(Icons.search, size: 18),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: searching ? null : doSearch,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 11),
                        ),
                        child: searching
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('搜索'),
                      ),
                    ],
                  ),
                  if (searchHint != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      searchHint!,
                      style: const TextStyle(fontSize: 12, color: AppColors.inkSoft),
                    ),
                  ],
                  if (remoteResults.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    const Text(
                      '搜索结果',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.inkSoft,
                      ),
                    ),
                    const SizedBox(height: 6),
                    for (final item in remoteResults)
                      ListTile(
                        dense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                        leading: const Icon(Icons.place_outlined,
                            size: 18, color: AppColors.sea),
                        title: Text(
                          item.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                        subtitle: item.region.isNotEmpty
                            ? Text(item.region,
                                style: const TextStyle(fontSize: 11))
                            : null,
                        onTap: () {
                          Navigator.pop(ctx);
                          controller.selectCity(item);
                        },
                      ),
                  ],
                  const SizedBox(height: 14),
                  const Text(
                    '东莞常用镇街',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.inkSoft,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final c in dongguanTowns)
                        ChoiceChip(
                          label: Text(c.name),
                          selected: controller.city == c.name,
                          onSelected: (_) {
                            Navigator.pop(ctx);
                            controller.selectCity(c);
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    '珠三角与全国城市',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.inkSoft,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final c in otherCities)
                        ChoiceChip(
                          label: Text(c.name),
                          selected: controller.city == c.name,
                          onSelected: (_) {
                            Navigator.pop(ctx);
                            controller.selectCity(c);
                          },
                        ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

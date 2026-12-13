/// 工时娘 v3.0 · 玻璃风 5 日天气预报与城市搜索卡片
library;

import 'package:flutter/material.dart';
import '../theme.dart';
import '../app_controller.dart';
import '../logic/pay.dart';
import '../logic/weather.dart';
import '../logic/i18n.dart';
import 'seaside_widgets.dart';

class WeatherCard extends StatelessWidget {
  final AppController controller;
  const WeatherCard({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    final tr = S.of(context);
    final w = controller.weather;

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HudSectionHeader(
            title: tr.weatherTitle,
            code: 'WEATHER',
            accent: p.primary,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                InkWell(
                  onTap: () => showCityPickerSheet(context, controller),
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: p.glassSubFill,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: p.glassBorder),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.location_on_outlined, size: 13, color: p.primary),
                        const SizedBox(width: 3),
                        Text(
                          controller.city,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: p.ink,
                          ),
                        ),
                        Icon(Icons.keyboard_arrow_down_rounded, size: 14, color: p.inkSoft),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                InkWell(
                  onTap: controller.weatherLoading ? null : controller.refreshWeather,
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: p.glassSubFill,
                      shape: BoxShape.circle,
                      border: Border.all(color: p.glassBorder),
                    ),
                    child: controller.weatherLoading
                        ? SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: p.primary,
                            ),
                          )
                        : Icon(Icons.refresh_rounded, size: 15, color: p.ink),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (w == null && controller.weatherLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (w == null)
            InkWell(
              onTap: controller.refreshWeather,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: p.glassSubFill,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: p.glassBorder),
                ),
                child: Row(
                  children: [
                    Icon(Icons.cloud_off_rounded, color: p.inkSoft),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        tr.en
                            ? 'Weather unavailable — tap to retry'
                            : (controller.weatherError ?? '天气暂时获取不到，点按刷新重试'),
                        style: TextStyle(fontSize: 13, color: p.inkSoft),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: p.glassSubFill,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: p.glassBorder),
                  ),
                  child: Icon(
                    weatherIconData(w.iconKey),
                    size: 32,
                    color: weatherIconColor(w.iconKey, p),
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
                            style: TextStyle(
                              fontSize: 34,
                              fontWeight: FontWeight.w800,
                              color: p.ink,
                              height: 1.0,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            tr.weatherDesc(w.code),
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: p.ink,
                            ),
                          ),
                          if (w.todayMin != null && w.todayMax != null) ...[
                            const SizedBox(width: 8),
                            Text(
                              '${w.todayMin!.round()}° / ${w.todayMax!.round()}°',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: p.inkSoft,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        tr.en
                            ? 'Feels ${w.feels.round()}° · Hum ${w.humidity}%'
                                '${w.wind != null ? ' · Wind ${w.wind!.toStringAsFixed(1)}km/h' : ''}'
                                '${w.todayPrecipProb != null ? ' · Rain ${w.todayPrecipProb}%' : ''}'
                            : '体感 ${w.feels.round()}° · 湿度 ${w.humidity}%'
                                '${w.wind != null ? ' · 风 ${w.wind!.toStringAsFixed(1)}km/h' : ''}'
                                '${w.todayPrecipProb != null ? ' · 降水 ${w.todayPrecipProb}%' : ''}',
                        style: TextStyle(fontSize: 11.5, color: p.inkSoft),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: p.glassSubFill,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: p.glassBorder),
              ),
              child: Row(
                children: [
                  Icon(Icons.tips_and_updates_outlined, size: 15, color: p.otAccent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      tr.commuteTip(w),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: p.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (w.daily.isNotEmpty) ...[
              const SizedBox(height: 12),
              Row(
                children: List.generate(w.daily.length.clamp(0, 5), (idx) {
                  final day = w.daily[idx];
                  final isFirst = idx == 0;
                  return Expanded(
                    child: Container(
                      margin: EdgeInsets.only(right: idx == w.daily.length - 1 ? 0 : 5),
                      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 3),
                      decoration: BoxDecoration(
                        color: isFirst
                            ? p.primary.withValues(alpha: p.isDark ? 0.22 : 0.14)
                            : p.glassSubFill,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isFirst
                              ? p.primary.withValues(alpha: 0.5)
                              : p.glassBorder,
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            _dayLabel(tr, day.date, idx),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: isFirst ? p.primary : p.inkSoft,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Icon(
                            weatherIconData(day.iconKey),
                            size: 18,
                            color: weatherIconColor(day.iconKey, p),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${day.tempMax.round()}°',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: p.ink,
                            ),
                          ),
                          Text(
                            '${day.tempMin.round()}°',
                            style: TextStyle(fontSize: 10, color: p.inkSoft),
                          ),
                          if (day.precipProb >= 20)
                            Text(
                              '${day.precipProb}%',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                color: p.primary,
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
                  w.fromCache
                      ? (tr.en ? 'Cached offline' : '离线缓存数据')
                      : (tr.en ? 'Open-Meteo Live' : 'Open-Meteo 实时更新'),
                  style: TextStyle(fontSize: 10, color: p.inkSoft),
                ),
                Text(
                  '${tr.en ? 'Updated' : '更新于'} ${Pay.pad2(w.updatedAt.hour)}:${Pay.pad2(w.updatedAt.minute)}',
                  style: TextStyle(fontSize: 10, color: p.inkSoft),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  String _dayLabel(S tr, String dateStr, int index) {
    if (index == 0) return tr.today;
    if (index == 1) return tr.tomorrow;
    final d = DateTime.tryParse(dateStr);
    if (d == null) return dateStr;
    return tr.weekdayShort(d.weekday);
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

Color weatherIconColor(String key, GlassPalette p) {
  switch (key) {
    case 'sun':
      return p.goldAccent;
    case 'rain':
      return p.primary;
    case 'storm':
      return p.secondary;
    case 'snow':
      return p.primary;
    default:
      return p.primary;
  }
}

/// 城市选择与在线搜索弹窗（支持浅/深主题）
Future<void> showCityPickerSheet(BuildContext context, AppController controller) {
  final pal = GlassPalette.of(context);
  final searchCtrl = TextEditingController();
  List<CityInfo> remoteResults = [];
  bool searching = false;
  String? searchHint;

  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: pal.sheetBg,
    shape: RoundedRectangleBorder(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      side: BorderSide(color: pal.glassBorder),
    ),
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setModalState) {
          final p = GlassPalette.of(ctx);
          final tr = S.of(ctx);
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
                if (list.isEmpty) {
                  searchHint = tr.en ? 'No results for "$q"' : '未找到「$q」，试试输入地级市或区县名';
                }
              });
            } catch (_) {
              setModalState(() {
                searching = false;
                searchHint = tr.en
                    ? 'Search failed — check network or choose a preset below'
                    : '在线搜索失败，请检查网络或直接选择下方预设城市';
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
                      Text(
                        tr.cityPickerTitle,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: p.ink,
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.close_rounded, color: p.inkSoft),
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
                          style: TextStyle(color: p.ink, fontSize: 14),
                          onSubmitted: (_) => doSearch(),
                          decoration: InputDecoration(
                            hintText: tr.citySearchHint,
                            prefixIcon: const Icon(Icons.search_rounded, size: 18),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 72,
                        child: GlassGradientButton(
                          label: searching ? '...' : tr.search,
                          height: 44,
                          onTap: searching ? null : doSearch,
                        ),
                      ),
                    ],
                  ),
                  if (searchHint != null) ...[
                    const SizedBox(height: 8),
                    Text(searchHint!, style: TextStyle(fontSize: 12, color: p.inkSoft)),
                  ],
                  if (remoteResults.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Text(
                      tr.en ? 'Search Results' : '搜索结果',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: p.inkSoft,
                      ),
                    ),
                    const SizedBox(height: 6),
                    for (final item in remoteResults)
                      ListTile(
                        dense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                        leading: Icon(Icons.place_outlined, size: 18, color: p.primary),
                        title: Text(
                          item.name,
                          style: TextStyle(fontWeight: FontWeight.w700, color: p.ink),
                        ),
                        subtitle: item.region.isNotEmpty
                            ? Text(item.region,
                                style: TextStyle(fontSize: 11, color: p.inkSoft))
                            : null,
                        onTap: () {
                          Navigator.pop(ctx);
                          controller.selectCity(item);
                        },
                      ),
                  ],
                  const SizedBox(height: 14),
                  Text(
                    tr.dgTownsSection,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: p.inkSoft,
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
                  Text(
                    tr.majorCitiesSection,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: p.inkSoft,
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

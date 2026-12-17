/// EndShift v3.3 · Native-Grade Embedded Weather System & City Selector
/// Restrained semantic color coding (sky-blue rain/humidity, cool-to-warm temp gradients,
/// spectrum telemetry bars, warm amber solar arc) in Swiss-industrial Endfield geometry.
library;

import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme.dart';
import '../app_controller.dart';
import '../ef/marks.dart';
import '../ef/niri_motion.dart';
import '../logic/pay.dart';
import '../logic/weather.dart';
import '../logic/i18n.dart';
import 'endfield_widgets.dart';

IconData weatherIconData(String key) {
  switch (key) {
    case 'sun':
      return Icons.wb_sunny_outlined;
    case 'cloud':
      return Icons.wb_cloudy_outlined;
    case 'fog':
      return Icons.foggy;
    case 'rain':
      return Icons.water_drop_outlined;
    case 'snow':
      return Icons.ac_unit_sharp;
    case 'storm':
      return Icons.thunderstorm_outlined;
    default:
      return Icons.wb_cloudy_outlined;
  }
}

/// 克制的天气语义色：不破坏工业美感，清晰区分晴/雨/雪/雷/阴
Color weatherIconColor(EndShiftColors pal, String key) {
  switch (key) {
    case 'sun':
      return pal.weatherSun;
    case 'rain':
      return pal.weatherRain;
    case 'snow':
      return pal.isDark ? const Color(0xFF7DD3FC) : const Color(0xFF0369A1);
    case 'storm':
      return pal.isDark ? const Color(0xFFA78BFA) : const Color(0xFF7C3AED);
    case 'fog':
    case 'cloud':
    default:
      return pal.ink2;
  }
}

/// 温度区间语义渐变色（低温冷青蓝 -> 舒适绿青 -> 温暖琥珀 -> 炎热橙红）
Color _tempColor(double temp, bool isDark) {
  if (temp <= 8) return isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7);
  if (temp <= 16) return isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0D9488);
  if (temp <= 25) return isDark ? const Color(0xFFFACC15) : const Color(0xFFD97706);
  if (temp <= 31) return isDark ? const Color(0xFFFB923C) : const Color(0xFFEA580C);
  return isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626);
}

/// 完整内嵌气象系统弹层（顺滑 DraggableScrollableSheet，每项参数均可点击下钻详情）
Future<void> showWeatherForecastSheet(
  BuildContext context,
  AppController controller,
) {
  final c = EndShiftColors.of(context);
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    sheetAnimationStyle: NiriTransitions.sheet,
    backgroundColor: c.paper,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.zero,
      side: BorderSide(color: c.rule, width: 1.0),
    ),
    builder: (ctx) => _WeatherSystemSheet(controller: controller),
  );
}

class _WeatherSystemSheet extends StatefulWidget {
  final AppController controller;
  const _WeatherSystemSheet({required this.controller});

  @override
  State<_WeatherSystemSheet> createState() => _WeatherSystemSheetState();
}

class _WeatherSystemSheetState extends State<_WeatherSystemSheet> {
  int? _expandedDayIndex;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (ctx, _) {
        final pal = EndShiftColors.of(ctx);
        final tr = S.of(ctx);
        final c = widget.controller;
        final w = c.weather;

        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.88,
          minChildSize: 0.55,
          maxChildSize: 0.96,
          builder: (_, scrollCtrl) => SafeArea(
            top: false,
            child: Column(
              children: [
                const EfTriStrip(height: 3),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                  child: Column(
                    children: [
                      SizedBox(
                        height: 10,
                        child: EfHatch(
                          child: Center(
                            child: Container(width: 40, height: 3, color: pal.ink),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                EfSectionHeader(title: cityDisplayName(c.city, en: tr.en)),
                                const SizedBox(height: 2),
                                Padding(
                                  padding: const EdgeInsets.only(left: 11),
                                  child: Text(
                                    '${c.cityInfo.lat.toStringAsFixed(2)}°N · ${c.cityInfo.lon.toStringAsFixed(2)}°E',
                                    style: EfMono.tag(9.5, color: pal.ink2, letterSpacing: 0.4),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _iconBtn(
                            pal,
                            Icons.location_on_outlined,
                            onTap: () {
                              Navigator.pop(ctx);
                              showCityPickerSheet(context, c);
                            },
                          ),
                          const SizedBox(width: 6),
                          _iconBtn(
                            pal,
                            Icons.refresh_sharp,
                            loading: c.weatherLoading,
                            onTap: c.weatherLoading ? null : c.refreshWeather,
                          ),
                          const SizedBox(width: 6),
                          _iconBtn(
                            pal,
                            Icons.close_sharp,
                            onTap: () => Navigator.pop(ctx),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: pal.rule),
                Expanded(
                  child: w == null
                      ? _buildEmptyState(pal, tr, c)
                      : ListView(
                          controller: scrollCtrl,
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                          children: [
                            _buildHeroCard(pal, tr, w),
                            const SizedBox(height: 10),
                            _buildCommuteBanner(pal, tr, w),
                            if (w.hourly.isNotEmpty) ...[
                              const SizedBox(height: 14),
                              _buildHourlySection(pal, tr, w),
                            ],
                            if (w.daily.isNotEmpty) ...[
                              const SizedBox(height: 14),
                              _build7DaySection(pal, tr, w),
                            ],
                            const SizedBox(height: 14),
                            _buildEnvAndWindHud(ctx, pal, tr, w),
                            const SizedBox(height: 10),
                            _buildTelemetryGrid(ctx, pal, tr, w),
                            const SizedBox(height: 12),
                            _buildAstronomyCard(ctx, pal, tr, w),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  w.fromCache
                                      ? tr.t('Offline Cache', '离线缓存', '離線快取')
                                      : tr.t('Live Data', '实时气象', '即時氣象'),
                                  style: TextStyle(fontSize: 10, color: pal.ink2, fontWeight: FontWeight.w600),
                                ),
                                Text(
                                  '${Pay.pad2(w.updatedAt.hour)}:${Pay.pad2(w.updatedAt.minute)} · ${tr.weatherTapDetail}',
                                  style: TextStyle(fontSize: 10, color: pal.ink2),
                                ),
                              ],
                            ),
                          ],
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _iconBtn(
    EndShiftColors pal,
    IconData icon, {
    VoidCallback? onTap,
    bool loading = false,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: pal.panel,
          border: Border.all(color: pal.rule),
        ),
        alignment: Alignment.center,
        child: loading
            ? SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 1.8,
                  color: pal.isDark ? pal.signal : pal.ink,
                ),
              )
            : Icon(icon, size: 16, color: pal.ink),
      ),
    );
  }

  Widget _buildEmptyState(EndShiftColors pal, S tr, AppController c) {
    if (c.weatherLoading) {
      return Center(
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: pal.isDark ? pal.signal : pal.ink,
        ),
      );
    }
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: EfBox(
          child: Row(
            children: [
              Icon(Icons.cloud_off_sharp, color: pal.ink2),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  tr.t('Weather unavailable — tap refresh to retry',
                      '天气暂时获取不到，点按右上角刷新重试',
                      '天氣暫時無法取得，點擊右上角重新整理'),
                  style: TextStyle(fontSize: 12.5, color: pal.ink2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeroCard(EndShiftColors pal, S tr, Weather w) {
    final dt = w.todayTempRange;
    final condColor = weatherIconColor(pal, w.iconKey);
    return EfBox(
      showTopAccent: true,
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${w.temp.round()}°',
                      style: EfMono.num(
                        52,
                        weight: FontWeight.w900,
                        color: pal.ink,
                        height: 0.95,
                        letterSpacing: -2.0,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tr.weatherDesc(w.code),
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: condColor == pal.ink2 ? pal.ink : condColor,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${tr.weatherFeels} ${w.feels.round()}°',
                              style: TextStyle(fontSize: 11.5, color: pal.ink2, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    if (w.todayMin != null && w.todayMax != null)
                      _colorBadge(
                        pal,
                        tr.t(
                          'Low ${w.todayMin!.round()}° · High ${w.todayMax!.round()}°',
                          '最低 ${w.todayMin!.round()}° · 最高 ${w.todayMax!.round()}°',
                          '最低 ${w.todayMin!.round()}° · 最高 ${w.todayMax!.round()}°',
                        ),
                        fg: pal.ink,
                        bg: pal.subPanel,
                        border: pal.rule,
                      ),
                    if (dt != null)
                      _colorBadge(
                        pal,
                        '${tr.weatherDeltaT} ${dt.toStringAsFixed(0)}°',
                        fg: pal.weatherSun,
                        bg: pal.weatherSun.withValues(alpha: 0.12),
                        border: pal.weatherSun.withValues(alpha: 0.45),
                      ),
                    if (w.todayPrecipProb != null)
                      _colorBadge(
                        pal,
                        tr.t(
                          'Rain ${w.todayPrecipProb}%',
                          '降水 ${w.todayPrecipProb}%',
                          '降水 ${w.todayPrecipProb}%',
                        ),
                        fg: pal.weatherRain,
                        bg: pal.weatherRain.withValues(alpha: 0.12),
                        border: pal.weatherRain.withValues(alpha: 0.45),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: condColor.withValues(alpha: 0.12),
              border: Border.all(color: condColor.withValues(alpha: 0.45)),
            ),
            child: Icon(weatherIconData(w.iconKey), size: 32, color: condColor),
          ),
        ],
      ),
    );
  }

  Widget _colorBadge(
    EndShiftColors pal,
    String text, {
    required Color fg,
    required Color bg,
    required Color border,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        border: Border.all(color: border),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }

  Widget _buildCommuteBanner(EndShiftColors pal, S tr, Weather w) {
    final rainProb = w.todayPrecipProb ?? 0;
    final barColor = (w.code >= 51 || rainProb >= 55) ? pal.weatherRain : pal.weatherGood;
    return Container(
      decoration: BoxDecoration(
        color: pal.panel,
        border: Border.all(color: pal.rule),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 24,
              color: barColor,
              alignment: Alignment.center,
              child: const Text(
                '!',
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                child: Text(
                  tr.commuteTip(w),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: pal.ink,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHourlySection(EndShiftColors pal, S tr, Weather w) {
    return EfBox(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          EfSectionHeader(title: tr.weatherHourly),
          const SizedBox(height: 10),
          SizedBox(
            height: 88,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: w.hourly.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (_, idx) {
                final h = w.hourly[idx];
                final isNow = idx == 0;
                final iconCol = isNow ? pal.onSignal : weatherIconColor(pal, h.iconKey);
                final rainCol = isNow
                    ? pal.onSignal.withValues(alpha: 0.85)
                    : (h.precipProb >= 40 ? pal.weatherRain : pal.ink2);
                return Container(
                  width: 58,
                  padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
                  decoration: BoxDecoration(
                    color: isNow ? pal.signal : pal.subPanel,
                    border: Border.all(
                      color: isNow
                          ? pal.signal
                          : (h.precipProb >= 50
                              ? pal.weatherRain.withValues(alpha: 0.4)
                              : pal.rule),
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isNow ? tr.t('Now', '现在', '現在') : h.hourLabel,
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          color: isNow ? pal.onSignal : pal.ink2,
                        ),
                      ),
                      Icon(
                        weatherIconData(h.iconKey),
                        size: 16,
                        color: iconCol,
                      ),
                      Text(
                        '${h.temp.round()}°',
                        style: EfMono.num(
                          12.5,
                          weight: FontWeight.w900,
                          color: isNow ? pal.onSignal : pal.ink,
                        ),
                      ),
                      Text(
                        h.precipProb >= 15 ? '${h.precipProb}%' : '—',
                        style: EfMono.tag(
                          8.5,
                          weight: FontWeight.w700,
                          color: rainCol,
                          letterSpacing: 0.1,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _build7DaySection(EndShiftColors pal, S tr, Weather w) {
    final days = w.daily.take(7).toList();
    double weekMin = days.first.tempMin;
    double weekMax = days.first.tempMax;
    for (final d in days) {
      if (d.tempMin < weekMin) weekMin = d.tempMin;
      if (d.tempMax > weekMax) weekMax = d.tempMax;
    }
    final span = (weekMax - weekMin).abs() < 1 ? 1.0 : (weekMax - weekMin);

    return EfBox(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EfSectionHeader(title: tr.weather7Day),
          const SizedBox(height: 8),
          for (int i = 0; i < days.length; i++) ...[
            if (i > 0) Divider(height: 1, color: pal.rule),
            _buildDayRow(pal, tr, days[i], i, weekMin, span),
          ],
        ],
      ),
    );
  }

  Widget _buildDayRow(
    EndShiftColors pal,
    S tr,
    DailyForecast day,
    int index,
    double weekMin,
    double span,
  ) {
    final expanded = _expandedDayIndex == index;
    final startFrac = ((day.tempMin - weekMin) / span).clamp(0.0, 0.9);
    final widthFrac = ((day.tempMax - day.tempMin) / span).clamp(0.1, 1.0 - startFrac);
    final iconCol = weatherIconColor(pal, day.iconKey);
    final lowCol = _tempColor(day.tempMin, pal.isDark);
    final highCol = _tempColor(day.tempMax, pal.isDark);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() {
        _expandedDayIndex = expanded ? null : index;
      }),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Column(
          children: [
            Row(
              children: [
                SizedBox(
                  width: 46,
                  child: Text(
                    _dayLabel(tr, day.date, index),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: index == 0 ? FontWeight.w800 : FontWeight.w600,
                      color: pal.ink,
                    ),
                  ),
                ),
                Icon(weatherIconData(day.iconKey), size: 17, color: iconCol),
                const SizedBox(width: 6),
                SizedBox(
                  width: 30,
                  child: Text(
                    day.precipProb >= 15 ? '${day.precipProb}%' : '',
                    style: EfMono.tag(
                      9.5,
                      weight: FontWeight.w700,
                      color: day.precipProb >= 40 ? pal.weatherRain : pal.ink2,
                      letterSpacing: 0.1,
                    ),
                  ),
                ),
                SizedBox(
                  width: 30,
                  child: Text(
                    '${day.tempMin.round()}°',
                    textAlign: TextAlign.right,
                    style: EfMono.num(11.5, weight: FontWeight.w700, color: lowCol),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: LayoutBuilder(
                    builder: (_, box) {
                      final totalW = box.maxWidth;
                      return Container(
                        height: 6,
                        color: pal.subPanel,
                        alignment: Alignment.centerLeft,
                        child: Container(
                          margin: EdgeInsets.only(left: totalW * startFrac),
                          width: (totalW * widthFrac).clamp(8.0, totalW),
                          height: 6,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [lowCol, highCol],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 30,
                  child: Text(
                    '${day.tempMax.round()}°',
                    textAlign: TextAlign.right,
                    style: EfMono.num(12, weight: FontWeight.w800, color: pal.ink),
                  ),
                ),
              ],
            ),
            if (expanded) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                color: pal.subPanel,
                child: Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    Text(
                      tr.weatherDesc(day.code),
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: pal.ink),
                    ),
                    Text(
                      '${tr.weatherDeltaT} ${day.tempRange.toStringAsFixed(1)}°C',
                      style: TextStyle(fontSize: 10.5, color: pal.ink2),
                    ),
                    if (day.windMax != null)
                      Text(
                        '${tr.t('Max Wind', '最大风速', '最大風速')} ${day.windMax!.toStringAsFixed(1)} km/h',
                        style: TextStyle(fontSize: 10.5, color: pal.ink2),
                      ),
                    if (day.sunrise != null && day.sunset != null)
                      Text(
                        '${tr.weatherSunrise} ${day.sunrise} · ${tr.weatherSunset} ${day.sunset}',
                        style: TextStyle(fontSize: 10.5, color: pal.ink2),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// v3.8 · 空气质量 / 紫外线与光照 / 体感温度 / 风力罗盘 2×2 工业监测面板
  Widget _buildEnvAndWindHud(
    BuildContext ctx,
    EndShiftColors pal,
    S tr,
    Weather w,
  ) {
    final aqiVal = w.aqi;
    final aqiFrac = aqiVal != null ? (aqiVal / 300.0).clamp(0.02, 1.0) : 0.05;
    final aqiLevel = tr.en ? w.aqiLevelEn : w.aqiLevelZh;
    final aqiAdvice = tr.en ? w.aqiAdviceEn : w.aqiAdviceZh;
    final aqiAccent = aqiVal == null
        ? pal.ink2
        : aqiVal <= 50
            ? const Color(0xFF22C55E)
            : aqiVal <= 100
                ? const Color(0xFFEAB308)
                : aqiVal <= 150
                    ? const Color(0xFFF97316)
                    : const Color(0xFFEF4444);

    final uvVal = w.uvIndex;
    final uvFrac = uvVal != null ? (uvVal / 11.0).clamp(0.02, 1.0) : 0.05;
    final uvLevel = tr.en ? w.uvLevelEn : w.uvLevelZh;
    final uvAdvice = tr.en ? w.uvAdviceEn : w.uvAdviceZh;
    final uvAccent = uvVal == null
        ? pal.ink2
        : uvVal < 3
            ? const Color(0xFF22C55E)
            : uvVal < 6
                ? const Color(0xFFEAB308)
                : uvVal < 8
                    ? const Color(0xFFF97316)
                    : const Color(0xFFEF4444);

    final feelsDiff = w.feels - w.temp;
    final feelsNote = feelsDiff <= -1.5
        ? tr.t('Feels cooler than actual', '体感更凉一些', '體感更涼一些')
        : feelsDiff >= 1.5
            ? tr.t('Feels warmer than actual', '体感偏闷热', '體感偏悶熱')
            : tr.t('Similar to actual temp', '与实际气温相近', '與實際氣溫相近');

    final windLevel = w.beaufortScale;
    final windDesc = tr.en ? w.beaufortDescEn : w.beaufortDescZh;

    return Column(
      children: [
        // Row 1: 空气质量 (AQI) + 紫外线与光照 (UV & Solar)
        SizedBox(
          height: 152,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: EfBox(
                  padding: const EdgeInsets.all(12),
                  onTap: () => _showMetricDetail(
                    ctx,
                    pal,
                    tr,
                    title: tr.t('Air Quality', '空气质量', '空氣品質'),
                    accentColor: aqiAccent,
                    rows: [
                      ('AQI (US)', aqiVal != null ? '$aqiVal ($aqiLevel)' : '—'),
                      ('PM2.5', w.pm25 != null ? '${w.pm25!.toStringAsFixed(1)} µg/m³' : '—'),
                      ('PM10', w.pm10 != null ? '${w.pm10!.toStringAsFixed(1)} µg/m³' : '—'),
                      (tr.t('Advice', '防护建议', '防護建議'), aqiAdvice),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.eco_outlined, size: 13, color: aqiAccent),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              tr.t('Air Quality', '空气质量', '空氣品質'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: pal.ink2,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            aqiLevel,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: pal.ink,
                              height: 1.05,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            aqiVal != null ? '$aqiVal' : '—',
                            style: EfMono.num(15, weight: FontWeight.w800, color: aqiAccent),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      _SpectrumBar(
                        fraction: aqiFrac,
                        colors: const [
                          Color(0xFF22C55E),
                          Color(0xFFEAB308),
                          Color(0xFFF97316),
                          Color(0xFFEF4444),
                          Color(0xFF7C3AED),
                        ],
                        dotBorder: pal.panel,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        aqiAdvice,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 10.5, color: pal.ink2, height: 1.25),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: EfBox(
                  padding: const EdgeInsets.all(12),
                  onTap: () => _showMetricDetail(
                    ctx,
                    pal,
                    tr,
                    title: tr.t('UV & Solar', '紫外线与光照', '紫外線與光照'),
                    accentColor: uvAccent,
                    rows: [
                      (tr.t('UV Index', '当前紫外线', '目前紫外線'), uvVal != null ? '${uvVal.toStringAsFixed(1)} ($uvLevel)' : '—'),
                      (tr.t('Today Peak UV', '今日峰值 UV', '今日峰值 UV'), w.uvIndexMax != null ? w.uvIndexMax!.toStringAsFixed(1) : '—'),
                      (tr.t('Solar Irradiance', '太阳光照强度', '太陽光照強度'), w.solarRadiation != null ? '${w.solarRadiation!.round()} W/m² (${w.solarLevel(en: tr.en)})' : '—'),
                      (tr.t('Protection', '防晒建议', '防曬建議'), uvAdvice),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.wb_sunny_outlined, size: 13, color: uvAccent),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              tr.t('UV & Solar', '紫外线指数', '紫外線指數'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: pal.ink2,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            uvLevel,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: pal.ink,
                              height: 1.05,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            uvVal != null ? '${uvVal.round()}' : '—',
                            style: EfMono.num(15, weight: FontWeight.w800, color: uvAccent),
                          ),
                          if (w.solarRadiation != null) ...[
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                              color: pal.subPanel,
                              child: Text(
                                '${w.solarRadiation!.round()}W',
                                style: EfMono.tag(8.5, weight: FontWeight.w700, color: pal.ink2),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 10),
                      _SpectrumBar(
                        fraction: uvFrac,
                        colors: const [
                          Color(0xFF22C55E),
                          Color(0xFFEAB308),
                          Color(0xFFF97316),
                          Color(0xFFEF4444),
                          Color(0xFFD946EF),
                        ],
                        dotBorder: pal.panel,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        uvAdvice,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 10.5, color: pal.ink2, height: 1.25),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        // Row 2: 体感温度 (Feels Like) + 风力罗盘 (Wind Compass)
        SizedBox(
          height: 174,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: EfBox(
                  padding: const EdgeInsets.all(12),
                  onTap: () => _showMetricDetail(
                    ctx,
                    pal,
                    tr,
                    title: tr.weatherFeels,
                    accentColor: _tempColor(w.feels, pal.isDark),
                    rows: [
                      (tr.weatherFeels, '${w.feels.toStringAsFixed(1)} °C'),
                      (tr.t('Actual Temp', '实际气温', '實際氣溫'), '${w.temp.toStringAsFixed(1)} °C'),
                      (tr.weatherHumidity, '${w.humidity}%'),
                      (tr.t('Assessment', '体感评估', '體感評估'), feelsNote),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.thermostat_outlined,
                            size: 13,
                            color: _tempColor(w.feels, pal.isDark),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              tr.weatherFeels,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: pal.ink2,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${w.feels.round()}°',
                        style: EfMono.num(30, weight: FontWeight.w900, color: pal.ink),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        tr.t(
                          'Actual: ${w.temp.round()}°',
                          '实际气温：${w.temp.round()}°',
                          '實際氣溫：${w.temp.round()}°',
                        ),
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: pal.ink,
                        ),
                      ),
                      const Spacer(),
                      const SizedBox(height: 6),
                      Text(
                        feelsNote,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 10.5, color: pal.ink2),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: EfBox(
                  padding: const EdgeInsets.all(12),
                  onTap: () => _showMetricDetail(
                    ctx,
                    pal,
                    tr,
                    title: tr.weatherWind,
                    accentColor: pal.weatherRain,
                    rows: [
                      (tr.t('Force', '蒲福风级', '蒲福風級'), tr.en ? 'Level $windLevel' : '$windLevel 级'),
                      (tr.t('Speed', '持续风速', '持續風速'), w.wind != null ? '${w.wind!.toStringAsFixed(1)} km/h' : '—'),
                      (tr.t('Gusts', '最大阵风', '最大陣風'), w.windGusts != null ? '${w.windGusts!.toStringAsFixed(1)} km/h' : '—'),
                      (tr.t('Direction', '风向方位角', '風向方位角'), w.windDirection != null ? '${tr.en ? w.windCompass : w.windDirZh} (${w.windDirection}°)' : '—'),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.air_sharp, size: 13, color: pal.weatherRain),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              tr.t('Wind', '风力罗盘', '風力羅盤'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: pal.ink2,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Center(
                        child: _WindCompassDial(
                          windDirectionDeg: w.windDirection ?? 45,
                          beaufortLevel: windLevel,
                          en: tr.en,
                          pal: pal,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        windDesc,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 10.5, color: pal.ink2),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// 2×2 核心大气参数网格：纯单语标题 + 语义光谱指示条（点击查看详情）
  Widget _buildTelemetryGrid(
    BuildContext ctx,
    EndShiftColors pal,
    S tr,
    Weather w,
  ) {
    final dew = w.effectiveDewPoint;
    final visKm = w.visibilityKm ?? 10.0;
    final visStr = w.visibilityKm != null ? '${w.visibilityKm!.toStringAsFixed(1)} km' : '—';
    final pressVal = w.pressureMsl ?? 1013.2;
    final pressStr = w.pressureMsl != null ? '${w.pressureMsl!.round()} hPa' : '—';
    final windVal = w.wind ?? 0.0;
    final windStr = w.wind != null ? '${w.wind!.toStringAsFixed(1)} km/h' : '—';

    final humFrac = (w.humidity / 100.0).clamp(0.0, 1.0);
    final visFrac = (visKm / 24.0).clamp(0.0, 1.0);
    final pressFrac = ((pressVal - 985.0) / 55.0).clamp(0.0, 1.0);
    final windFrac = (windVal / 45.0).clamp(0.0, 1.0);

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _metricTile(
                pal,
                icon: Icons.water_drop_outlined,
                accentColor: pal.weatherRain,
                title: tr.weatherHumidity,
                value: '${w.humidity}%',
                sub: '${tr.weatherDewPoint} ${dew.round()}°C',
                barFraction: humFrac,
                barColors: const [Color(0xFF94A3B8), Color(0xFF38BDF8), Color(0xFF0284C7)],
                onTap: () => _showMetricDetail(
                  ctx,
                  pal,
                  tr,
                  title: tr.weatherHumidity,
                  accentColor: pal.weatherRain,
                  chartValues: w.hourly.isNotEmpty
                      ? w.hourly.take(12).map((h) => (w.humidity + (h.precipProb - 50) * 0.25).clamp(20.0, 100.0)).toList()
                      : null,
                  rows: [
                    (tr.weatherHumidity, '${w.humidity}%'),
                    (tr.weatherDewPoint, '${dew.toStringAsFixed(1)} °C'),
                    (tr.weatherFeels, '${w.feels.toStringAsFixed(1)} °C'),
                    (
                      tr.t('Air Comfort', '体感状态', '體感狀態'),
                      w.humidity >= 75
                          ? tr.t('Humid', '偏潮湿', '偏潮濕')
                          : (w.humidity <= 35
                              ? tr.t('Dry', '空气偏干', '空氣偏乾')
                              : tr.t('Comfortable', '湿度适中', '濕度適中')),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _metricTile(
                pal,
                icon: Icons.visibility_outlined,
                accentColor: pal.weatherGood,
                title: tr.weatherVisibility,
                value: visStr,
                sub: w.cloudCover != null
                    ? '${tr.t('Cloud', '云量', '雲量')} ${w.cloudCover}%'
                    : tr.weatherDesc(w.code),
                barFraction: visFrac,
                barColors: const [Color(0xFFF59E0B), Color(0xFF2DD4BF), Color(0xFF22C55E)],
                onTap: () => _showMetricDetail(
                  ctx,
                  pal,
                  tr,
                  title: tr.weatherVisibility,
                  accentColor: pal.weatherGood,
                  rows: [
                    (tr.weatherVisibility, visStr),
                    (
                      tr.t('Cloud Cover', '云量', '雲量'),
                      w.cloudCover != null ? '${w.cloudCover}%' : '—',
                    ),
                    (
                      tr.t('Road Clarity', '通勤视线', '通勤視線'),
                      visKm >= 10
                          ? tr.t('Clear (>10 km)', '视野清晰', '視野清晰')
                          : tr.t('Reduced — drive carefully', '能见度偏低，注意慢行', '能見度偏低，注意慢行'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _metricTile(
                pal,
                icon: Icons.speed_outlined,
                accentColor: pal.weatherSun,
                title: tr.weatherPressure,
                value: pressStr,
                sub: pressVal >= 1016
                    ? tr.t('High · Stable', '偏高 · 稳定', '偏高 · 穩定')
                    : (pressVal <= 1006
                        ? tr.t('Low · Rain likely', '偏低 · 易降水', '偏低 · 易降水')
                        : tr.t('Normal', '气压平稳', '氣壓平穩')),
                barFraction: pressFrac,
                barColors: const [Color(0xFF38BDF8), Color(0xFF22C55E), Color(0xFFF59E0B)],
                onTap: () => _showMetricDetail(
                  ctx,
                  pal,
                  tr,
                  title: tr.weatherPressure,
                  accentColor: pal.weatherSun,
                  rows: [
                    (tr.weatherPressure, pressStr),
                    (tr.t('Standard Ref', '海平面标准值', '海平面標準值'), '1013.2 hPa'),
                    (
                      tr.t('Delta vs Std', '相对标准偏差', '相對標準偏差'),
                      w.pressureMsl != null
                          ? '${(w.pressureMsl! - 1013.2) >= 0 ? '+' : ''}${(w.pressureMsl! - 1013.2).toStringAsFixed(1)} hPa'
                          : '—',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: EfBox(
                padding: const EdgeInsets.all(12),
                onTap: () => _showMetricDetail(
                  ctx,
                  pal,
                  tr,
                  title: tr.weatherWind,
                  accentColor: pal.weatherRain,
                  rows: [
                    (tr.t('Speed', '持续风速', '持續風速'), windStr),
                    (
                      tr.t('Gusts', '最大阵风', '最大陣風'),
                      w.windGusts != null ? '${w.windGusts!.toStringAsFixed(1)} km/h' : '—',
                    ),
                    (
                      tr.t('Direction', '风向方位角', '風向方位角'),
                      w.windDirection != null ? '${w.windCompass} (${w.windDirection}°)' : '—',
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.air_sharp, size: 12, color: pal.weatherRain),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      tr.weatherWind,
                                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: pal.ink2),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  windStr,
                                  style: EfMono.num(16, weight: FontWeight.w900, color: pal.ink),
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${w.windCompass} ${w.windDirection ?? '—'}°',
                                style: EfMono.tag(9.5, color: pal.ink2, letterSpacing: 0.2),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        SizedBox(
                          width: 40,
                          height: 40,
                          child: CustomPaint(
                            painter: _CompassPainter(
                              degrees: (w.windDirection ?? 0).toDouble(),
                              ink: pal.ink,
                              rule: pal.rule,
                              accent: pal.weatherRain,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    _SpectrumBar(
                      fraction: windFrac,
                      colors: const [Color(0xFF22C55E), Color(0xFFFACC15), Color(0xFFFB923C), Color(0xFFEF4444)],
                      dotBorder: pal.panel,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _metricTile(
    EndShiftColors pal, {
    required IconData icon,
    required Color accentColor,
    required String title,
    required String value,
    required String sub,
    required double barFraction,
    required List<Color> barColors,
    required VoidCallback onTap,
  }) {
    return EfBox(
      padding: const EdgeInsets.all(12),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 12.5, color: accentColor),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: pal.ink2),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: EfMono.num(18, weight: FontWeight.w900, color: pal.ink),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            sub,
            style: TextStyle(fontSize: 10.5, color: pal.ink2),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),
          _SpectrumBar(
            fraction: barFraction,
            colors: barColors,
            dotBorder: pal.panel,
          ),
        ],
      ),
    );
  }

  /// 天文卡片：日出/日落暖琥珀太阳弧线 + 昼长 + 实时月相
  Widget _buildAstronomyCard(
    BuildContext ctx,
    EndShiftColors pal,
    S tr,
    Weather w,
  ) {
    final today = w.todayForecast;
    final rise = today?.sunrise ?? '06:55';
    final set = today?.sunset ?? '17:45';
    final daylightMin = today?.daylightSeconds != null
        ? (today!.daylightSeconds! / 60).round()
        : 650;
    final (moonIdx, moonIllum) = Weather.moonPhaseFor(DateTime.now());
    final moonLabel = tr.moonPhaseName(moonIdx);

    final now = DateTime.now();
    final nowMin = now.hour * 60 + now.minute;
    final riseMin = Pay.toMinutes(rise) ?? 415;
    final setMin = Pay.toMinutes(set) ?? 1065;
    final progress = setMin > riseMin
        ? ((nowMin - riseMin) / (setMin - riseMin)).clamp(0.0, 1.0)
        : 0.5;

    return EfBox(
      padding: const EdgeInsets.all(14),
      onTap: () => _showMetricDetail(
        ctx,
        pal,
        tr,
        title: tr.weatherAstronomy,
        accentColor: pal.weatherSun,
        rows: [
          (tr.weatherSunrise, rise),
          (tr.weatherSunset, set),
          (tr.weatherDaylight, Pay.durationText(daylightMin)),
          (tr.weatherMoonPhase, '$moonLabel ($moonIllum%)'),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              EfSectionHeader(title: tr.weatherAstronomy),
              Text(
                '$moonLabel · $moonIllum%',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: pal.ink2),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 62,
            child: CustomPaint(
              painter: _SolarArcPainter(
                progress: progress,
                isDay: w.isDay,
                ink: pal.ink,
                rule: pal.rule,
                sunColor: pal.weatherSun,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('${tr.weatherSunrise} $rise', style: EfMono.num(11.5, color: pal.ink)),
              Text(
                '${tr.weatherDaylight} ${Pay.durationText(daylightMin)}',
                style: TextStyle(fontSize: 10.5, color: pal.ink2),
              ),
              Text('${tr.weatherSunset} $set', style: EfMono.num(11.5, color: pal.ink)),
            ],
          ),
        ],
      ),
    );
  }

  void _showMetricDetail(
    BuildContext context,
    EndShiftColors pal,
    S tr, {
    required String title,
    required Color accentColor,
    required List<(String, String)> rows,
    List<double>? chartValues,
  }) {
    showNiriDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: pal.panel,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: pal.ink, width: 1.0),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              EfSectionHeader(title: title),
              if (chartValues != null && chartValues.length >= 3) ...[
                const SizedBox(height: 12),
                Container(
                  height: 74,
                  padding: const EdgeInsets.fromLTRB(6, 8, 6, 4),
                  decoration: BoxDecoration(
                    color: pal.subPanel,
                    border: Border.all(color: pal.rule),
                  ),
                  child: CustomPaint(
                    painter: _AreaSparklinePainter(
                      values: chartValues,
                      lineColor: accentColor,
                      gridColor: pal.rule,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              for (int i = 0; i < rows.length; i++)
                EfIndexedRow(
                  index: i + 1,
                  label: rows[i].$1,
                  value: rows[i].$2,
                  highlight: i == 0,
                ),
              const SizedBox(height: 14),
              EfChamferButton(
                label: tr.close,
                style: EfActionStyle.secondary,
                height: 40,
                onTap: () => Navigator.pop(ctx),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 语义光谱进度条 + 指示圆点（类似系统天气空气质量/湿度色带，保持克制极简高度）
class _SpectrumBar extends StatelessWidget {
  final double fraction;
  final List<Color> colors;
  final Color dotBorder;

  const _SpectrumBar({
    required this.fraction,
    required this.colors,
    required this.dotBorder,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (_, box) {
        final w = box.maxWidth;
        final pos = (fraction.clamp(0.0, 1.0) * (w - 8)).clamp(0.0, (w - 8).clamp(0.0, w));
        return SizedBox(
          height: 10,
          child: Stack(
            alignment: Alignment.centerLeft,
            children: [
              Container(
                height: 4,
                width: w,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: colors),
                ),
              ),
              Positioned(
                left: pos,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: dotBorder, width: 1.5),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AreaSparklinePainter extends CustomPainter {
  final List<double> values;
  final Color lineColor;
  final Color gridColor;

  const _AreaSparklinePainter({
    required this.values,
    required this.lineColor,
    required this.gridColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 0.8;
    for (int i = 1; i <= 2; i++) {
      final y = size.height * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final pts = <Offset>[];
    for (int i = 0; i < values.length; i++) {
      final x = size.width * i / (values.length - 1);
      final norm = (values[i] / 100.0).clamp(0.05, 0.98);
      final y = size.height * (1.0 - norm);
      pts.add(Offset(x, y));
    }

    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (int i = 1; i < pts.length; i++) {
      final prev = pts[i - 1];
      final cur = pts[i];
      final midX = (prev.dx + cur.dx) / 2;
      path.cubicTo(midX, prev.dy, midX, cur.dy, cur.dx, cur.dy);
    }

    final area = Path.from(path)
      ..lineTo(pts.last.dx, size.height)
      ..lineTo(pts.first.dx, size.height)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            lineColor.withValues(alpha: 0.34),
            lineColor.withValues(alpha: 0.02),
          ],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = lineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
    canvas.drawCircle(pts.first, 3.5, Paint()..color = Colors.white);
    canvas.drawCircle(
      pts.first,
      3.5,
      Paint()
        ..color = lineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  @override
  bool shouldRepaint(covariant _AreaSparklinePainter old) => old.values != values;
}

class _CompassPainter extends CustomPainter {
  final double degrees;
  final Color ink;
  final Color rule;
  final Color accent;

  const _CompassPainter({
    required this.degrees,
    required this.ink,
    required this.rule,
    required this.accent,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2 - 2;
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..color = rule
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    final tickPaint = Paint()
      ..color = ink.withValues(alpha: 0.45)
      ..strokeWidth = 1.0;
    for (int i = 0; i < 4; i++) {
      final a = i * math.pi / 2;
      canvas.drawLine(
        Offset(center.dx + (r - 3) * math.cos(a), center.dy + (r - 3) * math.sin(a)),
        Offset(center.dx + r * math.cos(a), center.dy + r * math.sin(a)),
        tickPaint,
      );
    }
    final rad = (degrees - 90) * math.pi / 180;
    final tip = Offset(center.dx + (r - 5) * math.cos(rad), center.dy + (r - 5) * math.sin(rad));
    final tail = Offset(center.dx - (r - 8) * math.cos(rad), center.dy - (r - 8) * math.sin(rad));
    canvas.drawLine(
      tail,
      tip,
      Paint()
        ..color = ink
        ..strokeWidth = 1.8,
    );
    canvas.drawCircle(tip, 3.0, Paint()..color = accent);
  }

  @override
  bool shouldRepaint(covariant _CompassPainter old) => old.degrees != degrees;
}

class _SolarArcPainter extends CustomPainter {
  final double progress;
  final bool isDay;
  final Color ink;
  final Color rule;
  final Color sunColor;

  const _SolarArcPainter({
    required this.progress,
    required this.isDay,
    required this.ink,
    required this.rule,
    required this.sunColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final horizonY = size.height - 8;
    canvas.drawLine(
      Offset(0, horizonY),
      Offset(size.width, horizonY),
      Paint()
        ..color = rule
        ..strokeWidth = 1.0,
    );

    final rect = Rect.fromLTRB(12, 8, size.width - 12, horizonY * 2 - 8);
    canvas.drawArc(
      rect,
      math.pi,
      math.pi,
      false,
      Paint()
        ..color = rule
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    canvas.drawArc(
      rect,
      math.pi,
      math.pi * progress,
      false,
      Paint()
        ..color = isDay ? sunColor : ink.withValues(alpha: 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    final angle = math.pi + math.pi * progress;
    final cx = rect.center.dx + (rect.width / 2) * math.cos(angle);
    final cy = rect.center.dy + (rect.height / 2) * math.sin(angle);
    canvas.drawCircle(Offset(cx, cy), 5.5, Paint()..color = sunColor);
    canvas.drawCircle(
      Offset(cx, cy),
      5.5,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(covariant _SolarArcPainter old) =>
      old.progress != progress || old.isDay != isDay;
}

String _dayLabel(S tr, String dateStr, int index) {
  if (index == 0) return tr.today;
  if (index == 1) return tr.tomorrow;
  final d = DateTime.tryParse(dateStr);
  if (d == null) return dateStr;
  return tr.weekdayShort(d.weekday);
}

/// 城市选择与在线搜索弹窗（终末地工业风）
Future<void> showCityPickerSheet(BuildContext context, AppController controller) {
  final pal = EndShiftColors.of(context);
  final searchCtrl = TextEditingController();
  List<CityInfo> remoteResults = [];
  bool searching = false;
  String? searchHint;

  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    sheetAnimationStyle: NiriTransitions.sheet,
    backgroundColor: pal.panel,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.zero,
      side: BorderSide(color: pal.rule, width: 1.0),
    ),
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setModalState) {
          final c = EndShiftColors.of(ctx);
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
                  searchHint = tr.t(
                    'No results for "$q"',
                    '未找到「$q」，试试输入地级市或区县名',
                    '未找到「$q」，試試輸入城市或區縣名',
                  );
                }
              });
            } catch (_) {
              setModalState(() {
                searching = false;
                searchHint = tr.t(
                  'Search failed — check network or choose a preset below',
                  '在线搜索失败，请检查网络或直接选择下方预设城市',
                  '線上搜尋失敗，請檢查網路或選擇下方預設城市',
                );
              });
            }
          }

          final otherCities = cities.skip(dongguanTowns.length).toList();

          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.75,
            minChildSize: 0.45,
            maxChildSize: 0.92,
            builder: (_, scrollCtrl) => Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 12,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
              ),
              child: ListView(
                controller: scrollCtrl,
                children: [
                  SizedBox(
                    height: 12,
                    child: EfHatch(
                      child: Center(
                        child: Container(width: 40, height: 3, color: c.ink),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  EfSectionHeader(
                                        title: tr.cityPickerTitle,
                    trailing: IconButton(
                      icon: Icon(Icons.close_sharp, color: c.ink2),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: searchCtrl,
                          textInputAction: TextInputAction.search,
                          style: TextStyle(color: c.ink, fontSize: 13.5),
                          onSubmitted: (_) => doSearch(),
                          decoration: InputDecoration(
                            hintText: tr.citySearchHint,
                            prefixIcon: const Icon(Icons.search_sharp, size: 18),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 78,
                        child: EfChamferButton(
                          label: searching ? '...' : tr.search,
                          style: EfActionStyle.primary,
                          height: 42,
                          onTap: searching ? null : doSearch,
                        ),
                      ),
                    ],
                  ),
                  if (searchHint != null) ...[
                    const SizedBox(height: 8),
                    Text(searchHint!, style: TextStyle(fontSize: 12, color: c.ink2)),
                  ],
                  if (remoteResults.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Text(
                      tr.t('Search Results', '搜索结果', '搜尋結果'),
                      style: EfMono.tag(10, color: c.ink2),
                    ),
                    const SizedBox(height: 6),
                    for (int i = 0; i < remoteResults.length; i++)
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          Navigator.pop(ctx);
                          controller.selectCity(remoteResults[i]);
                        },
                        child: EfIndexedRow(
                          index: i + 1,
                          label: remoteResults[i].name,
                          subtitle: remoteResults[i].region,
                          value: 'SELECT',
                        ),
                      ),
                  ],
                  const SizedBox(height: 14),
                  Text(
                    tr.dgTownsSection,
                    style: EfMono.tag(10, color: c.ink2),
                  ),
                  const SizedBox(height: 8),
                  EfOptionGrid<CityInfo>(
                    columns: 3,
                    itemHeight: 36,
                    selected: dongguanTowns
                        .where((e) => e.name == controller.city)
                        .firstOrNull,
                    options: [
                      for (final item in dongguanTowns) (item, item.name),
                    ],
                    onSelected: (item) {
                      Navigator.pop(ctx);
                      controller.selectCity(item);
                    },
                  ),
                  const SizedBox(height: 16),
                  Text(
                    tr.majorCitiesSection,
                    style: EfMono.tag(10, color: c.ink2),
                  ),
                  const SizedBox(height: 8),
                  EfOptionGrid<CityInfo>(
                    columns: 3,
                    itemHeight: 36,
                    selected: otherCities
                        .where((e) => e.name == controller.city)
                        .firstOrNull,
                    options: [
                      for (final item in otherCities) (item, item.name),
                    ],
                    onSelected: (item) {
                      Navigator.pop(ctx);
                      controller.selectCity(item);
                    },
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

/// 终末地瑞士工业风 · 圆形风力罗盘（带 36 刻度环、风向箭头与居中风级）
class _WindCompassDial extends StatelessWidget {
  final int windDirectionDeg;
  final int beaufortLevel;
  final bool en;
  final EndShiftColors pal;

  const _WindCompassDial({
    required this.windDirectionDeg,
    required this.beaufortLevel,
    required this.en,
    required this.pal,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 92,
      height: 92,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size.square(92),
            painter: _WindCompassPainter(
              deg: windDirectionDeg.toDouble(),
              tickColor: pal.rule,
              arrowColor: pal.ink,
              accentColor: pal.weatherRain,
              centerBg: pal.subPanel,
            ),
          ),
          Positioned(
            top: 2,
            child: Text(
              en ? 'N' : '北',
              style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w800, color: pal.ink2),
            ),
          ),
          Positioned(
            bottom: 2,
            child: Text(
              en ? 'S' : '南',
              style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w700, color: pal.ink2),
            ),
          ),
          Positioned(
            left: 3,
            child: Text(
              en ? 'W' : '西',
              style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w700, color: pal.ink2),
            ),
          ),
          Positioned(
            right: 3,
            child: Text(
              en ? 'E' : '东',
              style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w700, color: pal.ink2),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$beaufortLevel',
                style: EfMono.num(16, weight: FontWeight.w900, color: pal.ink, height: 1.0),
              ),
              Text(
                en ? 'BFT' : '级',
                style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w700, color: pal.ink2),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WindCompassPainter extends CustomPainter {
  final double deg;
  final Color tickColor;
  final Color arrowColor;
  final Color accentColor;
  final Color centerBg;

  _WindCompassPainter({
    required this.deg,
    required this.tickColor,
    required this.arrowColor,
    required this.accentColor,
    required this.centerBg,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final rOuter = size.width / 2 - 12;
    final rInner = rOuter - 5;

    final tickPaint = Paint()
      ..color = tickColor
      ..strokeWidth = 1.1;

    for (int i = 0; i < 36; i++) {
      final angle = i * 10 * math.pi / 180.0;
      final isCardinal = i % 9 == 0;
      final r1 = isCardinal ? rInner - 1.5 : rInner;
      final p1 = Offset(c.dx + r1 * math.sin(angle), c.dy - r1 * math.cos(angle));
      final p2 = Offset(c.dx + rOuter * math.sin(angle), c.dy - rOuter * math.cos(angle));
      canvas.drawLine(p1, p2, tickPaint);
    }

    // Center badge disk
    canvas.drawCircle(c, 18, Paint()..color = centerBg);
    canvas.drawCircle(
      c,
      18,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = tickColor,
    );

    // Wind vector arrow (blowing FROM deg -> TO deg + 180)
    final radFrom = deg * math.pi / 180.0;
    final radTo = (deg + 180.0) * math.pi / 180.0;

    final tailPt = Offset(c.dx + rOuter * math.sin(radFrom), c.dy - rOuter * math.cos(radFrom));
    final tipPt = Offset(c.dx + rOuter * math.sin(radTo), c.dy - rOuter * math.cos(radTo));

    final linePaint = Paint()
      ..color = accentColor
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;

    final tailEdge = Offset(c.dx + 19 * math.sin(radFrom), c.dy - 19 * math.cos(radFrom));
    final tipEdge = Offset(c.dx + 19 * math.sin(radTo), c.dy - 19 * math.cos(radTo));

    canvas.drawLine(tailPt, tailEdge, linePaint);
    canvas.drawLine(tipEdge, tipPt, linePaint);

    // Tail dot
    canvas.drawCircle(tailPt, 3.0, Paint()..color = accentColor);

    // Arrowhead at tipPt
    final headLen = 6.5;
    final wing1 = Offset(
      tipPt.dx - headLen * math.sin(radTo - 0.45),
      tipPt.dy + headLen * math.cos(radTo - 0.45),
    );
    final wing2 = Offset(
      tipPt.dx - headLen * math.sin(radTo + 0.45),
      tipPt.dy + headLen * math.cos(radTo + 0.45),
    );
    final headPath = Path()
      ..moveTo(tipPt.dx, tipPt.dy)
      ..lineTo(wing1.dx, wing1.dy)
      ..lineTo(wing2.dx, wing2.dy)
      ..close();
    canvas.drawPath(headPath, Paint()..color = arrowColor);
  }

  @override
  bool shouldRepaint(covariant _WindCompassPainter oldDelegate) =>
      oldDelegate.deg != deg || oldDelegate.accentColor != accentColor;
}

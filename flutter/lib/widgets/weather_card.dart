/// EndShift v3.2 · Native-Grade Embedded Weather System & City Selector
/// Essential atmospheric & astronomical telemetry only (no lifestyle indices / pollen):
/// Temp + Feels + ΔT, 24H Hourly strip, 7-Day expandable forecast with range bars,
/// tappable Humidity/Dew Point, Visibility, Pressure, Wind Compass, and Solar Arc + Moon Phase.
library;

import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme.dart';
import '../app_controller.dart';
import '../ef/marks.dart';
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

/// 完整内嵌气象系统弹层（顺滑 DraggableScrollableSheet，每项参数均可点击下钻详情）
Future<void> showWeatherForecastSheet(
  BuildContext context,
  AppController controller,
) {
  final c = EndShiftColors.of(context);
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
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
                            child: EfSectionHeader(
                              en: 'METEO // ${c.cityInfo.lat.toStringAsFixed(2)}°N ${c.cityInfo.lon.toStringAsFixed(2)}°E',
                              title: c.city,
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
                            _buildTelemetryGrid(ctx, pal, tr, w),
                            const SizedBox(height: 12),
                            _buildAstronomyCard(ctx, pal, tr, w),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  w.fromCache ? 'OFFLINE CACHE' : 'OPEN-METEO LIVE',
                                  style: EfMono.tag(9, color: pal.ink2, letterSpacing: 0.8),
                                ),
                                Text(
                                  'UPD ${Pay.pad2(w.updatedAt.hour)}:${Pay.pad2(w.updatedAt.minute)} · ${tr.weatherTapDetail}',
                                  style: EfMono.tag(9, color: pal.ink2, letterSpacing: 0.4),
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
                                color: pal.ink,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${tr.weatherFeels} ${w.feels.round()}°',
                              style: EfMono.tag(10.5, color: pal.ink2, letterSpacing: 0.4),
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
                      _badge(
                        pal,
                        'L ${w.todayMin!.round()}° / H ${w.todayMax!.round()}°',
                        false,
                      ),
                    if (dt != null)
                      _badge(
                        pal,
                        'ΔT ${dt.toStringAsFixed(0)}°C',
                        true,
                      ),
                    if (w.todayPrecipProb != null)
                      _badge(
                        pal,
                        'RAIN ${w.todayPrecipProb}%',
                        false,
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
              color: pal.subPanel,
              border: Border.all(color: pal.rule),
            ),
            child: Icon(weatherIconData(w.iconKey), size: 32, color: pal.ink),
          ),
        ],
      ),
    );
  }

  Widget _badge(EndShiftColors pal, String text, bool highlight) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: highlight ? pal.signal : pal.subPanel,
        border: Border.all(color: highlight ? pal.signal : pal.rule),
      ),
      child: Text(
        text,
        style: EfMono.tag(
          10,
          weight: FontWeight.w800,
          color: highlight ? pal.onSignal : pal.ink,
          letterSpacing: 0.4,
        ),
      ),
    );
  }

  Widget _buildCommuteBanner(EndShiftColors pal, S tr, Weather w) {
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
              color: pal.signal,
              alignment: Alignment.center,
              child: Text(
                '!',
                style: EfMono.num(13, weight: FontWeight.w900, color: pal.onSignal),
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
          Text(
            '// 24H HOURLY · ${tr.weatherHourly}',
            style: EfMono.tag(9.5, color: pal.ink2, letterSpacing: 1.0),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 86,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: w.hourly.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (_, idx) {
                final h = w.hourly[idx];
                final isNow = idx == 0;
                return Container(
                  width: 56,
                  padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
                  decoration: BoxDecoration(
                    color: isNow ? pal.signal : pal.subPanel,
                    border: Border.all(color: isNow ? pal.signal : pal.rule),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isNow ? 'NOW' : h.hourLabel,
                        style: EfMono.tag(
                          9,
                          weight: FontWeight.w800,
                          color: isNow ? pal.onSignal : pal.ink2,
                          letterSpacing: 0.2,
                        ),
                      ),
                      Icon(
                        weatherIconData(h.iconKey),
                        size: 16,
                        color: isNow ? pal.onSignal : pal.ink,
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
                          color: isNow
                              ? pal.onSignal.withValues(alpha: 0.8)
                              : pal.ink2,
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
          Text(
            '// 7-DAY FORECAST · ${tr.weather7Day}',
            style: EfMono.tag(9.5, color: pal.ink2, letterSpacing: 1.0),
          ),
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
                Icon(weatherIconData(day.iconKey), size: 17, color: pal.ink),
                const SizedBox(width: 6),
                SizedBox(
                  width: 30,
                  child: Text(
                    day.precipProb >= 15 ? '${day.precipProb}%' : '',
                    style: EfMono.tag(9.5, color: pal.ink2, letterSpacing: 0.1),
                  ),
                ),
                SizedBox(
                  width: 30,
                  child: Text(
                    '${day.tempMin.round()}°',
                    textAlign: TextAlign.right,
                    style: EfMono.num(11.5, weight: FontWeight.w600, color: pal.ink2),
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
                          width: (totalW * widthFrac).clamp(6.0, totalW),
                          height: 6,
                          color: index == 0 ? pal.signal : pal.ink,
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
                      'ΔT ${day.tempRange.toStringAsFixed(1)}°C',
                      style: EfMono.tag(10, color: pal.ink2),
                    ),
                    if (day.windMax != null)
                      Text(
                        'MAX WIND ${day.windMax!.toStringAsFixed(1)} km/h',
                        style: EfMono.tag(10, color: pal.ink2),
                      ),
                    if (day.sunrise != null && day.sunset != null)
                      Text(
                        '☀ ${day.sunrise}–${day.sunset}',
                        style: EfMono.tag(10, color: pal.ink2),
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

  /// 2×2 核心大气参数网格：湿度+露点、能见度、气压、风向罗盘+风速（每项可点击看详情）
  Widget _buildTelemetryGrid(
    BuildContext ctx,
    EndShiftColors pal,
    S tr,
    Weather w,
  ) {
    final dew = w.effectiveDewPoint;
    final visStr = w.visibilityKm != null ? '${w.visibilityKm!.toStringAsFixed(1)} km' : '—';
    final pressStr = w.pressureMsl != null ? '${w.pressureMsl!.round()} hPa' : '—';
    final windStr = w.wind != null ? '${w.wind!.toStringAsFixed(1)} km/h' : '—';

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _metricTile(
                pal,
                tag: '01 // HUMIDITY',
                title: tr.weatherHumidity,
                value: '${w.humidity}%',
                sub: '${tr.weatherDewPoint} ${dew.round()}°C',
                onTap: () => _showMetricDetail(
                  ctx,
                  pal,
                  tr,
                  enTag: 'HUMIDITY & DEW POINT',
                  title: tr.weatherHumidity,
                  rows: [
                    (tr.weatherHumidity, '${w.humidity}%'),
                    (tr.weatherDewPoint, '${dew.toStringAsFixed(1)} °C'),
                    (tr.weatherFeels, '${w.feels.toStringAsFixed(1)} °C'),
                    (
                      tr.t('Air Comfort', '体感状态', '體感狀態'),
                      w.humidity >= 75
                          ? tr.t('Humid / Muggy', '偏潮湿', '偏潮濕')
                          : (w.humidity <= 35
                              ? tr.t('Dry Air', '空气偏干', '空氣偏乾')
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
                tag: '02 // VISIBILITY',
                title: tr.weatherVisibility,
                value: visStr,
                sub: w.cloudCover != null
                    ? 'CLOUD ${w.cloudCover}%'
                    : tr.weatherDesc(w.code),
                onTap: () => _showMetricDetail(
                  ctx,
                  pal,
                  tr,
                  enTag: 'OPTICAL VISIBILITY',
                  title: tr.weatherVisibility,
                  rows: [
                    (tr.weatherVisibility, visStr),
                    (
                      tr.t('Cloud Cover', '云量', '雲量'),
                      w.cloudCover != null ? '${w.cloudCover}%' : '—',
                    ),
                    (
                      tr.t('Road Clarity', '通勤视线', '通勤視線'),
                      (w.visibilityKm ?? 10) >= 10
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
                tag: '03 // PRESSURE',
                title: tr.weatherPressure,
                value: pressStr,
                sub: (w.pressureMsl ?? 1013) >= 1016
                    ? tr.t('High · Stable', '偏高 · 稳定', '偏高 · 穩定')
                    : ((w.pressureMsl ?? 1013) <= 1006
                        ? tr.t('Low · Rain likely', '偏低 · 易降水', '偏低 · 易降水')
                        : tr.t('Standard 1013 hPa', '标准大气压附近', '標準大氣壓附近')),
                onTap: () => _showMetricDetail(
                  ctx,
                  pal,
                  tr,
                  enTag: 'SEA-LEVEL BAROMETER',
                  title: tr.weatherPressure,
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
                  enTag: 'WIND VECTOR & GUSTS',
                  title: tr.weatherWind,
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
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '04 // WIND',
                            style: EfMono.tag(8.5, color: pal.ink2, letterSpacing: 0.7),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            tr.weatherWind,
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: pal.ink2),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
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
                            style: EfMono.tag(9.5, color: pal.ink2),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    SizedBox(
                      width: 42,
                      height: 42,
                      child: CustomPaint(
                        painter: _CompassPainter(
                          degrees: (w.windDirection ?? 0).toDouble(),
                          ink: pal.ink,
                          rule: pal.rule,
                          signal: pal.signal,
                        ),
                      ),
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
    required String tag,
    required String title,
    required String value,
    required String sub,
    required VoidCallback onTap,
  }) {
    return EfBox(
      padding: const EdgeInsets.all(12),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tag, style: EfMono.tag(8.5, color: pal.ink2, letterSpacing: 0.7)),
          const SizedBox(height: 2),
          Text(
            title,
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: pal.ink2),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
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
            style: EfMono.tag(9.5, color: pal.ink2, letterSpacing: 0.3),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  /// 天文卡片：日出/日落太阳弧线 + 昼长 + 实时月相（点击可查看详情）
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

    // Calculate current sun progress along arc (0.0 .. 1.0)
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
        enTag: 'SOLAR & LUNAR EPHEMERIS',
        title: tr.weatherAstronomy,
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
              Text(
                '// 05 · ${tr.weatherAstronomy}',
                style: EfMono.tag(9.5, color: pal.ink2, letterSpacing: 0.8),
              ),
              Text(
                '$moonLabel · $moonIllum%',
                style: EfMono.tag(9.5, weight: FontWeight.w800, color: pal.ink),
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
                signal: pal.signal,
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
                style: EfMono.tag(10, color: pal.ink2),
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
    required String enTag,
    required String title,
    required List<(String, String)> rows,
  }) {
    showDialog(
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
              EfSectionHeader(en: enTag, title: title),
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

class _CompassPainter extends CustomPainter {
  final double degrees;
  final Color ink;
  final Color rule;
  final Color signal;

  const _CompassPainter({
    required this.degrees,
    required this.ink,
    required this.rule,
    required this.signal,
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
    // Cardinal ticks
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
    // Wind arrow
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
    canvas.drawCircle(tip, 3.0, Paint()..color = signal);
  }

  @override
  bool shouldRepaint(covariant _CompassPainter old) => old.degrees != degrees;
}

class _SolarArcPainter extends CustomPainter {
  final double progress;
  final bool isDay;
  final Color ink;
  final Color rule;
  final Color signal;

  const _SolarArcPainter({
    required this.progress,
    required this.isDay,
    required this.ink,
    required this.rule,
    required this.signal,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final horizonY = size.height - 8;
    // Horizon line
    canvas.drawLine(
      Offset(0, horizonY),
      Offset(size.width, horizonY),
      Paint()
        ..color = rule
        ..strokeWidth = 1.0,
    );

    // Semicircular arc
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

    // Active progress arc
    canvas.drawArc(
      rect,
      math.pi,
      math.pi * progress,
      false,
      Paint()
        ..color = isDay ? signal : ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    // Sun indicator dot
    final angle = math.pi + math.pi * progress;
    final cx = rect.center.dx + (rect.width / 2) * math.cos(angle);
    final cy = rect.center.dy + (rect.height / 2) * math.sin(angle);
    canvas.drawCircle(Offset(cx, cy), 5.5, Paint()..color = signal);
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
                    en: 'LOCATION // SELECT',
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
                      '// ${tr.t('SEARCH RESULTS', '搜索结果', '搜尋結果')}',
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
                    '// ${tr.dgTownsSection}',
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
                    '// ${tr.majorCitiesSection}',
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

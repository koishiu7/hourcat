/// EndShift v3.2 · Embedded System-Grade Weather Service (Open-Meteo Free API)
/// Supports 24H hourly forecast, 7-day daily forecast, humidity/dew point,
/// visibility, sea-level pressure, wind direction/gusts, and solar/lunar astronomy.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'package:http/http.dart' as http;

class CityInfo {
  final String name;
  final double lat;
  final double lon;
  final String region;

  const CityInfo(this.name, this.lat, this.lon, {this.region = ''});

  Map<String, dynamic> toJson() => {
        'name': name,
        'lat': lat,
        'lon': lon,
        'region': region,
      };

  factory CityInfo.fromJson(Map<String, dynamic> json) {
    return CityInfo(
      json['name'] as String? ?? '东莞大宁',
      (json['lat'] as num?)?.toDouble() ?? 22.816,
      (json['lon'] as num?)?.toDouble() ?? 113.789,
      region: json['region'] as String? ?? '',
    );
  }
}

class HourlyForecast {
  final String timeIso; // YYYY-MM-DDTHH:MM
  final double temp;
  final int code;
  final int precipProb;
  final double wind;

  const HourlyForecast({
    required this.timeIso,
    required this.temp,
    required this.code,
    required this.precipProb,
    this.wind = 0,
  });

  String get hourLabel {
    final idx = timeIso.indexOf('T');
    if (idx >= 0 && timeIso.length >= idx + 6) {
      return timeIso.substring(idx + 1, idx + 6);
    }
    return timeIso;
  }

  String get iconKey => weatherCodeIconKey(code);

  Map<String, dynamic> toJson() => {
        'timeIso': timeIso,
        'temp': temp,
        'code': code,
        'precipProb': precipProb,
        'wind': wind,
      };

  factory HourlyForecast.fromJson(Map<String, dynamic> json) {
    return HourlyForecast(
      timeIso: json['timeIso'] as String? ?? '',
      temp: (json['temp'] as num?)?.toDouble() ?? 0,
      code: (json['code'] as num?)?.round() ?? 0,
      precipProb: (json['precipProb'] as num?)?.round() ?? 0,
      wind: (json['wind'] as num?)?.toDouble() ?? 0,
    );
  }
}

class DailyForecast {
  final String date; // YYYY-MM-DD
  final double tempMax;
  final double tempMin;
  final int code;
  final int precipProb;
  final String? sunrise; // HH:MM
  final String? sunset; // HH:MM
  final double? daylightSeconds;
  final double? windMax;

  const DailyForecast({
    required this.date,
    required this.tempMax,
    required this.tempMin,
    required this.code,
    required this.precipProb,
    this.sunrise,
    this.sunset,
    this.daylightSeconds,
    this.windMax,
  });

  String get desc => weatherCodeName(code);
  String get iconKey => weatherCodeIconKey(code);
  double get tempRange => (tempMax - tempMin).abs();

  Map<String, dynamic> toJson() => {
        'date': date,
        'tempMax': tempMax,
        'tempMin': tempMin,
        'code': code,
        'precipProb': precipProb,
        if (sunrise != null) 'sunrise': sunrise,
        if (sunset != null) 'sunset': sunset,
        if (daylightSeconds != null) 'daylightSeconds': daylightSeconds,
        if (windMax != null) 'windMax': windMax,
      };

  factory DailyForecast.fromJson(Map<String, dynamic> json) {
    return DailyForecast(
      date: json['date'] as String? ?? '',
      tempMax: (json['tempMax'] as num?)?.toDouble() ?? 0,
      tempMin: (json['tempMin'] as num?)?.toDouble() ?? 0,
      code: (json['code'] as num?)?.round() ?? 0,
      precipProb: (json['precipProb'] as num?)?.round() ?? 0,
      sunrise: json['sunrise'] as String?,
      sunset: json['sunset'] as String?,
      daylightSeconds: (json['daylightSeconds'] as num?)?.toDouble(),
      windMax: (json['windMax'] as num?)?.toDouble(),
    );
  }
}

class Weather {
  final double temp;
  final double feels;
  final int humidity;
  final double? wind;
  final int code;
  final String city;
  final bool isDay;
  final List<DailyForecast> daily;
  final List<HourlyForecast> hourly;
  final double? pressureMsl; // hPa
  final double? visibilityKm; // km
  final int? windDirection; // degrees 0-359
  final double? windGusts; // km/h
  final double? dewPoint; // °C
  final int? cloudCover; // %
  final DateTime updatedAt;
  final bool fromCache;

  const Weather({
    required this.temp,
    required this.feels,
    required this.humidity,
    this.wind,
    required this.code,
    required this.city,
    this.isDay = true,
    this.daily = const [],
    this.hourly = const [],
    this.pressureMsl,
    this.visibilityKm,
    this.windDirection,
    this.windGusts,
    this.dewPoint,
    this.cloudCover,
    required this.updatedAt,
    this.fromCache = false,
  });

  String get desc => weatherCodeName(code);
  String get iconKey => weatherCodeIconKey(code);

  DailyForecast? get todayForecast => daily.isNotEmpty ? daily.first : null;
  double? get todayMax => todayForecast?.tempMax;
  double? get todayMin => todayForecast?.tempMin;
  int? get todayPrecipProb => todayForecast?.precipProb;

  double? get todayTempRange {
    if (todayMax == null || todayMin == null) return null;
    return (todayMax! - todayMin!).abs();
  }

  /// Magnus-formula fallback dew point when API omits dew_point_2m
  double get effectiveDewPoint {
    if (dewPoint != null) return dewPoint!;
    final rh = humidity.clamp(1, 100) / 100.0;
    const a = 17.27;
    const b = 237.7;
    final gamma = (a * temp) / (b + temp) + math.log(rh);
    return (b * gamma) / (a - gamma);
  }

  /// Compass direction abbreviation (N, NE, E, SE, S, SW, W, NW)
  String get windCompass {
    final deg = windDirection;
    if (deg == null) return '—';
    const dirs = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];
    return dirs[((deg % 360) / 45).round() % 8];
  }

  /// Moon phase illumination fraction & index (0..7) calculated astronomically
  static (int phaseIndex, int illumPct) moonPhaseFor(DateTime dt) {
    // Known new moon reference: 2000-01-06 18:14 UTC
    final ref = DateTime.utc(2000, 1, 6, 18, 14);
    const synodicMonth = 29.53058867;
    final days = dt.toUtc().difference(ref).inSeconds / 86400.0;
    final age = ((days % synodicMonth) + synodicMonth) % synodicMonth;
    final frac = age / synodicMonth;
    final idx = (frac * 8).round() % 8;
    final illum = ((1 - math.cos(2 * math.pi * frac)) / 2 * 100).round();
    return (idx, illum);
  }

  /// 通勤穿衣与带伞小贴士
  String get commuteTip {
    final rainProb = todayPrecipProb ?? 0;
    if (code >= 95) {
      return '有雷阵雨，上下班注意避雨与雷电安全';
    }
    if ((code >= 51 && code <= 67) || (code >= 80 && code <= 82) || rainProb >= 55) {
      return '降水概率 $rainProb%，出门记得随身带伞';
    }
    if (temp >= 33 || feels >= 35) {
      return '天气炎热，注意防晒补水，小心中暑';
    }
    if (temp <= 12) {
      return '早晚偏凉，通勤记得加件防风外套';
    }
    if ((wind ?? 0) >= 28) {
      return '阵风较大，骑行或步行通勤注意安全';
    }
    if (code == 45 || code == 48) {
      return '有雾能见度偏低，通勤路上注意慢行';
    }
    return '天气舒爽，祝今天顺顺利利、准点收工';
  }

  Weather copyWith({bool? fromCache}) => Weather(
        temp: temp,
        feels: feels,
        humidity: humidity,
        wind: wind,
        code: code,
        city: city,
        isDay: isDay,
        daily: daily,
        hourly: hourly,
        pressureMsl: pressureMsl,
        visibilityKm: visibilityKm,
        windDirection: windDirection,
        windGusts: windGusts,
        dewPoint: dewPoint,
        cloudCover: cloudCover,
        updatedAt: updatedAt,
        fromCache: fromCache ?? this.fromCache,
      );

  Map<String, dynamic> toCacheJson() => {
        'temp': temp,
        'feels': feels,
        'humidity': humidity,
        'wind': wind,
        'code': code,
        'city': city,
        'isDay': isDay,
        'daily': daily.map((d) => d.toJson()).toList(),
        'hourly': hourly.map((h) => h.toJson()).toList(),
        if (pressureMsl != null) 'pressureMsl': pressureMsl,
        if (visibilityKm != null) 'visibilityKm': visibilityKm,
        if (windDirection != null) 'windDirection': windDirection,
        if (windGusts != null) 'windGusts': windGusts,
        if (dewPoint != null) 'dewPoint': dewPoint,
        if (cloudCover != null) 'cloudCover': cloudCover,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory Weather.fromCacheJson(Map<String, dynamic> json) {
    return Weather(
      temp: (json['temp'] as num).toDouble(),
      feels: (json['feels'] as num).toDouble(),
      humidity: (json['humidity'] as num).round(),
      wind: (json['wind'] as num?)?.toDouble(),
      code: (json['code'] as num).round(),
      city: json['city'] as String? ?? '东莞大宁',
      isDay: json['isDay'] as bool? ?? true,
      daily: (json['daily'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(DailyForecast.fromJson)
          .toList(),
      hourly: (json['hourly'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(HourlyForecast.fromJson)
          .toList(),
      pressureMsl: (json['pressureMsl'] as num?)?.toDouble(),
      visibilityKm: (json['visibilityKm'] as num?)?.toDouble(),
      windDirection: (json['windDirection'] as num?)?.round(),
      windGusts: (json['windGusts'] as num?)?.toDouble(),
      dewPoint: (json['dewPoint'] as num?)?.toDouble(),
      cloudCover: (json['cloudCover'] as num?)?.round(),
      updatedAt:
          DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? DateTime.now(),
      fromCache: true,
    );
  }

  static String? _extractHHMM(Object? raw) {
    if (raw == null) return null;
    final s = raw.toString();
    final idx = s.indexOf('T');
    if (idx >= 0 && s.length >= idx + 6) {
      return s.substring(idx + 1, idx + 6);
    }
    return null;
  }

  /// 解析 Open-Meteo Forecast API 响应（纯函数，完全向后兼容 5 日精简 JSON 单测）
  factory Weather.fromOpenMeteoJson(
    Map<String, dynamic> json,
    String cityName, {
    DateTime? now,
  }) {
    final cur = json['current'] as Map<String, dynamic>?;
    if (cur == null) throw Exception('no current weather data');
    final refNow = now ?? DateTime.now();

    final dailyList = <DailyForecast>[];
    final daily = json['daily'] as Map<String, dynamic>?;
    if (daily != null) {
      final times = (daily['time'] as List? ?? []).cast<Object?>();
      final maxs = (daily['temperature_2m_max'] as List? ?? []).cast<Object?>();
      final mins = (daily['temperature_2m_min'] as List? ?? []).cast<Object?>();
      final codes = (daily['weather_code'] as List? ?? []).cast<Object?>();
      final probs =
          (daily['precipitation_probability_max'] as List? ?? []).cast<Object?>();
      final sunrises = (daily['sunrise'] as List? ?? []).cast<Object?>();
      final sunsets = (daily['sunset'] as List? ?? []).cast<Object?>();
      final daylights = (daily['daylight_duration'] as List? ?? []).cast<Object?>();
      final windMaxs = (daily['wind_speed_10m_max'] as List? ?? []).cast<Object?>();

      for (var i = 0; i < times.length; i++) {
        final date = times[i]?.toString() ?? '';
        if (date.isEmpty) continue;
        final tmax = i < maxs.length && maxs[i] is num
            ? (maxs[i] as num).toDouble()
            : 0.0;
        final tmin = i < mins.length && mins[i] is num
            ? (mins[i] as num).toDouble()
            : 0.0;
        final c = i < codes.length && codes[i] is num
            ? (codes[i] as num).round()
            : 0;
        final prob = i < probs.length && probs[i] is num
            ? (probs[i] as num).round()
            : 0;
        dailyList.add(DailyForecast(
          date: date,
          tempMax: tmax,
          tempMin: tmin,
          code: c,
          precipProb: prob,
          sunrise: i < sunrises.length ? _extractHHMM(sunrises[i]) : null,
          sunset: i < sunsets.length ? _extractHHMM(sunsets[i]) : null,
          daylightSeconds: i < daylights.length && daylights[i] is num
              ? (daylights[i] as num).toDouble()
              : null,
          windMax: i < windMaxs.length && windMaxs[i] is num
              ? (windMaxs[i] as num).toDouble()
              : null,
        ));
      }
    }

    // Parse 24H hourly slice starting from current hour
    final hourlyList = <HourlyForecast>[];
    double? visKm;
    double? dewPt;
    final hourly = json['hourly'] as Map<String, dynamic>?;
    if (hourly != null) {
      final hTimes = (hourly['time'] as List? ?? []).cast<Object?>();
      final hTemps = (hourly['temperature_2m'] as List? ?? []).cast<Object?>();
      final hCodes = (hourly['weather_code'] as List? ?? []).cast<Object?>();
      final hProbs = (hourly['precipitation_probability'] as List? ?? []).cast<Object?>();
      final hWinds = (hourly['wind_speed_10m'] as List? ?? []).cast<Object?>();
      final hVis = (hourly['visibility'] as List? ?? []).cast<Object?>();
      final hDew = (hourly['dew_point_2m'] as List? ?? []).cast<Object?>();

      final curTimeStr = (cur['time'] as String?) ?? '';
      final curHourPrefix = curTimeStr.length >= 13 ? curTimeStr.substring(0, 13) : '';
      int startIdx = 0;
      if (curHourPrefix.isNotEmpty) {
        final found = hTimes.indexWhere((t) => (t?.toString() ?? '').startsWith(curHourPrefix));
        if (found >= 0) startIdx = found;
      }

      if (startIdx < hVis.length && hVis[startIdx] is num) {
        visKm = (hVis[startIdx] as num).toDouble() / 1000.0;
      }
      if (startIdx < hDew.length && hDew[startIdx] is num) {
        dewPt = (hDew[startIdx] as num).toDouble();
      }

      for (var i = startIdx; i < hTimes.length && hourlyList.length < 24; i++) {
        final tIso = hTimes[i]?.toString() ?? '';
        if (tIso.isEmpty) continue;
        hourlyList.add(HourlyForecast(
          timeIso: tIso,
          temp: i < hTemps.length && hTemps[i] is num ? (hTemps[i] as num).toDouble() : 0.0,
          code: i < hCodes.length && hCodes[i] is num ? (hCodes[i] as num).round() : 0,
          precipProb: i < hProbs.length && hProbs[i] is num ? (hProbs[i] as num).round() : 0,
          wind: i < hWinds.length && hWinds[i] is num ? (hWinds[i] as num).toDouble() : 0.0,
        ));
      }
    }

    if (cur['visibility'] is num) {
      visKm = (cur['visibility'] as num).toDouble() / 1000.0;
    }

    return Weather(
      temp: (cur['temperature_2m'] as num).toDouble(),
      feels: (cur['apparent_temperature'] as num).toDouble(),
      humidity: (cur['relative_humidity_2m'] as num).round(),
      wind: cur['wind_speed_10m'] != null
          ? (cur['wind_speed_10m'] as num).toDouble()
          : null,
      code: (cur['weather_code'] as num).round(),
      city: cityName,
      isDay: cur['is_day'] == null ? true : (cur['is_day'] as num).round() == 1,
      daily: dailyList,
      hourly: hourlyList,
      pressureMsl: cur['pressure_msl'] is num
          ? (cur['pressure_msl'] as num).toDouble()
          : null,
      visibilityKm: visKm,
      windDirection: cur['wind_direction_10m'] is num
          ? (cur['wind_direction_10m'] as num).round()
          : null,
      windGusts: cur['wind_gusts_10m'] is num
          ? (cur['wind_gusts_10m'] as num).toDouble()
          : null,
      dewPoint: dewPt,
      cloudCover: cur['cloud_cover'] is num
          ? (cur['cloud_cover'] as num).round()
          : null,
      updatedAt: refNow,
      fromCache: false,
    );
  }
}

const Map<int, String> _names = {
  0: '晴', 1: '大致晴朗', 2: '多云', 3: '阴',
  45: '雾', 48: '雾凇',
  51: '小毛毛雨', 53: '毛毛雨', 55: '大毛毛雨',
  56: '冻毛毛雨', 57: '冻毛毛雨',
  61: '小雨', 63: '中雨', 65: '大雨',
  66: '冻雨', 67: '冻雨',
  71: '小雪', 73: '中雪', 75: '大雪',
  77: '米雪',
  80: '阵雨', 81: '阵雨', 82: '强阵雨',
  85: '阵雪', 86: '阵雪',
  95: '雷阵雨', 96: '雷阵雨伴冰雹', 99: '雷阵雨伴冰雹',
};

String weatherCodeName(int code) => _names[code] ?? '多云';

String weatherCodeIconKey(int code) {
  if (code == 0 || code == 1) return 'sun';
  if (code == 2 || code == 3) return 'cloud';
  if (code >= 45 && code <= 48) return 'fog';
  if (code >= 51 && code <= 67) return 'rain';
  if (code >= 71 && code <= 77) return 'snow';
  if (code >= 80 && code <= 82) return 'rain';
  if (code >= 85 && code <= 86) return 'snow';
  if (code >= 95) return 'storm';
  return 'cloud';
}

/// 东莞热门镇街（方便本地用户一键切换）
const List<CityInfo> dongguanTowns = [
  CityInfo('东莞大宁', 22.8160, 113.7890, region: '广东 · 东莞虎门'),
  CityInfo('东莞市区', 23.0207, 113.7518, region: '广东 · 东莞南城'),
  CityInfo('东莞虎门', 22.8206, 113.6710, region: '广东 · 东莞'),
  CityInfo('东莞长安', 22.8124, 113.8037, region: '广东 · 东莞'),
  CityInfo('东莞松山湖', 22.9278, 113.8891, region: '广东 · 东莞'),
  CityInfo('东莞厚街', 22.9369, 113.6725, region: '广东 · 东莞'),
  CityInfo('东莞塘厦', 22.8016, 114.1011, region: '广东 · 东莞'),
];

/// 城市列表（默认「东莞大宁」）
const List<CityInfo> cities = [
  ...dongguanTowns,
  CityInfo('深圳', 22.5431, 114.0579, region: '广东'),
  CityInfo('广州', 23.1291, 113.2644, region: '广东'),
  CityInfo('佛山', 23.0218, 113.1219, region: '广东'),
  CityInfo('珠海', 22.2707, 113.5767, region: '广东'),
  CityInfo('惠州', 23.1115, 114.4168, region: '广东'),
  CityInfo('中山', 22.5176, 113.3926, region: '广东'),
  CityInfo('香港', 22.3193, 114.1694, region: '香港'),
  CityInfo('北京', 39.9042, 116.4074, region: '北京'),
  CityInfo('上海', 31.2304, 121.4737, region: '上海'),
  CityInfo('杭州', 30.2741, 120.1551, region: '浙江'),
  CityInfo('成都', 30.5728, 104.0668, region: '四川'),
  CityInfo('重庆', 29.5630, 106.5516, region: '重庆'),
  CityInfo('武汉', 30.5928, 114.3055, region: '湖北'),
  CityInfo('南京', 32.0603, 118.7969, region: '江苏'),
  CityInfo('苏州', 31.2989, 120.5853, region: '江苏'),
  CityInfo('西安', 34.3416, 108.9398, region: '陕西'),
  CityInfo('厦门', 24.4798, 118.0894, region: '福建'),
  CityInfo('泉州', 24.8741, 118.6757, region: '福建'),
  CityInfo('福州', 26.0745, 119.2965, region: '福建'),
  CityInfo('长沙', 28.2282, 112.9388, region: '湖南'),
  CityInfo('常德', 29.0316, 111.6985, region: '湖南'),
  CityInfo('青岛', 36.0671, 120.3826, region: '山东'),
  CityInfo('Tokyo', 35.6762, 139.6503, region: 'Japan'),
  CityInfo('Singapore', 1.3521, 103.8198, region: 'Singapore'),
  CityInfo('London', 51.5072, -0.1276, region: 'UK'),
  CityInfo('New York', 40.7128, -74.0060, region: 'USA'),
  CityInfo('Sydney', -33.8688, 151.2093, region: 'Australia'),
];

CityInfo cityCoords(String name) {
  for (final c in cities) {
    if (c.name == name) return c;
  }
  if (name == '东莞') return dongguanTowns[1];
  return cities.first;
}

/// 获取实况 + 24H 逐小时 + 未来 7 天 + 气压/能见度/风向/天文日出日落
Future<Weather> fetchWeatherByCity(CityInfo c) async {
  final url =
      'https://api.open-meteo.com/v1/forecast?latitude=${c.lat}&longitude=${c.lon}'
      '&current=temperature_2m,relative_humidity_2m,apparent_temperature,is_day,weather_code,wind_speed_10m,wind_direction_10m,wind_gusts_10m,pressure_msl,cloud_cover'
      '&hourly=temperature_2m,weather_code,precipitation_probability,wind_speed_10m,visibility,dew_point_2m'
      '&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max,sunrise,sunset,daylight_duration,wind_speed_10m_max'
      '&forecast_days=7&timezone=auto';
  Object? lastErr;
  for (var attempt = 0; attempt < 2; attempt++) {
    try {
      final resp = await http
          .get(Uri.parse(url), headers: const {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 12));
      if (resp.statusCode != 200) {
        throw Exception('http ${resp.statusCode}');
      }
      final json = jsonDecode(resp.body) as Map<String, dynamic>;
      return Weather.fromOpenMeteoJson(json, c.name);
    } catch (e) {
      lastErr = e;
      if (attempt == 0) {
        await Future<void>.delayed(const Duration(milliseconds: 500));
      }
    }
  }
  throw lastErr ?? Exception('weather fetch failed');
}

/// 兼容旧签名
Future<Weather> fetchWeather(String cityName) =>
    fetchWeatherByCity(cityCoords(cityName));

/// 在线搜索全球/国内城市（Open-Meteo Geocoding API，支持中文）
Future<List<CityInfo>> searchCities(String query) async {
  final q = query.trim();
  if (q.isEmpty) return [];
  final url =
      'https://geocoding-api.open-meteo.com/v1/search?name=${Uri.encodeQueryComponent(q)}&count=8&language=zh&format=json';
  final resp = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 8));
  if (resp.statusCode != 200) return [];
  final json = jsonDecode(resp.body) as Map<String, dynamic>;
  final results = json['results'] as List? ?? [];
  return results.whereType<Map<String, dynamic>>().map((item) {
    final name = item['name'] as String? ?? '';
    final admin1 = item['admin1'] as String? ?? '';
    final country = item['country'] as String? ?? '';
    final regionParts = [
      if (country.isNotEmpty && country != name) country,
      if (admin1.isNotEmpty && admin1 != name) admin1,
    ];
    return CityInfo(
      name,
      (item['latitude'] as num).toDouble(),
      (item['longitude'] as num).toDouble(),
      region: regionParts.join(' · '),
    );
  }).where((c) => c.name.isNotEmpty).toList();
}

/// 返回适合首页胶囊与 HUD 的纯净单语城市短名（英文纯英文、中文纯中文，且不重复「东莞」前缀）
String cityDisplayName(String rawCity, {required bool en}) {
  const enMap = <String, String>{
    '东莞大宁': 'Daning',
    '东莞虎门': 'Humen',
    '虎门': 'Humen',
    '东莞长安': "Chang'an",
    '东莞松山湖': 'Songshan Lake',
    '东莞南城': 'Nancheng',
    '东莞东城': 'Dongcheng',
    '东莞厚街': 'Houjie',
    '东莞塘厦': 'Tangxia',
    '东莞凤岗': 'Fenggang',
    '东莞常平': 'Changping',
    '东莞': 'Dongguan',
    '深圳': 'Shenzhen',
    '广州': 'Guangzhou',
    '佛山': 'Foshan',
    '珠海': 'Zhuhai',
    '惠州': 'Huizhou',
    '厦门': 'Xiamen',
    '泉州': 'Quanzhou',
    '福州': 'Fuzhou',
    '长沙': 'Changsha',
    '常德': 'Changde',
    '上海': 'Shanghai',
    '北京': 'Beijing',
    '杭州': 'Hangzhou',
    '成都': 'Chengdu',
    '武汉': 'Wuhan',
    '南京': 'Nanjing',
    '重庆': 'Chongqing',
    '苏州': 'Suzhou',
    '香港': 'Hong Kong',
    '台北': 'Taipei',
  };
  const zhShortMap = <String, String>{
    '东莞大宁': '大宁',
    '东莞虎门': '虎门',
    '东莞长安': '长安',
    '东莞松山湖': '松山湖',
    '东莞南城': '南城',
    '东莞东城': '东城',
    '东莞厚街': '厚街',
    '东莞塘厦': '塘厦',
    '东莞凤岗': '凤岗',
    '东莞常平': '常平',
    'Tokyo': '东京',
    'Singapore': '新加坡',
    'London': '伦敦',
    'New York': '纽约',
    'Sydney': '悉尼',
  };
  if (en) {
    return enMap[rawCity] ?? rawCity;
  }
  if (zhShortMap.containsKey(rawCity)) return zhShortMap[rawCity]!;
  if (rawCity.startsWith('东莞') && rawCity.length > 2) return rawCity.substring(2);
  return rawCity;
}

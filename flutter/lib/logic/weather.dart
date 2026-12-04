/// 工时娘 · 天气服务（open-meteo 免费接口，无需 API Key）
library;

import 'dart:convert';
import 'package:http/http.dart' as http;

class CityInfo {
  final String name;
  final double lat;
  final double lon;
  const CityInfo(this.name, this.lat, this.lon);
}

class Weather {
  final double temp;
  final double feels;
  final int humidity;
  final double? wind;
  final int code;
  final String city;

  const Weather({
    required this.temp,
    required this.feels,
    required this.humidity,
    this.wind,
    required this.code,
    required this.city,
  });

  String get desc => _names[code] ?? '天气';
  String get iconKey {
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

/// 城市列表（顺序即切换顺序），默认「东莞大宁」
const List<CityInfo> cities = [
  CityInfo('东莞大宁', 22.816, 113.789),
  CityInfo('东莞', 23.0207, 113.7518),
  CityInfo('广州', 23.1291, 113.2644),
  CityInfo('深圳', 22.5431, 114.0579),
  CityInfo('佛山', 23.0218, 113.1219),
  CityInfo('珠海', 22.2707, 113.5767),
  CityInfo('香港', 22.3193, 114.1694),
  CityInfo('北京', 39.9042, 116.4074),
  CityInfo('上海', 31.2304, 121.4737),
  CityInfo('杭州', 30.2741, 120.1551),
  CityInfo('成都', 30.5728, 104.0668),
  CityInfo('重庆', 29.5630, 106.5516),
  CityInfo('武汉', 30.5928, 114.3055),
  CityInfo('南京', 32.0603, 118.7969),
  CityInfo('苏州', 31.2989, 120.5853),
  CityInfo('西安', 34.3416, 108.9398),
  CityInfo('天津', 39.3434, 117.3616),
  CityInfo('长沙', 28.2282, 112.9388),
  CityInfo('郑州', 34.7466, 113.6254),
  CityInfo('青岛', 36.0671, 120.3826),
  CityInfo('厦门', 24.4798, 118.0894),
];

CityInfo cityCoords(String name) {
  for (final c in cities) {
    if (c.name == name) return c;
  }
  return cities.first;
}

Future<Weather> fetchWeather(String cityName) async {
  final c = cityCoords(cityName);
  final url =
      'https://api.open-meteo.com/v1/forecast?latitude=${c.lat}&longitude=${c.lon}'
      '&current=temperature_2m,relative_humidity_2m,apparent_temperature,weather_code,wind_speed_10m&timezone=auto';
  final resp = await http.get(Uri.parse(url));
  if (resp.statusCode != 200) {
    throw Exception('http ${resp.statusCode}');
  }
  final json = jsonDecode(resp.body) as Map<String, dynamic>;
  final cur = json['current'] as Map<String, dynamic>?;
  if (cur == null) throw Exception('no current');
  return Weather(
    temp: (cur['temperature_2m'] as num).toDouble(),
    feels: (cur['apparent_temperature'] as num).toDouble(),
    humidity: (cur['relative_humidity_2m'] as num).round(),
    wind: cur['wind_speed_10m'] != null
        ? (cur['wind_speed_10m'] as num).toDouble()
        : null,
    code: (cur['weather_code'] as num).round(),
    city: c.name,
  );
}

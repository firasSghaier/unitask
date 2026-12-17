import 'dart:convert';
import 'package:http/http.dart' as http;

class RemoteWeatherInfo {
  final double temperatureC;
  final int weatherCode;
  final String city;
  final bool isFromCacheOrFallback;

  const RemoteWeatherInfo({
    required this.temperatureC,
    required this.weatherCode,
    required this.city,
    this.isFromCacheOrFallback = false,
  });
}

class RemoteInfoService {
  RemoteInfoService._();
  static final RemoteInfoService instance = RemoteInfoService._();

  // Coordonnées d'Urbino, Italie
  static const double _urbinoLat = 43.7262;
  static const double _urbinoLon = 12.6363;

  Future<RemoteWeatherInfo> fetchUrbinoWeather() async {
    final uri = Uri.parse(
      'https://api.open-meteo.com/v1/forecast'
      '?latitude=$_urbinoLat&longitude=$_urbinoLon&current_weather=true',
    );

    try {
      final response = await http
          .get(uri)
          .timeout(const Duration(seconds: 6));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final current = decoded['current_weather'] as Map<String, dynamic>?;
        final temp = (current?['temperature'] as num?)?.toDouble();
        final code = (current?['weathercode'] as num?)?.toInt() ?? 0;

        if (temp != null) {
          return RemoteWeatherInfo(
            temperatureC: temp,
            weatherCode: code,
            city: 'Urbino',
            isFromCacheOrFallback: false,
          );
        }
      }
    } catch (_) {
      // Secours silencieux en cas d'absence réseau ou de timeout
    }

    return const RemoteWeatherInfo(
      temperatureC: 12.0,
      weatherCode: 1,
      city: 'Urbino',
      isFromCacheOrFallback: true,
    );
  }

  String describeWeatherCode(int code, String langCode) {
    final l = langCode.trim().toLowerCase();
    final isClear = code == 0;
    final isPartlyCloudy = code == 1 || code == 2 || code == 3;
    final isRain = (code >= 51 && code <= 67) || (code >= 80 && code <= 82);
    final isSnow = (code >= 71 && code <= 77) || (code >= 85 && code <= 86);

    if (l.startsWith('it')) {
      if (isClear) return 'Sereno';
      if (isPartlyCloudy) return 'Parzialmente nuvoloso';
      if (isRain) return 'Pioggia';
      if (isSnow) return 'Neve';
      return 'Variabile';
    }

    if (l.startsWith('ar')) {
      if (isClear) return 'صافٍ';
      if (isPartlyCloudy) return 'غائم جزئياً';
      if (isRain) return 'أمطار';
      if (isSnow) return 'ثلوج';
      return 'متقلب';
    }

    if (isClear) return 'Ciel dégagé';
    if (isPartlyCloudy) return 'Partiellement nuageux';
    if (isRain) return 'Pluie';
    if (isSnow) return 'Neige';
    return 'Variable';
  }
}

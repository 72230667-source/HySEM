import 'dart:convert';

import 'package:http/http.dart' as http;

class WeatherData {
  final double temperature;
  final int weatherCode;
  final int humidity;
  final double windSpeed;

  const WeatherData({
    required this.temperature,
    required this.weatherCode,
    required this.humidity,
    required this.windSpeed,
  });

  String get condition {
    if (weatherCode == 0) return 'Clear sky';
    if ([1, 2].contains(weatherCode)) return 'Partly cloudy';
    if (weatherCode == 3) return 'Overcast';
    if ([45, 48].contains(weatherCode)) return 'Foggy';
    if ([51, 53, 55, 56, 57].contains(weatherCode)) return 'Drizzle';
    if ([61, 63, 65, 66, 67, 80, 81, 82].contains(weatherCode)) return 'Rainy';
    if ([71, 73, 75, 77, 85, 86].contains(weatherCode)) return 'Snowy';
    if ([95, 96, 99].contains(weatherCode)) return 'Thunderstorm';
    return 'Unknown conditions';
  }

  String get solarInsight {
    if ([0, 1].contains(weatherCode)) {
      return 'Good conditions for solar production';
    }
    if ([2, 3, 45, 48].contains(weatherCode)) {
      return 'Clouds may affect solar production';
    }
    return 'Weather may reduce solar production';
  }
}

class WeatherService {
  Future<WeatherData> fetchCurrentWeather() async {
    // Default testing location: Beirut, Lebanon.
    const latitude = 33.8938;
    const longitude = 35.5018;

    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': latitude.toString(),
      'longitude': longitude.toString(),
      'current':
          'temperature_2m,relative_humidity_2m,weather_code,wind_speed_10m',
      'timezone': 'Asia/Beirut',
    });

    final response = await http.get(uri).timeout(const Duration(seconds: 30));

    if (response.statusCode != 200) {
      throw Exception('Unable to retrieve weather information.');
    }

    final data = jsonDecode(response.body);
    final current = data['current'];

    if (current == null) {
      throw Exception('Weather information is unavailable.');
    }

    return WeatherData(
      temperature: (current['temperature_2m'] as num).toDouble(),
      weatherCode: (current['weather_code'] as num).toInt(),
      humidity: (current['relative_humidity_2m'] as num).toInt(),
      windSpeed: (current['wind_speed_10m'] as num).toDouble(),
    );
  }
}

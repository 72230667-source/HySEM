import 'dart:async';
import 'dart:convert';

import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

// CURRENT WEATHER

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

  String get condition => _weatherCondition(weatherCode);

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

// HOURLY FORECAST

class HourlyWeatherForecast {
  final DateTime time;
  final double temperature;
  final int weatherCode;
  final double? precipitationProbability;
  final double? shortwaveRadiation;

  const HourlyWeatherForecast({
    required this.time,
    required this.temperature,
    required this.weatherCode,
    this.precipitationProbability,
    this.shortwaveRadiation,
  });

  String get condition => _weatherCondition(weatherCode);

  // Weather-based solar potential in W/m².
  // This is not guaranteed electrical production.

  String get solarOutlook {
    final radiation = shortwaveRadiation;

    if (radiation == null) {
      return 'Solar outlook unavailable';
    }

    if (radiation >= 500) {
      return 'High solar potential';
    }

    if (radiation >= 200) {
      return 'Moderate solar potential';
    }

    return 'Low solar potential';
  }
}

// DAILY FORECAST

class DailyWeatherForecast {
  final DateTime date;
  final double maxTemperature;
  final double minTemperature;
  final int weatherCode;
  final double? precipitationProbability;
  final double? sunshineDurationHours;
  final double? shortwaveRadiation;
  final double? maxWindSpeed;

  const DailyWeatherForecast({
    required this.date,
    required this.maxTemperature,
    required this.minTemperature,
    required this.weatherCode,
    this.precipitationProbability,
    this.sunshineDurationHours,
    this.shortwaveRadiation,
    this.maxWindSpeed,
  });

  String get condition => _weatherCondition(weatherCode);

  String get solarOutlook {
    final radiation = shortwaveRadiation;

    if (radiation == null) {
      return 'Solar outlook unavailable';
    }

    if (radiation >= 18) {
      return 'Favorable weather for solar production';
    }

    if (radiation >= 10) {
      return 'Moderate solar potential';
    }

    return 'Limited solar potential expected';
  }
}

// COMBINED WEATHER RESPONSE

class WeatherOverview {
  final WeatherData current;
  final List<HourlyWeatherForecast> hourly;
  final List<DailyWeatherForecast> forecast;

  const WeatherOverview({
    required this.current,
    this.hourly = const [],
    required this.forecast,
  });
}

// WEATHER CONDITION MAPPING

String _weatherCondition(int code) {
  if (code == 0) return 'Clear sky';
  if ([1, 2].contains(code)) return 'Partly cloudy';
  if (code == 3) return 'Overcast';
  if ([45, 48].contains(code)) return 'Foggy';
  if ([51, 53, 55, 56, 57].contains(code)) return 'Drizzle';

  if ([61, 63, 65, 66, 67, 80, 81, 82].contains(code)) {
    return 'Rainy';
  }

  if ([71, 73, 75, 77, 85, 86].contains(code)) {
    return 'Snowy';
  }

  if ([95, 96, 99].contains(code)) return 'Thunderstorm';

  return 'Unknown conditions';
}

// WEATHER SERVICE

class WeatherService {
  Future<Position> _getCurrentPosition() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();

    if (!serviceEnabled) {
      throw Exception('Please enable your device location.');
    }

    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied) {
      throw Exception('Location permission was denied.');
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception(
        'Location permission is permanently denied. '
        'Please enable it in your device settings.',
      );
    }

    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
        timeLimit: Duration(seconds: 15),
      ),
    );
  }

  // Fetch current weather, hourly forecast and three-day forecast.

  Future<WeatherOverview> fetchWeatherOverview() async {
    final position = await _getCurrentPosition();

    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': position.latitude.toString(),
      'longitude': position.longitude.toString(),

      'current':
          'temperature_2m,relative_humidity_2m,'
          'weather_code,wind_speed_10m',

      'hourly':
          'temperature_2m,weather_code,'
          'precipitation_probability,shortwave_radiation',

      'daily':
          'weather_code,temperature_2m_max,'
          'temperature_2m_min,precipitation_probability_max,'
          'sunshine_duration,shortwave_radiation_sum,'
          'wind_speed_10m_max',

      'forecast_days': '3',
      'forecast_hours': '48',
      'timezone': 'auto',
      'wind_speed_unit': 'kmh',
    });

    final response = await http.get(uri).timeout(const Duration(seconds: 30));

    if (response.statusCode != 200) {
      throw Exception('Unable to retrieve weather information.');
    }

    final data = jsonDecode(response.body);

    if (data is! Map<String, dynamic>) {
      throw Exception('Invalid weather response.');
    }

    final current = data['current'];
    final hourly = data['hourly'];
    final daily = data['daily'];

    if (current is! Map || hourly is! Map || daily is! Map) {
      throw Exception('Weather information is unavailable.');
    }

    // CURRENT WEATHER

    final currentWeather = WeatherData(
      temperature: (current['temperature_2m'] as num).toDouble(),
      weatherCode: (current['weather_code'] as num).toInt(),
      humidity: (current['relative_humidity_2m'] as num).toInt(),
      windSpeed: (current['wind_speed_10m'] as num).toDouble(),
    );

    // HOURLY FORECAST

    final hourlyTimes = hourly['time'] as List?;
    final hourlyTemps = hourly['temperature_2m'] as List?;
    final hourlyCodes = hourly['weather_code'] as List?;

    if (hourlyTimes == null ||
        hourlyTemps == null ||
        hourlyCodes == null ||
        hourlyTimes.length != hourlyTemps.length ||
        hourlyTimes.length != hourlyCodes.length) {
      throw Exception('Hourly forecast information is unavailable.');
    }

    final hourlyPrecipitation = hourly['precipitation_probability'] as List?;

    final hourlyRadiation = hourly['shortwave_radiation'] as List?;

    final now = DateTime.now();
    final endTime = now.add(const Duration(hours: 24));

    final hourlyForecasts = <HourlyWeatherForecast>[];

    for (int i = 0; i < hourlyTimes.length; i++) {
      final forecastTime = DateTime.parse(hourlyTimes[i].toString());

      // Keep only the next 24 hours.

      if (forecastTime.isBefore(now) || forecastTime.isAfter(endTime)) {
        continue;
      }

      hourlyForecasts.add(
        HourlyWeatherForecast(
          time: forecastTime,
          temperature: (hourlyTemps[i] as num).toDouble(),
          weatherCode: (hourlyCodes[i] as num).toInt(),
          precipitationProbability: (hourlyPrecipitation?[i] as num?)
              ?.toDouble(),
          shortwaveRadiation: (hourlyRadiation?[i] as num?)?.toDouble(),
        ),
      );
    }

    // DAILY FORECAST

    final times = daily['time'] as List?;
    final maxTemps = daily['temperature_2m_max'] as List?;
    final minTemps = daily['temperature_2m_min'] as List?;
    final codes = daily['weather_code'] as List?;

    if (times == null ||
        maxTemps == null ||
        minTemps == null ||
        codes == null ||
        times.isEmpty ||
        times.length != maxTemps.length ||
        times.length != minTemps.length ||
        times.length != codes.length) {
      throw Exception('Daily forecast information is unavailable.');
    }

    final precipitation = daily['precipitation_probability_max'] as List?;

    final sunshine = daily['sunshine_duration'] as List?;
    final radiation = daily['shortwave_radiation_sum'] as List?;
    final wind = daily['wind_speed_10m_max'] as List?;

    final forecasts = <DailyWeatherForecast>[];

    for (int i = 0; i < times.length; i++) {
      final sunshineSeconds = sunshine?[i] as num?;

      forecasts.add(
        DailyWeatherForecast(
          date: DateTime.parse(times[i].toString()),
          maxTemperature: (maxTemps[i] as num).toDouble(),
          minTemperature: (minTemps[i] as num).toDouble(),
          weatherCode: (codes[i] as num).toInt(),
          precipitationProbability: (precipitation?[i] as num?)?.toDouble(),
          sunshineDurationHours: sunshineSeconds == null
              ? null
              : sunshineSeconds.toDouble() / 3600,
          shortwaveRadiation: (radiation?[i] as num?)?.toDouble(),
          maxWindSpeed: (wind?[i] as num?)?.toDouble(),
        ),
      );
    }

    return WeatherOverview(
      current: currentWeather,
      hourly: hourlyForecasts,
      forecast: forecasts,
    );
  }

  // Keep the existing method for Dashboard compatibility.

  Future<WeatherData> fetchCurrentWeather() async {
    final overview = await fetchWeatherOverview();
    return overview.current;
  }
}

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/energy_readings.dart';

class EnergyReadingsService {
  final SupabaseClient _supabase = Supabase.instance.client;

  Future<EnergyReadings?> getLatestReadings() async {
    final user = _supabase.auth.currentUser;

    if (user == null) {
      throw Exception('User is not authenticated.');
    }

    final data = await _supabase
        .from('energy_readings')
        .select()
        .eq('user_id', user.id)
        .order('recorded_at', ascending: false)
        .limit(1)
        .maybeSingle();

    if (data == null) {
      return null;
    }

    return _mapReading(data);
  }

  Future<List<EnergyReadings>> getHistoricalReadings({
    required DateTime start,
    required DateTime end,
  }) async {
    final user = _supabase.auth.currentUser;

    if (user == null) {
      throw Exception('User is not authenticated.');
    }

    final data = await _supabase
        .from('energy_readings')
        .select()
        .eq('user_id', user.id)
        .gte('recorded_at', start.toUtc().toIso8601String())
        .lt('recorded_at', end.toUtc().toIso8601String())
        .order('recorded_at', ascending: true);

    return data.map((row) => _mapReading(row)).toList();
  }

  EnergyReadings _mapReading(Map<String, dynamic> data) {
    return EnergyReadings(
      id: data['id'].toString(),
      batteryVoltage: (data['battery_voltage'] as num).toDouble(),
      solarPower: (data['solar_power'] as num).toDouble(),
      householdConsumption: (data['household_consumption'] as num).toDouble(),
      gridPower: (data['grid_power'] as num).toDouble(),
      gridAvailable: data['grid_available'] as bool,
      recordedAt: DateTime.parse(data['recorded_at'] as String),
    );
  }
}

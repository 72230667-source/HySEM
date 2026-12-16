import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/energy_readings.dart';

class EnergyReadingsRealtimeService {
  final SupabaseClient _supabase = Supabase.instance.client;

  RealtimeChannel? _channel;

  Future<void> startListening({
    required void Function(EnergyReadings readings) onReading,
  }) async {
    final user = _supabase.auth.currentUser;

    if (user == null) {
      throw Exception('User is not authenticated.');
    }

    // Prevent duplicate subscriptions.
    await stopListening();

    _channel = _supabase
        .channel('energy-readings-${user.id}')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'energy_readings',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: user.id,
          ),
          callback: (payload) {
            final data = payload.newRecord;

            final readings = EnergyReadings(
              id: data['id'].toString(),
              batteryVoltage: (data['battery_voltage'] as num).toDouble(),
              solarPower: (data['solar_power'] as num).toDouble(),
              householdConsumption: (data['household_consumption'] as num)
                  .toDouble(),
              gridPower: (data['grid_power'] as num).toDouble(),
              gridAvailable: data['grid_available'] as bool,
              recordedAt: DateTime.parse(data['recorded_at'] as String),
            );

            onReading(readings);
          },
        )
        .subscribe();
  }

  Future<void> stopListening() async {
    if (_channel != null) {
      await _supabase.removeChannel(_channel!);
      _channel = null;
    }
  }
}

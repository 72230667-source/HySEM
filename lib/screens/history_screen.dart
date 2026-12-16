import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/energy_readings.dart';
import '../services/energy_readings_service.dart';

const Color _forestGreen = Color(0xFF183D32);
const Color _gold = Color(0xFFB89A58);
const Color _background = Color(0xFFF6F3EA);
const Color _cardColor = Color(0xFFFAF8F1);
const Color _charcoal = Color(0xFF536057);
const Color _borderColor = Color(0xFFE5DDCA);
const Color _softGreen = Color(0xFFE7EEE7);
const Color _softGold = Color(0xFFF2EBD9);

// Temporary limit until the ESP32 sampling interval is finalized.
const Duration _maxReadingGap = Duration(minutes: 15);

// Provisional plausibility range for the 12 V prototype.
// Adjust this range when the actual battery specifications are known.
const double _minValidBatteryVoltage = 8.0;
const double _maxValidBatteryVoltage = 16.0;

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final EnergyReadingsService _readingsService = EnergyReadingsService();

  String selectedPeriod = 'Hourly';
  bool isLoading = true;
  String? errorMessage;

  List<EnergyReadings> readings = [];
  _HistoryData? currentData;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    if (mounted) {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });
    }

    try {
      final now = DateTime.now();

      // Load the last 12 months of readings.
      final start = DateTime(now.year, now.month - 11, 1);
      final end = DateTime(now.year, now.month + 1, 1);

      final result = await _readingsService.getHistoricalReadings(
        start: start,
        end: end,
      );

      if (!mounted) return;

      setState(() {
        readings = result;
        currentData = _buildHistoryData(selectedPeriod);
        isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = error.toString();
      });
    }
  }

  void _changePeriod(String period) {
    setState(() {
      selectedPeriod = period;
      currentData = _buildHistoryData(period);
    });
  }

  _HistoryData _buildHistoryData(String period) {
    final now = DateTime.now();

    late DateTime rangeStart;
    late DateTime rangeEnd;
    late int bucketCount;
    late Duration bucketDuration;

    if (period == 'Hourly') {
      final currentHour = DateTime(now.year, now.month, now.day, now.hour);

      rangeStart = currentHour.subtract(const Duration(hours: 23));
      rangeEnd = rangeStart.add(const Duration(hours: 24));
      bucketCount = 24;
      bucketDuration = const Duration(hours: 1);
    } else if (period == 'Daily') {
      final today = DateTime(now.year, now.month, now.day);

      rangeStart = today.subtract(const Duration(days: 6));
      rangeEnd = today.add(const Duration(days: 1));
      bucketCount = 7;
      bucketDuration = const Duration(days: 1);
    } else {
      rangeStart = DateTime(now.year, now.month - 11, 1);
      rangeEnd = DateTime(now.year, now.month + 1, 1);
      bucketCount = 12;
      bucketDuration = Duration.zero;
    }

    final labels = <String>[];

    final solar = List<double>.filled(bucketCount, 0);
    final consumption = List<double>.filled(bucketCount, 0);
    final grid = List<double>.filled(bucketCount, 0);

    final batteryTotals = List<double>.filled(bucketCount, 0);
    final batteryCounts = List<int>.filled(bucketCount, 0);

    final sortedReadings = [...readings]
      ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));

    // Create chart labels.
    for (int i = 0; i < bucketCount; i++) {
      late DateTime bucketStart;

      if (period == 'Monthly') {
        bucketStart = DateTime(rangeStart.year, rangeStart.month + i, 1);

        labels.add(_monthLabel(bucketStart.month));
      } else {
        bucketStart = rangeStart.add(
          Duration(milliseconds: bucketDuration.inMilliseconds * i),
        );

        labels.add(
          period == 'Hourly'
              ? _hourLabel(bucketStart.hour)
              : _weekdayLabel(bucketStart.weekday),
        );
      }
    }

    // Calculate average battery voltage in each bucket.
    // Suspicious voltage readings are excluded.
    for (final reading in sortedReadings) {
      final timestamp = reading.recordedAt.toLocal();

      if (timestamp.isBefore(rangeStart) || !timestamp.isBefore(rangeEnd)) {
        continue;
      }

      if (!_isValidBatteryVoltage(reading.batteryVoltage)) {
        continue;
      }

      final index = _getBucketIndex(timestamp, period, rangeStart);

      if (index == null || index < 0 || index >= bucketCount) {
        continue;
      }

      batteryTotals[index] += reading.batteryVoltage;
      batteryCounts[index]++;
    }

    // Estimate energy only when consecutive readings are close enough.
    for (int i = 0; i < sortedReadings.length - 1; i++) {
      final first = sortedReadings[i];
      final second = sortedReadings[i + 1];

      final firstTime = first.recordedAt.toLocal();
      final secondTime = second.recordedAt.toLocal();

      if (!secondTime.isAfter(firstTime)) continue;

      // Do not estimate energy across long gaps.
      if (secondTime.difference(firstTime) > _maxReadingGap) {
        continue;
      }

      _integrateReadingInterval(
        start: firstTime,
        end: secondTime,
        firstReading: first,
        secondReading: second,
        rangeStart: rangeStart,
        rangeEnd: rangeEnd,
        period: period,
        solar: solar,
        consumption: consumption,
        grid: grid,
      );
    }

    // Average battery voltage for each bucket.
    final battery = List<double>.generate(bucketCount, (index) {
      if (batteryCounts[index] == 0) return 0;

      return batteryTotals[index] / batteryCounts[index];
    });

    return _HistoryData(
      labels: labels,
      solar: solar,
      consumption: consumption,
      battery: battery,
      grid: grid,
    );
  }

  bool _isValidBatteryVoltage(double voltage) {
    return voltage >= _minValidBatteryVoltage &&
        voltage <= _maxValidBatteryVoltage;
  }

  void _integrateReadingInterval({
    required DateTime start,
    required DateTime end,
    required EnergyReadings firstReading,
    required EnergyReadings secondReading,
    required DateTime rangeStart,
    required DateTime rangeEnd,
    required String period,
    required List<double> solar,
    required List<double> consumption,
    required List<double> grid,
  }) {
    // Safety check: reject intervals exceeding the configured gap.
    if (end.difference(start) > _maxReadingGap) return;

    var intervalStart = start.isBefore(rangeStart) ? rangeStart : start;

    final intervalEnd = end.isAfter(rangeEnd) ? rangeEnd : end;

    if (!intervalEnd.isAfter(intervalStart)) return;

    // Estimate average power between the two readings.
    final averageSolar =
        (firstReading.solarPower + secondReading.solarPower) / 2;

    final averageConsumption =
        (firstReading.householdConsumption +
            secondReading.householdConsumption) /
        2;

    final averageGrid = (firstReading.gridPower + secondReading.gridPower) / 2;

    while (intervalStart.isBefore(intervalEnd)) {
      final index = _getBucketIndex(intervalStart, period, rangeStart);

      if (index == null || index < 0 || index >= solar.length) {
        break;
      }

      final bucketEnd = _getBucketEnd(intervalStart, period);

      final segmentEnd = bucketEnd.isBefore(intervalEnd)
          ? bucketEnd
          : intervalEnd;

      final hours =
          segmentEnd.difference(intervalStart).inMilliseconds / 3600000;

      if (hours <= 0) break;

      // Watts × hours ÷ 1000 = kWh.
      solar[index] += averageSolar * hours / 1000;

      consumption[index] += averageConsumption * hours / 1000;

      grid[index] += averageGrid * hours / 1000;

      intervalStart = segmentEnd;
    }
  }

  DateTime _getBucketEnd(DateTime time, String period) {
    if (period == 'Hourly') {
      return DateTime(time.year, time.month, time.day, time.hour + 1);
    }

    if (period == 'Daily') {
      return DateTime(time.year, time.month, time.day + 1);
    }

    return DateTime(time.year, time.month + 1, 1);
  }

  int? _getBucketIndex(DateTime timestamp, String period, DateTime rangeStart) {
    if (period == 'Hourly') {
      return timestamp.difference(rangeStart).inHours;
    }

    if (period == 'Daily') {
      return timestamp.difference(rangeStart).inDays;
    }

    return (timestamp.year - rangeStart.year) * 12 +
        timestamp.month -
        rangeStart.month;
  }

  String _hourLabel(int hour) {
    if (hour == 0) return '12a';
    if (hour == 12) return '12p';
    if (hour < 12) return '${hour}a';

    return '${hour - 12}p';
  }

  String _weekdayLabel(int weekday) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    return days[weekday - 1];
  }

  String _monthLabel(int month) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    return months[month - 1];
  }

  double _total(List<double> values) {
    return values.fold(0.0, (sum, value) => sum + value);
  }

  String _energyValue(List<double> values) {
    return '${_total(values).toStringAsFixed(2)} kWh';
  }

  double _batteryMin(List<double> values) {
    final valid = values.where(_isValidBatteryVoltage).toList();

    if (valid.isEmpty) return 0;

    return math.max(0, valid.reduce(math.min) - 1).toDouble();
  }

  double _batteryMax(List<double> values) {
    final valid = values.where(_isValidBatteryVoltage).toList();

    if (valid.isEmpty) return 15;

    return (valid.reduce(math.max) + 1).toDouble();
  }

  int _invalidBatteryReadingCount() {
    return readings
        .where((reading) => !_isValidBatteryVoltage(reading.batteryVoltage))
        .length;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        color: _background,
        child: RefreshIndicator(
          color: _forestGreen,
          onRefresh: _loadHistory,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(),
                const SizedBox(height: 24),
                _buildPeriodSelector(),
                const SizedBox(height: 22),
                if (isLoading)
                  _buildLoadingState()
                else if (errorMessage != null)
                  _buildErrorState()
                else if (readings.isEmpty)
                  _buildEmptyState()
                else ...[
                  _buildSummaryCards(currentData!),
                  const SizedBox(height: 24),
                  _buildBarChart(
                    title: 'Energy Production',
                    subtitle: 'Estimated solar energy generated',
                    color: _gold,
                    values: currentData!.solar,
                    labels: currentData!.labels,
                    unit: 'kWh',
                  ),
                  const SizedBox(height: 16),
                  _buildBarChart(
                    title: 'Energy Consumption',
                    subtitle: 'Estimated household energy used',
                    color: _forestGreen,
                    values: currentData!.consumption,
                    labels: currentData!.labels,
                    unit: 'kWh',
                  ),
                  const SizedBox(height: 16),
                  _buildLineChart(
                    title: 'Battery History',
                    subtitle: 'Average recorded battery voltage',
                    color: const Color(0xFF718B65),
                    values: currentData!.battery,
                    labels: currentData!.labels,
                    unit: 'V',
                    minValue: _batteryMin(currentData!.battery),
                    maxValue: _batteryMax(currentData!.battery),
                  ),
                  const SizedBox(height: 16),
                  _buildBarChart(
                    title: 'Grid Usage',
                    subtitle: 'Estimated electricity from public grid',
                    color: const Color(0xFF9A8056),
                    values: currentData!.grid,
                    labels: currentData!.labels,
                    unit: 'kWh',
                  ),
                  const SizedBox(height: 20),
                  _buildDataNotice(),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Energy History',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.bold,
            color: _forestGreen,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Track your home energy performance over time.',
          style: TextStyle(fontSize: 14, color: _charcoal, height: 1.4),
        ),
        const SizedBox(height: 13),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            color: _softGreen,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _borderColor),
          ),
          child: const Text(
            'SUPABASE DATA',
            style: TextStyle(
              color: _forestGreen,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPeriodSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Time Period',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: _forestGreen,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: _cardColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _borderColor),
          ),
          child: Row(
            children: ['Hourly', 'Daily', 'Monthly'].map((period) {
              final isSelected = selectedPeriod == period;

              return Expanded(
                child: GestureDetector(
                  onTap: () => _changePeriod(period),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    decoration: BoxDecoration(
                      color: isSelected ? _forestGreen : Colors.transparent,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Text(
                      period,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: isSelected ? Colors.white : _charcoal,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCards(_HistoryData data) {
    final batteryValues = data.battery.where(_isValidBatteryVoltage).toList();

    final averageBattery = batteryValues.isEmpty
        ? '--'
        : '${(batteryValues.reduce((a, b) => a + b) / batteryValues.length).toStringAsFixed(2)} V';

    final cards = [
      _SummaryInfo(
        title: 'Solar Production',
        value: _energyValue(data.solar),
        color: _gold,
        background: _softGold,
      ),
      _SummaryInfo(
        title: 'Energy Consumption',
        value: _energyValue(data.consumption),
        color: _forestGreen,
        background: _softGreen,
      ),
      _SummaryInfo(
        title: 'Battery Voltage',
        value: averageBattery,
        color: const Color(0xFF718B65),
        background: const Color(0xFFE9EEE5),
      ),
      _SummaryInfo(
        title: 'Grid Usage',
        value: _energyValue(data.grid),
        color: const Color(0xFF9A8056),
        background: const Color(0xFFF0EBDD),
      ),
    ];

    return Column(
      children: [
        for (int i = 0; i < cards.length; i++) ...[
          _buildSummaryCard(cards[i]),
          if (i != cards.length - 1) const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _buildSummaryCard(_SummaryInfo info) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            info.title,
            style: const TextStyle(
              fontSize: 13,
              color: _charcoal,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            info.value,
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.bold,
              color: info.color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBarChart({
    required String title,
    required String subtitle,
    required Color color,
    required List<double> values,
    required List<String> labels,
    required String unit,
  }) {
    return _ChartCard(
      title: title,
      subtitle: subtitle,
      unit: unit,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final chartWidth = math
              .max(constraints.maxWidth, labels.length * 48.0)
              .toDouble();

          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: chartWidth,
              child: Column(
                children: [
                  SizedBox(
                    height: 190,
                    width: chartWidth,
                    child: CustomPaint(
                      painter: _BarChartPainter(values: values, color: color),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _buildChartLabels(labels),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildLineChart({
    required String title,
    required String subtitle,
    required Color color,
    required List<double> values,
    required List<String> labels,
    required String unit,
    required double minValue,
    required double maxValue,
  }) {
    final hasBatteryData = values.any(_isValidBatteryVoltage);

    return _ChartCard(
      title: title,
      subtitle: subtitle,
      unit: unit,
      child: hasBatteryData
          ? LayoutBuilder(
              builder: (context, constraints) {
                final chartWidth = math
                    .max(constraints.maxWidth, labels.length * 48.0)
                    .toDouble();

                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: chartWidth,
                    child: Column(
                      children: [
                        SizedBox(
                          height: 210,
                          width: chartWidth,
                          child: CustomPaint(
                            painter: _LineChartPainter(
                              values: values,
                              color: color,
                              minValue: minValue,
                              maxValue: maxValue,
                              unit: unit,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        _buildChartLabels(labels),
                      ],
                    ),
                  ),
                );
              },
            )
          : const Padding(
              padding: EdgeInsets.symmetric(vertical: 35),
              child: Center(
                child: Text(
                  'No valid battery readings available for this period.',
                  style: TextStyle(color: _charcoal, fontSize: 12),
                ),
              ),
            ),
    );
  }

  Widget _buildChartLabels(List<String> labels) {
    return Row(
      children: labels.map((label) {
        return Expanded(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 10,
              color: _charcoal,
              fontWeight: FontWeight.w500,
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildDataNotice() {
    final invalidCount = _invalidBatteryReadingCount();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: _softGreen,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _borderColor),
      ),
      child: Text(
        'About these readings\n\n'
        'Solar production, consumption, and grid usage are estimated '
        'from recorded power readings and the time between samples. '
        'Energy estimates are skipped when consecutive readings are '
        'more than 15 minutes apart. These are estimates, not direct '
        'meter measurements.\n\n'
        'Battery history displays average recorded voltage for the '
        'selected period, not estimated battery percentage.'
        '${invalidCount > 0 ? '\n\n$invalidCount suspicious battery voltage reading(s) were excluded from the battery chart and average.' : ''}',
        style: const TextStyle(color: _forestGreen, fontSize: 12, height: 1.6),
      ),
    );
  }

  Widget _buildLoadingState() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 90),
      child: Center(
        child: Column(
          children: [
            CircularProgressIndicator(color: _forestGreen),
            SizedBox(height: 16),
            Text(
              'Loading energy history...',
              style: TextStyle(color: _charcoal, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 45),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _borderColor),
      ),
      child: const Column(
        children: [
          Text(
            'No Energy History Yet',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: _forestGreen,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Energy readings will appear here after your system '
            'starts sending data to Supabase.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, height: 1.5, color: _charcoal),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        children: [
          const Text(
            'Unable to Load History',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: _forestGreen,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Please check your connection and try again.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: _charcoal),
          ),
          const SizedBox(height: 15),
          ElevatedButton(
            onPressed: _loadHistory,
            style: ElevatedButton.styleFrom(
              backgroundColor: _forestGreen,
              foregroundColor: Colors.white,
            ),
            child: const Text('Try Again'),
          ),
        ],
      ),
    );
  }
}

class _HistoryData {
  final List<String> labels;
  final List<double> solar;
  final List<double> consumption;
  final List<double> battery;
  final List<double> grid;

  const _HistoryData({
    required this.labels,
    required this.solar,
    required this.consumption,
    required this.battery,
    required this.grid,
  });
}

class _SummaryInfo {
  final String title;
  final String value;
  final Color color;
  final Color background;

  const _SummaryInfo({
    required this.title,
    required this.value,
    required this.color,
    required this.background,
  });
}

class _ChartCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String unit;
  final Widget child;

  const _ChartCard({
    required this.title,
    required this.subtitle,
    required this.unit,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(15, 17, 15, 15),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: _forestGreen,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            subtitle,
            style: const TextStyle(fontSize: 12, color: _charcoal),
          ),
          const SizedBox(height: 5),
          Text(
            'Unit: $unit',
            style: const TextStyle(
              fontSize: 11,
              color: _charcoal,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 20),
          child,
        ],
      ),
    );
  }
}

class _BarChartPainter extends CustomPainter {
  final List<double> values;
  final Color color;

  _BarChartPainter({required this.values, required this.color});

  String _formatValue(double value) {
    return value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(2);
  }

  @override
  void paint(Canvas canvas, Size size) {
    const left = 5.0;
    const right = 5.0;
    const top = 28.0;
    const bottom = 10.0;

    final chartWidth = size.width - left - right;
    final chartHeight = size.height - top - bottom;

    final gridPaint = Paint()
      ..color = _borderColor
      ..strokeWidth = 1;

    for (int i = 0; i < 4; i++) {
      final y = top + (chartHeight / 3) * i;

      canvas.drawLine(
        Offset(left, y),
        Offset(size.width - right, y),
        gridPaint,
      );
    }

    if (values.isEmpty) return;

    final largestValue = values.reduce((a, b) => math.max(a, b).toDouble());

    final maxValue = math.max(largestValue * 1.2, 0.1).toDouble();

    final barPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final slotWidth = chartWidth / values.length;
    final barWidth = math.min(slotWidth * 0.48, 24.0).toDouble();

    for (int i = 0; i < values.length; i++) {
      if (values[i] <= 0) continue;

      final barHeight = (values[i] / maxValue) * chartHeight;

      final x = left + (i * slotWidth) + (slotWidth - barWidth) / 2;

      final y = top + chartHeight - barHeight;

      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, barWidth, barHeight),
        const Radius.circular(5),
      );

      canvas.drawRRect(rect, barPaint);

      final textPainter = TextPainter(
        text: TextSpan(
          text: _formatValue(values[i]),
          style: const TextStyle(
            color: _forestGreen,
            fontSize: 9,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      );

      textPainter.layout();

      final labelX = x + (barWidth - textPainter.width) / 2;

      final labelY = math.max(0.0, y - textPainter.height - 4).toDouble();

      textPainter.paint(canvas, Offset(labelX, labelY));
    }
  }

  @override
  bool shouldRepaint(covariant _BarChartPainter oldDelegate) {
    return oldDelegate.values != values || oldDelegate.color != color;
  }
}

class _LineChartPainter extends CustomPainter {
  final List<double> values;
  final Color color;
  final double minValue;
  final double maxValue;
  final String unit;

  _LineChartPainter({
    required this.values,
    required this.color,
    required this.minValue,
    required this.maxValue,
    required this.unit,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const left = 12.0;
    const right = 12.0;
    const top = 30.0;
    const bottom = 15.0;

    final chartWidth = size.width - left - right;
    final chartHeight = size.height - top - bottom;

    final gridPaint = Paint()
      ..color = _borderColor
      ..strokeWidth = 1;

    for (int i = 0; i < 4; i++) {
      final y = top + (chartHeight / 3) * i;

      canvas.drawLine(
        Offset(left, y),
        Offset(size.width - right, y),
        gridPaint,
      );
    }

    final range = maxValue - minValue;

    if (range <= 0 || values.isEmpty) return;

    final validPoints = <Offset>[];
    final validValues = <double>[];

    for (int i = 0; i < values.length; i++) {
      if (values[i] < _minValidBatteryVoltage ||
          values[i] > _maxValidBatteryVoltage) {
        continue;
      }

      final x = values.length == 1
          ? size.width / 2
          : left + (chartWidth / (values.length - 1)) * i;

      final normalized = ((values[i] - minValue) / range)
          .clamp(0.0, 1.0)
          .toDouble();

      final y = top + chartHeight - normalized * chartHeight;

      validPoints.add(Offset(x, y));
      validValues.add(values[i]);
    }

    if (validPoints.isEmpty) return;

    final linePaint = Paint()
      ..color = color
      ..strokeWidth = 3.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final dotPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final whitePaint = Paint()
      ..color = _cardColor
      ..style = PaintingStyle.fill;

    if (validPoints.length >= 2) {
      final path = Path()..moveTo(validPoints.first.dx, validPoints.first.dy);

      for (int i = 1; i < validPoints.length; i++) {
        path.lineTo(validPoints[i].dx, validPoints[i].dy);
      }

      canvas.drawPath(path, linePaint);
    }

    for (int i = 0; i < validPoints.length; i++) {
      final point = validPoints[i];

      canvas.drawCircle(point, 7, whitePaint);
      canvas.drawCircle(point, 4.5, dotPaint);

      final textPainter = TextPainter(
        text: TextSpan(
          text: '${validValues[i].toStringAsFixed(2)} $unit',
          style: const TextStyle(
            color: _forestGreen,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      );

      textPainter.layout();

      final labelX = (point.dx - textPainter.width / 2)
          .clamp(0.0, size.width - textPainter.width)
          .toDouble();

      final labelY = math
          .max(0.0, point.dy - textPainter.height - 11)
          .toDouble();

      textPainter.paint(canvas, Offset(labelX, labelY));
    }
  }

  @override
  bool shouldRepaint(covariant _LineChartPainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.color != color ||
        oldDelegate.minValue != minValue ||
        oldDelegate.maxValue != maxValue ||
        oldDelegate.unit != unit;
  }
}

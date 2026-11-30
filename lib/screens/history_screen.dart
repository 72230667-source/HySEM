import 'dart:math' as math;
import 'package:flutter/material.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  static const Color navy = Color(0xFF17365D);
  static const Color teal = Color(0xFF0D9488);
  static const Color background = Color(0xFFF7F9FC);
  static const Color muted = Color(0xFF64748B);

  String selectedPeriod = 'Hourly';

  final Map<String, _HistoryData> historyData = {
    'Hourly': _HistoryData(
      labels: [
        '12a',
        '1a',
        '2a',
        '3a',
        '4a',
        '5a',
        '6a',
        '7a',
        '8a',
        '9a',
        '10a',
        '11a',
        '12p',
        '1p',
        '2p',
        '3p',
        '4p',
        '5p',
        '6p',
        '7p',
        '8p',
        '9p',
        '10p',
        '11p',
      ],
      solar: [
        0.0,
        0.0,
        0.0,
        0.0,
        0.0,
        0.1,
        0.2,
        0.4,
        0.6,
        0.8,
        1.1,
        1.3,
        1.5,
        1.7,
        1.8,
        1.6,
        1.3,
        0.9,
        0.5,
        0.2,
        0.0,
        0.0,
        0.0,
        0.0,
      ],
      consumption: [
        0.4,
        0.3,
        0.3,
        0.3,
        0.3,
        0.4,
        0.5,
        0.6,
        0.7,
        0.7,
        0.8,
        0.9,
        0.9,
        0.8,
        0.9,
        1.0,
        1.1,
        1.2,
        1.4,
        1.3,
        1.0,
        0.8,
        0.6,
        0.5,
      ],
      battery: [
        72,
        70,
        69,
        68,
        67,
        66,
        67,
        69,
        72,
        75,
        79,
        83,
        87,
        91,
        95,
        98,
        97,
        94,
        90,
        86,
        82,
        78,
        75,
        73,
      ],
      grid: [
        0.3,
        0.2,
        0.2,
        0.2,
        0.2,
        0.2,
        0.2,
        0.1,
        0.1,
        0.0,
        0.0,
        0.0,
        0.0,
        0.0,
        0.0,
        0.0,
        0.1,
        0.3,
        0.6,
        0.8,
        0.7,
        0.5,
        0.4,
        0.3,
      ],
    ),

    'Daily': _HistoryData(
      labels: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
      solar: [3.2, 4.1, 3.8, 4.5, 5.0, 4.2, 3.6],
      consumption: [3.8, 3.5, 4.0, 4.2, 4.5, 4.8, 3.9],
      battery: [55, 63, 70, 76, 82, 78, 85],
      grid: [1.2, 0.8, 1.0, 0.7, 0.9, 1.4, 1.1],
    ),

    'Monthly': _HistoryData(
      labels: [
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
      ],
      solar: [85, 92, 110, 125, 145, 160, 175, 168, 140, 115, 95, 80],
      consumption: [110, 105, 115, 118, 120, 125, 130, 128, 120, 115, 110, 108],
      battery: [55, 58, 62, 68, 75, 82, 88, 84, 79, 73, 67, 60],
      grid: [38, 32, 28, 24, 20, 18, 15, 17, 22, 29, 35, 40],
    ),
  };

  _HistoryData get currentData => historyData[selectedPeriod]!;

  double _total(List<double> values) {
    return values.fold(0, (sum, value) => sum + value);
  }

  String _energyValue(List<double> values) {
    return '${_total(values).toStringAsFixed(1)} kWh';
  }

  @override
  Widget build(BuildContext context) {
    final data = currentData;

    return SafeArea(
      child: Container(
        color: background,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 24),

              _buildPeriodSelector(),
              const SizedBox(height: 22),

              _buildSummaryCards(data),
              const SizedBox(height: 26),

              _buildBarChart(
                title: 'Energy Production',
                subtitle: 'Solar energy generated',
                icon: Icons.wb_sunny_outlined,
                color: const Color(0xFFD69E36),
                values: data.solar,
                labels: data.labels,
                unit: 'kWh',
              ),
              const SizedBox(height: 16),

              _buildBarChart(
                title: 'Energy Consumption',
                subtitle: 'Electricity used by your household',
                icon: Icons.home_outlined,
                color: teal,
                values: data.consumption,
                labels: data.labels,
                unit: 'kWh',
              ),
              const SizedBox(height: 16),

              _buildLineChart(
                title: 'Battery History',
                subtitle: 'Battery charge level',
                icon: Icons.battery_charging_full,
                color: const Color(0xFF345B91),
                values: data.battery,
                labels: data.labels,
                unit: '%',
                minValue: 0,
                maxValue: 100,
              ),
              const SizedBox(height: 16),

              _buildBarChart(
                title: 'Grid Usage',
                subtitle: 'Electricity consumed from public grid',
                icon: Icons.electrical_services_outlined,
                color: const Color(0xFF8056A5),
                values: data.grid,
                labels: data.labels,
                unit: 'kWh',
              ),

              const SizedBox(height: 20),
              _buildDemoNotice(),
            ],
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
            color: navy,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Track your home energy performance over time.',
          style: TextStyle(fontSize: 14, color: muted),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF4DF),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.science_outlined, size: 16, color: Color(0xFFB7791F)),
              SizedBox(width: 6),
              Text(
                'DEMO DATA',
                style: TextStyle(
                  color: Color(0xFF9A6416),
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
            ],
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
            color: navy,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: ['Hourly', 'Daily', 'Monthly'].map((period) {
              final isSelected = selectedPeriod == period;

              return Expanded(
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      selectedPeriod = period;
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    decoration: BoxDecoration(
                      color: isSelected ? navy : Colors.transparent,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Text(
                      period,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: isSelected ? Colors.white : muted,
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
    final batteryLevel = data.battery.last.round();

    final cards = [
      _SummaryInfo(
        title: 'Solar Production',
        value: _energyValue(data.solar),
        icon: Icons.wb_sunny_outlined,
        color: const Color(0xFFD69E36),
        background: const Color(0xFFFFF6E5),
      ),
      _SummaryInfo(
        title: 'Consumption',
        value: _energyValue(data.consumption),
        icon: Icons.home_outlined,
        color: teal,
        background: const Color(0xFFE5F3F1),
      ),
      _SummaryInfo(
        title: 'Battery Level',
        value: '$batteryLevel%',
        icon: Icons.battery_charging_full,
        color: const Color(0xFF345B91),
        background: const Color(0xFFE9EFF8),
      ),
      _SummaryInfo(
        title: 'Grid Usage',
        value: _energyValue(data.grid),
        icon: Icons.electrical_services_outlined,
        color: const Color(0xFF8056A5),
        background: const Color(0xFFF1EAF8),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = (constraints.maxWidth - 12) / 2;

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: cards.map((card) {
            return SizedBox(width: cardWidth, child: _buildSummaryCard(card));
          }).toList(),
        );
      },
    );
  }

  Widget _buildSummaryCard(_SummaryInfo info) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFE8EDF3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: info.background,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(info.icon, color: info.color, size: 21),
          ),
          const SizedBox(height: 13),
          Text(
            info.title,
            style: const TextStyle(
              fontSize: 12,
              color: muted,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              info.value,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: navy,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBarChart({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required List<double> values,
    required List<String> labels,
    required String unit,
  }) {
    return _ChartCard(
      title: title,
      subtitle: subtitle,
      icon: icon,
      color: color,
      unit: unit,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final chartWidth = math.max(
            constraints.maxWidth,
            labels.length * 48.0,
          );

          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: chartWidth,
              child: Column(
                children: [
                  SizedBox(
                    height: 175,
                    width: chartWidth,
                    child: CustomPaint(
                      painter: _BarChartPainter(values: values, color: color),
                    ),
                  ),
                  const SizedBox(height: 8),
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
    required IconData icon,
    required Color color,
    required List<double> values,
    required List<String> labels,
    required String unit,
    required double minValue,
    required double maxValue,
  }) {
    return _ChartCard(
      title: title,
      subtitle: subtitle,
      icon: icon,
      color: color,
      unit: unit,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final chartWidth = math.max(
            constraints.maxWidth,
            labels.length * 48.0,
          );

          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: chartWidth,
              child: Column(
                children: [
                  SizedBox(
                    height: 175,
                    width: chartWidth,
                    child: CustomPaint(
                      painter: _LineChartPainter(
                        values: values,
                        color: color,
                        minValue: minValue,
                        maxValue: maxValue,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  _buildChartLabels(labels),
                ],
              ),
            ),
          );
        },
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
              color: muted,
              fontWeight: FontWeight.w500,
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildDemoNotice() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF1F8),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, color: navy, size: 21),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'The information shown on this page is sample data '
              'for demonstration. Real energy readings will be '
              'displayed after connecting the energy monitoring system.',
              style: TextStyle(color: navy, fontSize: 12, height: 1.5),
            ),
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
  final IconData icon;
  final Color color;
  final Color background;

  const _SummaryInfo({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.background,
  });
}

class _ChartCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final String unit;
  final Widget child;

  const _ChartCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.unit,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(15, 16, 15, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8EDF3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 21),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF17365D),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                unit,
                style: const TextStyle(
                  fontSize: 11,
                  color: Color(0xFF64748B),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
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
        : value.toStringAsFixed(1);
  }

  @override
  void paint(Canvas canvas, Size size) {
    const left = 5.0;
    const right = 5.0;
    const top = 27.0;
    const bottom = 10.0;

    final chartWidth = size.width - left - right;
    final chartHeight = size.height - top - bottom;

    final gridPaint = Paint()
      ..color = const Color(0xFFE9EEF4)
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

    final maxValue = math.max(values.reduce(math.max) * 1.2, 0.1);

    final barPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final slotWidth = chartWidth / values.length;
    final barWidth = math.min(slotWidth * 0.48, 24.0);

    for (int i = 0; i < values.length; i++) {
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
            color: Color(0xFF17365D),
            fontSize: 9,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      );

      textPainter.layout();

      final labelX = x + (barWidth - textPainter.width) / 2;
      final labelY = math.max(0.0, y - textPainter.height - 3);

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

  _LineChartPainter({
    required this.values,
    required this.color,
    required this.minValue,
    required this.maxValue,
  });

  String _formatValue(double value) {
    return value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(1);
  }

  @override
  void paint(Canvas canvas, Size size) {
    const left = 7.0;
    const right = 7.0;
    const top = 27.0;
    const bottom = 12.0;

    final chartWidth = size.width - left - right;
    final chartHeight = size.height - top - bottom;

    final gridPaint = Paint()
      ..color = const Color(0xFFE9EEF4)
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

    if (range <= 0 || values.length < 2) return;

    final points = <Offset>[];

    for (int i = 0; i < values.length; i++) {
      final x = left + (chartWidth / (values.length - 1)) * i;

      final normalized = ((values[i] - minValue) / range).clamp(0.0, 1.0);

      final y = top + chartHeight - (normalized * chartHeight);

      points.add(Offset(x, y));
    }

    final path = Path()..moveTo(points.first.dx, points.first.dy);

    for (int i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }

    final linePaint = Paint()
      ..color = color
      ..strokeWidth = 2.8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(path, linePaint);

    final dotPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final whitePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    for (int i = 0; i < points.length; i++) {
      final point = points[i];

      canvas.drawCircle(point, 5, whitePaint);
      canvas.drawCircle(point, 3.2, dotPaint);

      final textPainter = TextPainter(
        text: TextSpan(
          text: '${_formatValue(values[i])}%',
          style: const TextStyle(
            color: Color(0xFF17365D),
            fontSize: 9,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      );

      textPainter.layout();

      final labelX = point.dx - textPainter.width / 2;
      final labelY = math.max(0.0, point.dy - textPainter.height - 7);

      textPainter.paint(canvas, Offset(labelX, labelY));
    }
  }

  @override
  bool shouldRepaint(covariant _LineChartPainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.color != color ||
        oldDelegate.minValue != minValue ||
        oldDelegate.maxValue != maxValue;
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../database/database_helper.dart';
import '../models/event.dart';
import '../models/task.dart';
import '../providers/app_provider.dart';
import '../services/remote_info_service.dart';
import '../utils/language_manager.dart';
import '../utils/session_manager.dart';

class DashboardScreen extends StatefulWidget {
  final VoidCallback? onNavigateToTasks;
  final VoidCallback? onNavigateToCalendar;

  const DashboardScreen({
    super.key,
    this.onNavigateToTasks,
    this.onNavigateToCalendar,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final LanguageManager _lang = LanguageManager.instance;
  bool _isLoading = true;
  bool _isWeatherLoading = false;
  List<Task> _tasks = [];
  List<Event> _events = [];
  RemoteWeatherInfo? _weatherInfo;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
    _loadWeather();
    DatabaseHelper.dataChanged.addListener(_loadDashboardData);
  }

  @override
  void dispose() {
    DatabaseHelper.dataChanged.removeListener(_loadDashboardData);
    super.dispose();
  }

  Future<void> _loadWeather() async {
    if (!mounted) return;
    setState(() => _isWeatherLoading = true);

    final info = await RemoteInfoService.instance.fetchUrbinoWeather();
    if (!mounted) return;

    setState(() {
      _weatherInfo = info;
      _isWeatherLoading = false;
    });
  }

  Future<void> _loadDashboardData() async {
    final userId = SessionManager.instance.currentUserId;
    if (userId == null) {
      if (mounted) {
        setState(() {
          _tasks = [];
          _events = [];
          _isLoading = false;
        });
      }
      return;
    }

    if (mounted) {
      setState(() => _isLoading = true);
    }

    try {
      final tasks = await DatabaseHelper.instance.getTasksForUser(userId);
      final events = await DatabaseHelper.instance.getEventsForUser(userId);
      if (!mounted) return;
      setState(() {
        _tasks = tasks;
        _events = events;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  Future<void> _refreshAll() async {
    await Future.wait([
      _loadDashboardData(),
      _loadWeather(),
    ]);
  }

  List<double> _buildWeeklyCurvePoints() {
    final now = DateTime.now();
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));

    final points = List.generate(7, (index) {
      final day = startOfWeek.add(Duration(days: index));
      final dayStr = day.toIso8601String().split('T').first;

      final dayTasks = _tasks.where((t) => t.dueDate.startsWith(dayStr)).length;
      final completedDayTasks = _tasks
          .where((t) => t.dueDate.startsWith(dayStr) && t.isCompleted)
          .length;
      final dayEvents = _events.where((e) => e.date.startsWith(dayStr)).length;

      return (dayTasks + dayEvents + completedDayTasks * 1.5).toDouble();
    });

    final hasAnyActivity = points.any((v) => v > 0);
    if (!hasAnyActivity && (_tasks.isNotEmpty || _events.isNotEmpty)) {
      final base = (_tasks.length + _events.length).toDouble();
      return [
        base * 0.3,
        base * 0.5,
        base * 0.4,
        base * 0.8,
        base * 0.6,
        base * 0.9,
        base.toDouble(),
      ];
    }

    return points;
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppProvider>();

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final totalTasks = _tasks.length;
    final completedTasks = _tasks.where((t) => t.isCompleted).length;
    final pendingTasks = totalTasks - completedTasks;
    final totalEvents = _events.length;
    final completionRate = totalTasks == 0 ? 0.0 : completedTasks / totalTasks;
    final curvePoints = _buildWeeklyCurvePoints();

    return RefreshIndicator(
      onRefresh: _refreshAll,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 750;

          final kpiCards = [
            _StatCard(
              title: _lang.tr('tasks'),
              value: '$totalTasks',
              subtitle:
                  '$completedTasks ${_lang.tr('completed')} • $pendingTasks ${_lang.tr('pending')}',
              icon: Icons.task_alt,
              color: const Color(0xFF2563EB),
              onTap: widget.onNavigateToTasks,
            ),
            _StatCard(
              title: _lang.tr('calendar'),
              value: '$totalEvents',
              subtitle: 'Événements planifiés',
              icon: Icons.calendar_today,
              color: const Color(0xFF0EA5E9),
              onTap: widget.onNavigateToCalendar,
            ),
          ];

          final progressCard = _ProgressCurveCard(
            completionRate: completionRate,
            curvePoints: curvePoints,
          );

          final priorityCard = _PriorityBreakdownCard(tasks: _tasks);

          return SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _lang.tr('dashboard'),
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 12),
                _WeatherBannerCard(
                  weatherInfo: _weatherInfo,
                  isLoading: _isWeatherLoading,
                  langCode: appState.languageCode,
                  onRefresh: _loadWeather,
                ),
                const SizedBox(height: 16),
                if (isWide)
                  Row(
                    children: [
                      Expanded(child: kpiCards[0]),
                      const SizedBox(width: 16),
                      Expanded(child: kpiCards[1]),
                    ],
                  )
                else ...[
                  kpiCards[0],
                  const SizedBox(height: 12),
                  kpiCards[1],
                ],
                const SizedBox(height: 18),
                if (isWide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 3, child: progressCard),
                      const SizedBox(width: 16),
                      Expanded(flex: 2, child: priorityCard),
                    ],
                  )
                else ...[
                  progressCard,
                  const SizedBox(height: 16),
                  priorityCard,
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _WeatherBannerCard extends StatelessWidget {
  final RemoteWeatherInfo? weatherInfo;
  final bool isLoading;
  final String langCode;
  final VoidCallback onRefresh;

  const _WeatherBannerCard({
    required this.weatherInfo,
    required this.isLoading,
    required this.langCode,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final info = weatherInfo;
    final description = info == null
        ? '...'
        : RemoteInfoService.instance
            .describeWeatherCode(info.weatherCode, langCode);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.cloud_outlined,
                color: colorScheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: isLoading && info == null
                  ? const Text('Chargement météo...')
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          info != null
                              ? '${info.city} • ${info.temperatureC.toStringAsFixed(1)}°C'
                              : 'Urbino',
                          style:
                              Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                        ),
                        Text(
                          info != null && info.isFromCacheOrFallback
                              ? '$description (mode secours)'
                              : description,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
            ),
            IconButton(
              onPressed: isLoading ? null : onRefresh,
              icon: isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  const _StatCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProgressCurveCard extends StatelessWidget {
  final double completionRate;
  final List<double> curvePoints;

  const _ProgressCurveCard({
    required this.completionRate,
    required this.curvePoints,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final pct = (completionRate * 100).round();
    const days = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Courbe d\'activité hebdomadaire',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                Chip(
                  label: Text('$pct% complété'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: completionRate.clamp(0.0, 1.0),
                minHeight: 8,
              ),
            ),
            const SizedBox(height: 18),
            Container(
              height: 180,
              width: double.infinity,
              decoration: BoxDecoration(
                color: const Color(0xFF2563EB).withValues(alpha: 0.03),
                borderRadius: BorderRadius.circular(12),
              ),
              child: CustomPaint(
                size: const Size(double.infinity, 180),
                painter: _SmoothAreaCurvePainter(
                  values: curvePoints,
                  lineColor: const Color(0xFF2563EB),
                  fillColor: const Color(0xFF3B82F6).withValues(alpha: 0.22),
                  gridColor: colorScheme.outlineVariant.withValues(alpha: 0.6),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: days
                  .map(
                    (d) => Text(
                      d,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  )
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _PriorityBreakdownCard extends StatelessWidget {
  final List<Task> tasks;

  const _PriorityBreakdownCard({required this.tasks});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final total = tasks.length;
    final high = tasks.where((t) => t.priority.toLowerCase() == 'high').length;
    final medium =
        tasks.where((t) => t.priority.toLowerCase() == 'medium').length;
    final low = tasks.where((t) => t.priority.toLowerCase() == 'low').length;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Répartition par priorité',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            _PriorityBarRow(
              label: 'High',
              count: high,
              total: total,
              barColor: Colors.redAccent,
            ),
            const SizedBox(height: 12),
            _PriorityBarRow(
              label: 'Medium',
              count: medium,
              total: total,
              barColor: Colors.orange,
            ),
            const SizedBox(height: 12),
            _PriorityBarRow(
              label: 'Low',
              count: low,
              total: total,
              barColor: Colors.green,
            ),
          ],
        ),
      ),
    );
  }
}

class _PriorityBarRow extends StatelessWidget {
  final String label;
  final int count;
  final int total;
  final Color barColor;

  const _PriorityBarRow({
    required this.label,
    required this.count,
    required this.total,
    required this.barColor,
  });

  @override
  Widget build(BuildContext context) {
    final ratio = total == 0 ? 0.0 : (count / total).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
            Text('$count'),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 10,
            color: barColor,
            backgroundColor: barColor.withValues(alpha: 0.15),
          ),
        ),
      ],
    );
  }
}

class _SmoothAreaCurvePainter extends CustomPainter {
  final List<double> values;
  final Color lineColor;
  final Color fillColor;
  final Color gridColor;

  _SmoothAreaCurvePainter({
    required this.values,
    required this.lineColor,
    required this.fillColor,
    required this.gridColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty || size.width <= 0 || size.height <= 0) return;

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;

    for (int i = 0; i <= 3; i++) {
      final y = size.height * (i / 3);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final maxVal = values.reduce((a, b) => a > b ? a : b);
    final effectiveMax = maxVal <= 0 ? 4.0 : maxVal * 1.25;

    final points = <Offset>[];
    final stepX = values.length == 1 ? 0.0 : size.width / (values.length - 1);

    for (int i = 0; i < values.length; i++) {
      final x = i * stepX;
      final normalized = (values[i] / effectiveMax).clamp(0.0, 1.0);
      final y = size.height - (normalized * (size.height - 20)) - 10;
      points.add(Offset(x, y));
    }

    final linePath = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 0; i < points.length - 1; i++) {
      final p0 = points[i];
      final p1 = points[i + 1];
      final midX = (p0.dx + p1.dx) / 2;
      linePath.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
    }

    final areaPath = Path.from(linePath)
      ..lineTo(points.last.dx, size.height)
      ..lineTo(points.first.dx, size.height)
      ..close();

    final areaPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill;
    canvas.drawPath(areaPath, areaPaint);

    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(linePath, linePaint);

    final dotPaint = Paint()..color = lineColor;
    final innerDotPaint = Paint()..color = Colors.white;
    for (final pt in points) {
      canvas.drawCircle(pt, 4.5, dotPaint);
      canvas.drawCircle(pt, 2, innerDotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _SmoothAreaCurvePainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.lineColor != lineColor ||
        oldDelegate.fillColor != fillColor;
  }
}

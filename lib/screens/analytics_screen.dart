import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../providers/fitai_provider.dart';
import '../providers/running_tracker_controller.dart';
import '../services/progress_analytics_service.dart';
import '../theme/fitai_theme.dart';
import '../widgets/design_system/fitai_components.dart';

enum _BarMetricMode { activeMinutes, workoutVolume, caloriesIn }

/// Progress Analytics screen displaying real database metrics via `fl_chart`.
class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  final _service = const ProgressAnalyticsService();

  AnalyticsRangePreset _preset = AnalyticsRangePreset.last7Days;
  DateTimeRange? _customRange;
  _BarMetricMode _barMode = _BarMetricMode.activeMinutes;

  Future<void> _selectCustomRange(DateTime now) async {
    final initialStart =
        _customRange?.start ?? now.subtract(const Duration(days: 13));
    final initialEnd = _customRange?.end ?? now;

    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020, 1, 1),
      lastDate: DateTime(now.year + 1, 12, 31),
      initialDateRange: DateTimeRange(start: initialStart, end: initialEnd),
      helpText: 'Pilih Rentang Tanggal Analitik',
      saveText: 'Terapkan',
    );
    if (picked != null && mounted) {
      setState(() {
        _customRange = picked;
        _preset = AnalyticsRangePreset.custom;
      });
    }
  }

  (DateTime, DateTime) _resolveRange(DateTime now) {
    if (_preset == AnalyticsRangePreset.custom && _customRange != null) {
      return (_customRange!.start, _customRange!.end);
    }
    final days = _preset.days > 0 ? _preset.days : 7;
    final end = DateTime(now.year, now.month, now.day);
    final start = end.subtract(Duration(days: days - 1));
    return (start, end);
  }

  @override
  Widget build(BuildContext context) {
    final provider = FitAiScope.of(context);
    final now = provider.now;
    final (startDate, endDate) = _resolveRange(now);

    final report = _service.generate(
      runningSessions: provider.runningSessions,
      workoutSessions: provider.workoutSessions,
      foodEntries: provider.foodEntries,
      profile: provider.profile,
      estimate: provider.energyEstimate,
      startDate: startDate,
      endDate: endDate,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Analitik Progres')),
      body: SafeArea(
        child: ListView(
          key: const Key('analytics_scroll_view'),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ...AnalyticsRangePreset.values.map((preset) {
                    final selected = _preset == preset;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        key: Key('analytics_filter_${preset.name}'),
                        label: Text(preset.label),
                        selected: selected,
                        onSelected: (_) {
                          if (preset == AnalyticsRangePreset.custom) {
                            _selectCustomRange(now);
                          } else {
                            setState(() => _preset = preset);
                          }
                        },
                      ),
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Periode: ${ProgressAnalyticsService.formatRangeLabel(report.startDate, report.endDate)} (${report.dayCount} hari)',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            if (!report.hasAnyData)
              const EmptyState(
                icon: Icons.insights_outlined,
                title: 'Belum ada data analitik pada periode ini',
                message: 'Catat sesi lari, latihan kekuatan, atau makanan untuk melihat grafik tren dan ringkasan progres aktual Anda.',
              )
            else ...[
              _buildMetricGrid(report),
              const SizedBox(height: 16),
              _buildRunningLineChart(context, report),
              const SizedBox(height: 16),
              _buildBarChartCard(context, report),
              const SizedBox(height: 16),
              _buildProgressChartCard(context, report, provider),
              const SizedBox(height: 16),
              _buildInsightsCard(context, report),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMetricGrid(ProgressAnalyticsReport report) {
    final paceText = RunningTrackerController.formatPace(
      report.averagePaceMinPerKm,
    );

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.75,
      children: [
        StatCard(
          label: 'Jarak & Durasi Lari',
          value: '${report.totalRunningKm.toStringAsFixed(2)} km',
          subtitle: '${report.totalRunningMinutes} mnt • Pace $paceText /km',
          icon: Icons.directions_run_rounded,
          iconColor: FitAiColors.primary,
        ),
        StatCard(
          label: 'Latihan Kekuatan',
          value: '${report.workoutFrequency} sesi',
          subtitle:
              'Volume ${report.totalWorkoutVolumeKg.toStringAsFixed(0)} kg',
          icon: Icons.fitness_center_rounded,
          iconColor: const Color(0xFFFB923C),
        ),
        StatCard(
          label: 'Rata-rata Kalori',
          value: '${report.averageDailyCaloriesConsumed} kkal',
          subtitle: 'Total ${report.totalCaloriesConsumed} kkal tercatat',
          icon: Icons.restaurant_rounded,
          iconColor: FitAiColors.info,
        ),
        StatCard(
          label: 'Protein & Keaktifan',
          value: '${report.averageDailyProteinGrams.toStringAsFixed(1)} g/hr',
          subtitle: '${report.activeDaysCount} hari aktif tercatat',
          icon: Icons.bolt_rounded,
          iconColor: FitAiColors.success,
        ),
      ],
    );
  }

  Widget _buildRunningLineChart(
    BuildContext context,
    ProgressAnalyticsReport report,
  ) {
    final buckets = report.buckets;
    final maxKm = buckets.fold<double>(
      1.0,
      (m, b) => math.max(m, b.runningDistanceKm),
    );
    final yMax = (maxKm * 1.25).ceilToDouble().clamp(2.0, 500.0);

    final spots = List<FlSpot>.generate(
      buckets.length,
      (i) => FlSpot(i.toDouble(), buckets[i].runningDistanceKm),
    );

    return FitnessCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: 'Grafik Garis — Jarak Lari (km)',
            subtitle: 'Berdasarkan sesi lari tersimpan di SQLite',
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 190,
            child: LineChart(
              LineChartData(
                minX: 0,
                maxX: math.max(1, buckets.length - 1).toDouble(),
                minY: 0,
                maxY: yMax,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) =>
                      const FlLine(color: FitAiColors.border, strokeWidth: 1),
                ),
                borderData: FlBorderData(
                  show: true,
                  border: const Border(
                    bottom: BorderSide(color: FitAiColors.border),
                    left: BorderSide(color: FitAiColors.border),
                  ),
                ),
                titlesData: _buildAxisTitles(buckets, unit: 'km'),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    preventCurveOverShooting: true,
                    color: FitAiColors.primary,
                    barWidth: 3,
                    dotData: const FlDotData(show: true),
                    belowBarData: BarAreaData(
                      show: true,
                      color: FitAiColors.primary.withValues(alpha: 0.16),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBarChartCard(
    BuildContext context,
    ProgressAnalyticsReport report,
  ) {
    final buckets = report.buckets;

    double valueOf(AnalyticsTimeBucket b) => switch (_barMode) {
      _BarMetricMode.activeMinutes => b.activeMinutes.toDouble(),
      _BarMetricMode.workoutVolume => b.workoutVolumeKg,
      _BarMetricMode.caloriesIn => b.caloriesConsumed.toDouble(),
    };

    final barColor = switch (_barMode) {
      _BarMetricMode.activeMinutes => FitAiColors.success,
      _BarMetricMode.workoutVolume => const Color(0xFFFB923C),
      _BarMetricMode.caloriesIn => FitAiColors.info,
    };

    final maxVal = buckets.fold<double>(1.0, (m, b) => math.max(m, valueOf(b)));
    final yMax = (maxVal * 1.25).ceilToDouble().clamp(5.0, 100000.0);

    return FitnessCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: 'Grafik Batang — Aktivitas & Beban',
            subtitle: 'Pilih metrik untuk perbandingan periode',
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: const Text('Durasi Aktif (mnt)'),
                    selected: _barMode == _BarMetricMode.activeMinutes,
                    onSelected: (_) =>
                        setState(() => _barMode = _BarMetricMode.activeMinutes),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: const Text('Volume Latihan (kg)'),
                    selected: _barMode == _BarMetricMode.workoutVolume,
                    onSelected: (_) =>
                        setState(() => _barMode = _BarMetricMode.workoutVolume),
                  ),
                ),
                ChoiceChip(
                  label: const Text('Kalori Masuk (kkal)'),
                  selected: _barMode == _BarMetricMode.caloriesIn,
                  onSelected: (_) =>
                      setState(() => _barMode = _BarMetricMode.caloriesIn),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 190,
            child: BarChart(
              BarChartData(
                minY: 0,
                maxY: yMax,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) =>
                      const FlLine(color: FitAiColors.border, strokeWidth: 1),
                ),
                borderData: FlBorderData(
                  show: true,
                  border: const Border(
                    bottom: BorderSide(color: FitAiColors.border),
                    left: BorderSide(color: FitAiColors.border),
                  ),
                ),
                titlesData: _buildAxisTitles(buckets),
                barGroups: List.generate(buckets.length, (i) {
                  return BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: valueOf(buckets[i]),
                        color: barColor,
                        width: buckets.length <= 7 ? 18 : 10,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(6),
                        ),
                      ),
                    ],
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressChartCard(
    BuildContext context,
    ProgressAnalyticsReport report,
    FitAiProvider provider,
  ) {
    final estimate = provider.energyEstimate;
    final proteinProgress =
        (estimate != null &&
            estimate.proteinTargetGrams > 0 &&
            report.averageDailyProteinGrams > 0)
        ? (report.averageDailyProteinGrams / estimate.proteinTargetGrams).clamp(
            0.0,
            1.0,
          )
        : 0.0;

    return FitnessCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: 'Grafik Progres Target',
            subtitle: 'Perbandingan capaian aktual terhadap target harian',
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: FitnessCard(
                  elevated: true,
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      ProgressRing(
                        progress: report.activityGoalProgress,
                        color: FitAiColors.primary,
                        centerSubLabel: 'Aktivitas',
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${report.activeDaysCount}/${report.dayCount} hari aktif',
                        style: Theme.of(context).textTheme.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FitnessCard(
                  elevated: true,
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      ProgressRing(
                        progress: report.nutritionGoalProgress,
                        color: FitAiColors.info,
                        centerSubLabel: 'Kalori',
                      ),
                      const SizedBox(height: 8),
                      Text(
                        estimate != null
                            ? '${report.averageDailyCaloriesConsumed}/${estimate.targetCaloriesKcal} kkal'
                            : 'Profil belum diatur',
                        style: Theme.of(context).textTheme.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ProgressBar(
            title: 'Rata-rata Asupan Protein',
            progress: proteinProgress,
            detail: estimate != null
                ? '${report.averageDailyProteinGrams.toStringAsFixed(1)} g / ${estimate.proteinTargetGrams} g target harian'
                : '${report.averageDailyProteinGrams.toStringAsFixed(1)} g/hari tercatat',
            color: FitAiColors.success,
          ),
        ],
      ),
    );
  }

  Widget _buildInsightsCard(
    BuildContext context,
    ProgressAnalyticsReport report,
  ) {
    final insights = report.insights;
    return FitnessCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: 'Ringkasan Insight Periode Ini',
            subtitle: 'Disusun hanya dari catatan aktivitas & nutrisi aktual',
          ),
          const SizedBox(height: 12),
          _InsightRow(
            icon: Icons.repeat_rounded,
            title: 'Aktivitas Paling Konsisten',
            detail: insights.mostConsistentActivity,
          ),
          const SizedBox(height: 8),
          _InsightRow(
            icon: Icons.trending_up_rounded,
            title: 'Perubahan Jarak',
            detail: insights.distanceChange,
          ),
          const SizedBox(height: 8),
          _InsightRow(
            icon: Icons.fitness_center_rounded,
            title: 'Frekuensi Latihan',
            detail: insights.workoutFrequency,
          ),
          const SizedBox(height: 8),
          _InsightRow(
            icon: Icons.restaurant_outlined,
            title: 'Tren Nutrisi',
            detail: insights.nutritionTrend,
          ),
          const SizedBox(height: 8),
          _InsightRow(
            icon: Icons.flag_outlined,
            title: 'Target Tercapai',
            detail: insights.targetAchieved,
          ),
        ],
      ),
    );
  }

  FlTitlesData _buildAxisTitles(
    List<AnalyticsTimeBucket> buckets, {
    String unit = '',
  }) {
    final step = buckets.length <= 7 ? 1 : (buckets.length / 5).ceil();

    return FlTitlesData(
      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      leftTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: 40,
          getTitlesWidget: (value, meta) {
            return Text(
              unit.isEmpty
                  ? value.toInt().toString()
                  : value.toStringAsFixed(value < 10 ? 1 : 0),
              style: const TextStyle(
                color: FitAiColors.textSecondary,
                fontSize: 10,
              ),
            );
          },
        ),
      ),
      bottomTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: 26,
          interval: 1,
          getTitlesWidget: (value, meta) {
            final idx = value.toInt();
            if (idx < 0 || idx >= buckets.length || idx % step != 0) {
              return const SizedBox.shrink();
            }
            return Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                buckets[idx].label,
                style: const TextStyle(
                  color: FitAiColors.textSecondary,
                  fontSize: 10,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _InsightRow extends StatelessWidget {
  const _InsightRow({
    required this.icon,
    required this.title,
    required this.detail,
  });

  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FitnessCard(
      elevated: true,
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: FitAiColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: FitAiColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(detail, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

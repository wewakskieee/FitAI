import 'package:material_ui/material_ui.dart';

import '../providers/fitai_provider.dart';
import '../providers/running_tracker_controller.dart';
import '../services/energy_calculator.dart';
import '../services/running_tracking_service.dart';
import '../theme/fitai_theme.dart';
import '../widgets/design_system/fitai_components.dart';
import '../widgets/route_map_preview.dart';

enum _RunningInputMode { gps, manual }

/// GPS Running Tracker + Manual Run Logger screen.
class RunningScreen extends StatefulWidget {
  const RunningScreen({
    super.key,
    this.onSessionSaved,
    this.locationDataSource,
  });

  final VoidCallback? onSessionSaved;
  final LocationDataSource? locationDataSource;

  @override
  State<RunningScreen> createState() => _RunningScreenState();
}

class _RunningScreenState extends State<RunningScreen> {
  _RunningInputMode _mode = _RunningInputMode.gps;

  // GPS Controller
  late final RunningTrackerController _tracker;
  final _gpsSummaryFormKey = GlobalKey<FormState>();
  final _gpsTitleController = TextEditingController(text: 'Lari GPS');
  final _gpsNotesController = TextEditingController();
  bool _savingGps = false;

  // Manual entry form
  final _manualFormKey = GlobalKey<FormState>();
  final _titleController = TextEditingController(text: 'Sesi Lari');
  final _distanceController = TextEditingController();
  final _durationController = TextEditingController();
  final _caloriesController = TextEditingController();
  final _notesController = TextEditingController();
  bool _customCaloriesEdited = false;
  bool _savingManual = false;

  @override
  void initState() {
    super.initState();
    _tracker = RunningTrackerController(
      locationDataSource: widget.locationDataSource,
      userWeightProvider: () =>
          FitAiScope.read(context).profile?.weightKg ?? 65.0,
    );
  }

  @override
  void dispose() {
    _tracker.dispose();
    _gpsTitleController.dispose();
    _gpsNotesController.dispose();
    _titleController.dispose();
    _distanceController.dispose();
    _durationController.dispose();
    _caloriesController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  double? _parseDouble(String text) =>
      double.tryParse(text.trim().replaceAll(',', '.'));

  void _recalculateManualCalories() {
    if (_customCaloriesEdited) return;
    final provider = FitAiScope.read(context);
    final weight = provider.profile?.weightKg ?? 65.0;
    final distance = _parseDouble(_distanceController.text) ?? 0.0;
    final duration = int.tryParse(_durationController.text.trim()) ?? 0;

    final estimated = EnergyCalculator.estimateRunningBurnKcal(
      weightKg: weight,
      distanceKm: distance,
      durationMinutes: duration,
    );
    _caloriesController.text = estimated > 0 ? estimated.toString() : '';
  }

  Future<void> _saveGpsRun() async {
    if (!(_gpsSummaryFormKey.currentState?.validate() ?? false)) return;

    setState(() => _savingGps = true);
    final provider = FitAiScope.read(context);
    final durationSecs = _tracker.elapsedSeconds;
    final durationMins = durationSecs == 0 ? 1 : (durationSecs / 60).ceil();

    await provider.addRunningSession(
      title: _gpsTitleController.text,
      distanceKm: _tracker.distanceKm,
      durationMinutes: durationMins,
      durationSeconds: durationSecs,
      caloriesBurned: _tracker.estimatedCaloriesKcal,
      routeData: _tracker.routePoints,
      startedAt: _tracker.sessionStartTime,
      notes: _gpsNotesController.text,
    );

    if (!mounted) return;
    setState(() => _savingGps = false);
    _tracker.resetSession();
    _gpsTitleController.text = 'Lari GPS';
    _gpsNotesController.clear();

    _notifySavedAndReturn('Sesi lari GPS tersimpan ke dashboard.');
  }

  Future<void> _saveManualRun() async {
    if (!(_manualFormKey.currentState?.validate() ?? false)) return;

    setState(() => _savingManual = true);
    final provider = FitAiScope.read(context);
    final distance = _parseDouble(_distanceController.text)!;
    final duration = int.parse(_durationController.text.trim());
    final calories =
        int.tryParse(_caloriesController.text.trim()) ??
        EnergyCalculator.estimateRunningBurnKcal(
          weightKg: provider.profile?.weightKg ?? 65.0,
          distanceKm: distance,
          durationMinutes: duration,
        );

    await provider.addRunningSession(
      title: _titleController.text,
      distanceKm: distance,
      durationMinutes: duration,
      caloriesBurned: calories,
      notes: _notesController.text,
    );

    if (!mounted) return;
    setState(() {
      _savingManual = false;
      _customCaloriesEdited = false;
    });
    _titleController.text = 'Sesi Lari';
    _distanceController.clear();
    _durationController.clear();
    _caloriesController.clear();
    _notesController.clear();

    _notifySavedAndReturn('Sesi lari tersimpan ke dashboard.');
  }

  void _notifySavedAndReturn(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      widget.onSessionSaved?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final canSwitchMode =
        _tracker.state == RunningTrackerState.idle ||
        _tracker.state == RunningTrackerState.error;

    return Scaffold(
      appBar: AppBar(title: const Text('Pelacak Lari')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: SizedBox(
                width: double.infinity,
                child: SegmentedButton<_RunningInputMode>(
                  key: const Key('running_mode_selector'),
                  segments: const [
                    ButtonSegment(
                      value: _RunningInputMode.gps,
                      icon: Icon(Icons.gps_fixed_rounded),
                      label: Text('Pelacak GPS'),
                    ),
                    ButtonSegment(
                      value: _RunningInputMode.manual,
                      icon: Icon(Icons.edit_note_rounded),
                      label: Text('Catat Manual'),
                    ),
                  ],
                  selected: {_mode},
                  onSelectionChanged: canSwitchMode
                      ? (selection) => setState(() => _mode = selection.first)
                      : null,
                ),
              ),
            ),
            Expanded(
              child: _mode == _RunningInputMode.gps
                  ? _buildGpsView(context)
                  : _buildManualForm(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGpsView(BuildContext context) {
    return ListenableBuilder(
      listenable: _tracker,
      builder: (context, _) {
        final state = _tracker.state;
        if (state == RunningTrackerState.preparing) {
          return const LoadingState(
            message: 'Memeriksa layanan GPS dan izin lokasi...',
          );
        }
        if (state == RunningTrackerState.error) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ErrorState(
                  title: _tracker.gpsStatus.label,
                  message:
                      _tracker.errorMessage ?? 'Layanan GPS tidak tersedia.',
                  onRetry: _tracker.startSession,
                ),
                const SizedBox(height: 12),
                if (_tracker.canOpenLocationSettings)
                  SecondaryButton(
                    label: 'Buka Pengaturan Lokasi',
                    icon: Icons.location_on_outlined,
                    fullWidth: true,
                    onPressed: _tracker.openLocationSettings,
                  ),
                if (_tracker.canOpenAppSettings) ...[
                  const SizedBox(height: 8),
                  SecondaryButton(
                    label: 'Buka Pengaturan Aplikasi',
                    icon: Icons.settings_outlined,
                    fullWidth: true,
                    onPressed: _tracker.openAppSettings,
                  ),
                ],
                const SizedBox(height: 8),
                SecondaryButton(
                  label: 'Gunakan Catat Manual',
                  icon: Icons.edit_note_rounded,
                  fullWidth: true,
                  onPressed: () {
                    _tracker.resetSession();
                    setState(() => _mode = _RunningInputMode.manual);
                  },
                ),
              ],
            ),
          );
        }
        if (state == RunningTrackerState.finished) {
          return _buildGpsFinishedSummary(context);
        }
        return _buildGpsActiveOrIdle(context);
      },
    );
  }

  Widget _buildGpsActiveOrIdle(BuildContext context) {
    final theme = Theme.of(context);
    final isRunning = _tracker.state == RunningTrackerState.running;
    final isPaused = _tracker.state == RunningTrackerState.paused;
    final isIdle = _tracker.state == RunningTrackerState.idle;

    final statusColor = switch (_tracker.gpsStatus) {
      GpsSignalStatus.ready => FitAiColors.success,
      GpsSignalStatus.weakSignal => FitAiColors.warning,
      GpsSignalStatus.disabled ||
      GpsSignalStatus.permissionDenied ||
      GpsSignalStatus.permissionDeniedForever => FitAiColors.error,
      _ => FitAiColors.primary,
    };

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FitnessCard(
            elevated: true,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            borderColor: statusColor.withValues(alpha: 0.4),
            child: Row(
              children: [
                Icon(Icons.gps_fixed_rounded, color: statusColor, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _tracker.gpsStatus.label,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: statusColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (_tracker.lastAccuracyMeters != null)
                  Text(
                    '±${_tracker.lastAccuracyMeters!.toStringAsFixed(0)} m',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: FitAiColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          FitnessCard(
            elevated: true,
            borderColor: FitAiColors.primary.withValues(alpha: 0.35),
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Text(
                  isPaused
                      ? 'SESI DIJEDA'
                      : (isRunning ? 'SEDANG BERLARI' : 'SIAP BERLARI'),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: isPaused ? FitAiColors.warning : FitAiColors.primary,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _tracker.formattedDuration,
                  key: const Key('gps_duration_text'),
                  style: theme.textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: FitAiColors.textPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: MetricDisplay(
                        label: 'Jarak',
                        value: _tracker.distanceKm.toStringAsFixed(2),
                        unit: 'km',
                        accentColor: FitAiColors.primary,
                      ),
                    ),
                    Expanded(
                      child: MetricDisplay(
                        label: 'Pace Saat Ini',
                        value: RunningTrackerController.formatPace(
                          _tracker.currentPaceMinPerKm,
                        ),
                        unit: '/km',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: MetricDisplay(
                        label: 'Pace Rata-rata',
                        value: RunningTrackerController.formatPace(
                          _tracker.averagePaceMinPerKm,
                        ),
                        unit: '/km',
                      ),
                    ),
                    Expanded(
                      child: MetricDisplay(
                        label: 'Estimasi Kalori',
                        value: '${_tracker.estimatedCaloriesKcal}',
                        unit: 'kkal',
                        accentColor: const Color(0xFFFB923C),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (isIdle) ...[
            PrimaryButton(
              key: const Key('gps_start_button'),
              label: 'Mulai Lari GPS',
              icon: Icons.play_arrow_rounded,
              onPressed: _tracker.startSession,
            ),
            const SizedBox(height: 12),
            RouteMapPreview(points: _tracker.routePoints),
            const SizedBox(height: 12),
            FitnessCard(
              elevated: false,
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    size: 18,
                    color: FitAiColors.textSecondary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Catatan Android: Pelacakan GPS berjalan paling akurat saat layar dan aplikasi aktif (foreground). Jika layar dikunci lama atau mode hemat baterai aktif, sistem Android dapat menjeda pembaruan lokasi di latar belakang.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            Row(
              children: [
                Expanded(
                  child: isRunning
                      ? SecondaryButton(
                          key: const Key('gps_pause_button'),
                          label: 'Jeda',
                          icon: Icons.pause_rounded,
                          fullWidth: true,
                          onPressed: _tracker.pauseSession,
                        )
                      : PrimaryButton(
                          key: const Key('gps_resume_button'),
                          label: 'Lanjutkan',
                          icon: Icons.play_arrow_rounded,
                          onPressed: _tracker.resumeSession,
                        ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: PrimaryButton(
                    key: const Key('gps_finish_button'),
                    label: 'Selesai',
                    icon: Icons.stop_rounded,
                    onPressed: _tracker.finishSession,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            RouteMapPreview(points: _tracker.routePoints),
          ],
        ],
      ),
    );
  }

  Widget _buildGpsFinishedSummary(BuildContext context) {
    final theme = Theme.of(context);

    return Form(
      key: _gpsSummaryFormKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FitnessCard(
              elevated: true,
              borderColor: FitAiColors.success.withValues(alpha: 0.45),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.flag_circle_rounded,
                        color: FitAiColors.success,
                        size: 24,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Ringkasan Sesi Lari',
                        style: theme.textTheme.titleMedium,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 1.9,
                    children: [
                      StatCard(
                        label: 'Total Jarak',
                        value: '${_tracker.distanceKm.toStringAsFixed(2)} km',
                        icon: Icons.route_outlined,
                      ),
                      StatCard(
                        label: 'Total Durasi',
                        value: _tracker.formattedDuration,
                        icon: Icons.timer_outlined,
                        iconColor: FitAiColors.info,
                      ),
                      StatCard(
                        label: 'Pace Rata-rata',
                        value:
                            '${RunningTrackerController.formatPace(_tracker.averagePaceMinPerKm)} /km',
                        icon: Icons.speed_rounded,
                        iconColor: FitAiColors.success,
                      ),
                      StatCard(
                        label: 'Estimasi Kalori',
                        value: '${_tracker.estimatedCaloriesKcal} kkal',
                        icon: Icons.local_fire_department_outlined,
                        iconColor: const Color(0xFFFB923C),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            RouteMapPreview(points: _tracker.routePoints),
            const SizedBox(height: 14),
            TextFormField(
              controller: _gpsTitleController,
              decoration: const InputDecoration(
                labelText: 'Nama Sesi Lari',
                prefixIcon: Icon(Icons.directions_run_rounded),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _gpsNotesController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Catatan (opsional)',
                hintText: 'Rute, cuaca, atau kondisi tubuh',
              ),
            ),
            const SizedBox(height: 18),
            PrimaryButton(
              key: const Key('gps_save_summary_button'),
              label: _savingGps ? 'Menyimpan...' : 'Simpan Sesi Lari',
              icon: Icons.save_outlined,
              isLoading: _savingGps,
              onPressed: _saveGpsRun,
            ),
            const SizedBox(height: 10),
            SecondaryButton(
              label: 'Buang & Ulangi',
              icon: Icons.refresh_rounded,
              fullWidth: true,
              onPressed: _tracker.resetSession,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildManualForm(BuildContext context) {
    final profile = FitAiScope.of(context).profile;

    return Form(
      key: _manualFormKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              key: const Key('run_title_field'),
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Nama Sesi Lari',
                prefixIcon: Icon(Icons.directions_run_rounded),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    key: const Key('run_distance_field'),
                    controller: _distanceController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (_) => _recalculateManualCalories(),
                    decoration: const InputDecoration(
                      labelText: 'Jarak (km)',
                      hintText: 'Contoh: 5.0',
                    ),
                    validator: (value) {
                      final parsed = _parseDouble(value ?? '');
                      if (parsed == null || parsed <= 0 || parsed > 300) {
                        return 'Masukkan jarak > 0';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    key: const Key('run_duration_field'),
                    controller: _durationController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => _recalculateManualCalories(),
                    decoration: const InputDecoration(
                      labelText: 'Durasi (menit)',
                      hintText: 'Contoh: 30',
                    ),
                    validator: (value) {
                      final parsed = int.tryParse(value?.trim() ?? '');
                      if (parsed == null || parsed <= 0 || parsed > 1440) {
                        return 'Masukkan durasi > 0';
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('run_calories_field'),
              controller: _caloriesController,
              keyboardType: TextInputType.number,
              onChanged: (_) => _customCaloriesEdited = true,
              decoration: InputDecoration(
                labelText: 'Kalori Terbakar (kkal)',
                helperMaxLines: 2,
                helperText: profile != null
                    ? 'Otomatis diestimasi memakai berat ${profile.weightKg.toStringAsFixed(1)} kg (dapat diubah sesuai perangkat Anda).'
                    : 'Estimasi memakai acuan 65 kg jika profil belum diisi (dapat diubah).',
                prefixIcon: const Icon(Icons.local_fire_department_outlined),
              ),
              validator: (value) {
                final parsed = int.tryParse(value?.trim() ?? '');
                if (parsed == null || parsed < 0 || parsed > 10000) {
                  return 'Masukkan angka kalori yang valid';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _notesController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Catatan (opsional)',
                hintText: 'Rute, treadmill, atau kondisi tubuh saat berlari',
              ),
            ),
            const SizedBox(height: 20),
            PrimaryButton(
              key: const Key('save_run_button'),
              label: _savingManual ? 'Menyimpan...' : 'Selesai & Simpan Lari',
              icon: Icons.check_circle_outline,
              isLoading: _savingManual,
              onPressed: _saveManualRun,
            ),
          ],
        ),
      ),
    );
  }
}

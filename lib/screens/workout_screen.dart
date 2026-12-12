import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/activity_record.dart';
import '../models/exercise_library.dart';
import '../models/fitness_goal.dart';
import '../providers/fitai_provider.dart';
import '../providers/rest_timer_controller.dart';
import '../services/date_formatter.dart';
import '../services/energy_calculator.dart';
import '../services/workout_analytics_service.dart';
import '../theme/fitai_theme.dart';
import '../widgets/design_system/fitai_components.dart';
import '../widgets/exercise_library_sheet.dart';
import '../widgets/rest_timer_card.dart';
import '../widgets/workout_detail_sheet.dart';

enum _WorkoutTabMode { session, library, history }

/// Strength Workout Tracker with Exercise Library, Rest Timer, Analytics, and History.
class WorkoutScreen extends StatefulWidget {
  const WorkoutScreen({super.key, this.onSessionSaved});

  final VoidCallback? onSessionSaved;

  @override
  State<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends State<WorkoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _analyticsService = const WorkoutAnalyticsService();
  final _restTimer = RestTimerController();

  final _titleController = TextEditingController();
  final _durationController = TextEditingController(text: '30');
  final _setsController = TextEditingController(text: '0');
  final _caloriesController = TextEditingController();
  final _notesController = TextEditingController();

  _WorkoutTabMode _tabMode = _WorkoutTabMode.session;
  WorkoutPreference _selectedCategory = WorkoutPreference.strength;
  final List<WorkoutExercise> _sessionExercises = [];
  late String _draftSessionId;

  // Library browse filters
  MuscleGroup? _libraryGroup;
  String _libraryQuery = '';

  Timer? _timer;
  int _elapsedSeconds = 0;
  bool _isRunning = false;
  bool _caloriesEdited = false;
  bool _initialized = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _draftSessionId = 'wrk_${DateTime.now().microsecondsSinceEpoch}';
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;

    final profile = FitAiScope.read(context).profile;
    if (profile != null && profile.workoutPreferences.isNotEmpty) {
      final preferredNonRun = profile.workoutPreferences
          .where((p) => p != WorkoutPreference.running)
          .toList();
      _selectedCategory = preferredNonRun.isNotEmpty
          ? preferredNonRun.first
          : profile.workoutPreferences.first;
    }
    _titleController.text = 'Sesi ${_selectedCategory.label}';
    _recalculateCalories();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _restTimer.dispose();
    _titleController.dispose();
    _durationController.dispose();
    _setsController.dispose();
    _caloriesController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _recalculateCalories() {
    if (_caloriesEdited) return;
    final profile = FitAiScope.read(context).profile;
    final weight = profile?.weightKg ?? 65.0;
    final duration = int.tryParse(_durationController.text.trim()) ?? 0;
    final estimated = EnergyCalculator.estimateWorkoutBurnKcal(
      weightKg: weight,
      category: _selectedCategory,
      durationMinutes: duration,
    );
    _caloriesController.text = estimated > 0 ? estimated.toString() : '';
  }

  void _toggleTimer() {
    if (_isRunning) {
      _timer?.cancel();
      setState(() => _isRunning = false);
      return;
    }
    setState(() => _isRunning = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _elapsedSeconds++;
        final mins = (_elapsedSeconds / 60).ceil();
        _durationController.text = mins.toString();
      });
      _recalculateCalories();
    });
  }

  void _syncExerciseTotals() {
    final sets = _sessionExercises.fold(0, (sum, e) => sum + e.sets);
    _setsController.text = sets.toString();
  }

  Future<void> _pickExerciseFromLibrary() async {
    final added = await showExercisePickerSheet(
      context,
      sessionId: _draftSessionId,
    );
    if (added != null) {
      setState(() {
        _sessionExercises.add(added);
        _syncExerciseTotals();
      });
      _restTimer.setDurationSeconds(added.restSeconds);
    }
  }

  Future<void> _addExerciseDefinition(ExerciseDefinition def) async {
    final configured = await showConfigureExerciseDialog(
      context,
      exercise: def,
      sessionId: _draftSessionId,
    );
    if (configured != null && mounted) {
      setState(() {
        _sessionExercises.add(configured);
        _syncExerciseTotals();
        _tabMode = _WorkoutTabMode.session;
      });
      _restTimer.setDurationSeconds(configured.restSeconds);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('${configured.exerciseName} ditambahkan.')),
        );
    }
  }

  String _formatClock(int totalSeconds) {
    final mins = totalSeconds ~/ 60;
    final secs = totalSeconds % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  Future<void> _saveWorkout() async {
    _timer?.cancel();
    setState(() => _isRunning = false);

    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _saving = true);
    final provider = FitAiScope.read(context);
    final duration = int.parse(_durationController.text.trim());
    final sets = int.tryParse(_setsController.text.trim()) ?? 0;
    final calories = int.parse(_caloriesController.text.trim());

    await provider.addWorkoutSession(
      title: _titleController.text,
      category: _selectedCategory,
      durationMinutes: duration,
      durationSeconds: _elapsedSeconds > 0 ? _elapsedSeconds : duration * 60,
      caloriesBurned: calories,
      totalSets: sets,
      exerciseDetails: List.unmodifiable(_sessionExercises),
      notes: _notesController.text,
    );

    if (!mounted) return;
    setState(() {
      _saving = false;
      _elapsedSeconds = 0;
      _caloriesEdited = false;
      _sessionExercises.clear();
      _draftSessionId = 'wrk_${DateTime.now().microsecondsSinceEpoch}';
    });
    _restTimer.reset();
    _titleController.text = 'Sesi ${_selectedCategory.label}';
    _durationController.text = '30';
    _setsController.text = '0';
    _notesController.clear();
    _recalculateCalories();

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Latihan selesai & tersimpan.')),
      );
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      widget.onSessionSaved?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pelacak Latihan')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: SizedBox(
                width: double.infinity,
                child: SegmentedButton<_WorkoutTabMode>(
                  key: const Key('workout_mode_selector'),
                  segments: const [
                    ButtonSegment(
                      value: _WorkoutTabMode.session,
                      icon: Icon(Icons.fitness_center_rounded),
                      label: Text('Sesi'),
                    ),
                    ButtonSegment(
                      value: _WorkoutTabMode.library,
                      icon: Icon(Icons.menu_book_rounded),
                      label: Text('Pustaka'),
                    ),
                    ButtonSegment(
                      value: _WorkoutTabMode.history,
                      icon: Icon(Icons.history_rounded),
                      label: Text('Riwayat'),
                    ),
                  ],
                  selected: {_tabMode},
                  onSelectionChanged: (selection) =>
                      setState(() => _tabMode = selection.first),
                ),
              ),
            ),
            Expanded(
              child: switch (_tabMode) {
                _WorkoutTabMode.session => _buildSessionBuilder(context),
                _WorkoutTabMode.library => _buildLibraryBrowser(context),
                _WorkoutTabMode.history => _buildHistoryAndAnalytics(context),
              },
            ),
          ],
        ),
      ),
      bottomNavigationBar: _tabMode == _WorkoutTabMode.session
          ? SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                decoration: const BoxDecoration(
                  color: FitAiColors.surface,
                  border: Border(top: BorderSide(color: FitAiColors.border)),
                ),
                child: PrimaryButton(
                  key: const Key('save_workout_button'),
                  label: _saving
                      ? 'Menyimpan...'
                      : 'Selesaikan & Simpan Latihan',
                  icon: Icons.check_circle_outline,
                  isLoading: _saving,
                  onPressed: _saveWorkout,
                ),
              ),
            )
          : null,
    );
  }

  Widget _buildSessionBuilder(BuildContext context) {
    final theme = Theme.of(context);
    final profile = FitAiScope.of(context).profile;
    final draftReps = _sessionExercises.fold(
      0,
      (sum, e) => sum + (e.sets * e.reps),
    );
    final draftVolume = _sessionExercises.fold(0.0, (sum, e) => sum + e.volume);

    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FitnessCard(
              elevated: true,
              borderColor: const Color(0xFFFB923C).withValues(alpha: 0.35),
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text(
                    'Timer Latihan',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: const Color(0xFFFB923C),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _formatClock(_elapsedSeconds),
                    style: theme.textTheme.displaySmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: FitAiColors.textPrimary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 10),
                  PrimaryButton(
                    label: _isRunning ? 'Jeda Timer' : 'Mulai Timer',
                    icon: _isRunning
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    onPressed: _toggleTimer,
                    fullWidth: false,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text('Jenis Latihan', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: WorkoutPreference.values.map((category) {
                final selected = category == _selectedCategory;
                return ChoiceChip(
                  label: Text(category.label),
                  selected: selected,
                  onSelected: (_) {
                    setState(() {
                      _selectedCategory = category;
                      if (_titleController.text.startsWith('Sesi ')) {
                        _titleController.text = 'Sesi ${category.label}';
                      }
                    });
                    _recalculateCalories();
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            TextFormField(
              key: const Key('workout_title_field'),
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Nama Sesi Latihan',
                prefixIcon: Icon(Icons.fitness_center_rounded),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    key: const Key('workout_duration_field'),
                    controller: _durationController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => _recalculateCalories(),
                    decoration: const InputDecoration(
                      labelText: 'Durasi (menit)',
                    ),
                    validator: (value) {
                      final parsed = int.tryParse(value?.trim() ?? '');
                      if (parsed == null || parsed <= 0 || parsed > 600) {
                        return '1–600 mnt';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    key: const Key('workout_sets_field'),
                    controller: _setsController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Total Set'),
                    validator: (value) {
                      final parsed = int.tryParse(value?.trim() ?? '');
                      if (parsed == null || parsed < 0 || parsed > 200) {
                        return '0–200 set';
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('workout_calories_field'),
              controller: _caloriesController,
              keyboardType: TextInputType.number,
              onChanged: (_) => _caloriesEdited = true,
              decoration: InputDecoration(
                labelText: 'Kalori Terbakar (kkal)',
                helperMaxLines: 2,
                helperText:
                    'Estimasi MET (${_selectedCategory.label}, ${profile?.weightKg.toStringAsFixed(1) ?? '65.0'} kg) — dapat diedit.',
                prefixIcon: const Icon(Icons.local_fire_department_outlined),
              ),
              validator: (value) {
                final parsed = int.tryParse(value?.trim() ?? '');
                if (parsed == null || parsed < 0 || parsed > 5000) {
                  return 'Masukkan kalori yang valid';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            SectionHeader(
              title: 'Daftar Gerakan (${_sessionExercises.length})',
              subtitle:
                  '$draftReps reps • Volume ${draftVolume.toStringAsFixed(0)} kg',
              actionLabel: 'Tambah Gerakan',
              actionIcon: Icons.add_rounded,
              onAction: _pickExerciseFromLibrary,
            ),
            const SizedBox(height: 8),
            if (_sessionExercises.isEmpty)
              EmptyState(
                icon: Icons.fitness_center_outlined,
                title: 'Belum ada gerakan dipilih',
                message: 'Pilih latihan dari Pustaka 7 kelompok otot untuk mencatat set, repetisi, dan beban (kg).',
                actionLabel: 'Pilih dari Pustaka',
                onAction: _pickExerciseFromLibrary,
              )
            else
              ..._sessionExercises.asMap().entries.map((entry) {
                final idx = entry.key;
                final ex = entry.value;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: FitnessCard(
                    elevated: true,
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ex.exerciseName,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${ex.sets} set × ${ex.reps} reps × ${ex.weightKg.toStringAsFixed(1)} kg • Vol: ${ex.volume.toStringAsFixed(0)} kg',
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Hapus gerakan',
                          icon: const Icon(
                            Icons.delete_outline,
                            size: 18,
                            color: FitAiColors.textSecondary,
                          ),
                          onPressed: () {
                            setState(() {
                              _sessionExercises.removeAt(idx);
                              _syncExerciseTotals();
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                );
              }),
            const SizedBox(height: 14),
            RestTimerCard(controller: _restTimer),
            const SizedBox(height: 14),
            TextFormField(
              controller: _notesController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Catatan Latihan (opsional)',
                hintText: 'Progres beban, fokus otot, atau kondisi tubuh',
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildLibraryBrowser(BuildContext context) {
    final theme = Theme.of(context);
    final items = ExerciseLibrary.filter(
      group: _libraryGroup,
      query: _libraryQuery,
    );

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
          child: TextField(
            decoration: const InputDecoration(
              hintText: 'Cari latihan atau alat...',
              prefixIcon: Icon(Icons.search_rounded),
              isDense: true,
            ),
            onChanged: (v) => setState(() => _libraryQuery = v),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: const Text('Semua'),
                  selected: _libraryGroup == null,
                  onSelected: (_) => setState(() => _libraryGroup = null),
                ),
              ),
              ...MuscleGroup.values.map((group) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(group.label),
                    selected: _libraryGroup == group,
                    onSelected: (_) => setState(() => _libraryGroup = group),
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: items.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(16),
                  child: EmptyState(
                    icon: Icons.search_off_rounded,
                    title: 'Latihan tidak ditemukan',
                    message: 'Coba ubah filter kelompok otot atau kata kunci.',
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final ex = items[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: FitnessCard(
                        elevated: true,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    ex.name,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                Chip(
                                  label: Text(ex.difficulty.label),
                                  visualDensity: VisualDensity.compact,
                                ),
                              ],
                            ),
                            Text(
                              '${ex.muscleGroup.label} • ${ex.equipment}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: FitAiColors.primary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              ex.instructions,
                              style: theme.textTheme.bodySmall,
                            ),
                            const SizedBox(height: 10),
                            SecondaryButton(
                              label: 'Tambahkan ke Sesi',
                              icon: Icons.add_rounded,
                              fullWidth: true,
                              onPressed: () => _addExerciseDefinition(ex),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildHistoryAndAnalytics(BuildContext context) {
    final provider = FitAiScope.of(context);
    final sessions = provider.workoutSessions;
    final analytics = _analyticsService.summarize(sessions, now: provider.now);
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
      children: [
        FitnessCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader(
                title: 'Analitik Latihan Aktual',
                subtitle: 'Dihitung langsung dari riwayat database',
              ),
              const SizedBox(height: 12),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.85,
                children: [
                  StatCard(
                    label: 'Frekuensi Latihan',
                    value: '${analytics.totalSessions} sesi',
                    subtitle: '${analytics.sessionsLast7Days} sesi / 7 hari',
                    icon: Icons.calendar_today_outlined,
                    iconColor: FitAiColors.primary,
                  ),
                  StatCard(
                    label: 'Total Volume',
                    value: '${analytics.totalVolumeKg.toStringAsFixed(0)} kg',
                    subtitle: 'set × reps × beban',
                    icon: Icons.fitness_center_rounded,
                    iconColor: const Color(0xFFFB923C),
                  ),
                  StatCard(
                    label: 'Total Set & Reps',
                    value: '${analytics.totalSets} set',
                    subtitle: '${analytics.totalReps} repetisi',
                    icon: Icons.repeat_rounded,
                    iconColor: FitAiColors.success,
                  ),
                  StatCard(
                    label: 'Durasi Total',
                    value: '${analytics.totalDurationMinutes} mnt',
                    subtitle:
                        'Rata-rata ${analytics.averageDurationMinutes} mnt',
                    icon: Icons.timer_outlined,
                    iconColor: FitAiColors.info,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SectionHeader(
          title: 'Riwayat Latihan (${sessions.length})',
          subtitle: 'Ketuk sesi untuk melihat rincian gerakan & volume',
        ),
        const SizedBox(height: 10),
        if (sessions.isEmpty)
          EmptyState(
            icon: Icons.history_toggle_off,
            title: 'Belum ada riwayat latihan',
            message: 'Buat sesi latihan kekuatan pertama Anda untuk memantau total set, repetisi, dan volume beban.',
            actionLabel: 'Buat Sesi Sekarang',
            onAction: () => setState(() => _tabMode = _WorkoutTabMode.session),
          )
        else
          ...sessions.map(
            (session) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: FitnessCard(
                elevated: true,
                padding: const EdgeInsets.all(12),
                onTap: () => showWorkoutDetailSheet(
                  context,
                  session: session,
                  now: provider.now,
                  onDelete: () => provider.deleteWorkoutSession(session.id),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFB923C).withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.fitness_center_rounded,
                        color: Color(0xFFFB923C),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            session.workoutName,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${session.totalSets} set • ${session.totalVolume.toStringAsFixed(0)} kg • ${session.durationMinutes} mnt',
                            style: theme.textTheme.bodySmall,
                          ),
                          Text(
                            DateFormatter.formatActivityTimestamp(
                              session.startTime,
                              provider.now,
                            ),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: FitAiColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Hapus sesi',
                      icon: const Icon(
                        Icons.delete_outline,
                        size: 18,
                        color: FitAiColors.textSecondary,
                      ),
                      onPressed: () =>
                          provider.deleteWorkoutSession(session.id),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

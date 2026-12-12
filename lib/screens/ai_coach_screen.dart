import 'package:material_ui/material_ui.dart';

import '../models/ai_message.dart';
import '../models/fitness_goal.dart';
import '../providers/fitai_provider.dart';
import '../services/ai_coach_service.dart';
import '../services/date_formatter.dart';
import '../theme/fitai_theme.dart';
import '../widgets/design_system/fitai_components.dart';

/// AI Personal Coach screen integrating BangunWeb AI Router (`bw-swift`), SQLite history, and retry.
class AiCoachScreen extends StatefulWidget {
  const AiCoachScreen({super.key, this.coachClient});

  final AiCoachClient? coachClient;

  @override
  State<AiCoachScreen> createState() => _AiCoachScreenState();
}

class _AiCoachScreenState extends State<AiCoachScreen> {
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();
  final _contextBuilder = const UserCoachContextBuilder();
  late final AiCoachClient _client;

  bool _isSending = false;
  String? _lastErrorMessage;
  String? _failedPrompt;

  static const _quickPrompts = <String>[
    'Analisis latihan saya',
    'Tinjau nutrisi saya',
    'Tingkatkan lari saya',
    'Tinjau progres mingguan saya',
    'Jelaskan BMR & TDEE saya',
  ];

  @override
  void initState() {
    super.initState();
    _client = widget.coachClient ?? BangunWebCoachService();
  }

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendPrompt(String rawPrompt, {bool isRetry = false}) async {
    final prompt = rawPrompt.trim();
    if (prompt.isEmpty || _isSending) return;

    final provider = FitAiScope.read(context);
    setState(() {
      _isSending = true;
      _lastErrorMessage = null;
      _failedPrompt = null;
      if (!isRetry) {
        _inputController.clear();
      }
    });

    if (!isRetry) {
      await provider.addAiMessage(role: AiMessageRole.user, message: prompt);
      _scrollToBottom();
    }

    if (!_client.hasApiKey) {
      final localReply = _buildOfflineSummaryReply(provider, prompt);
      await provider.addAiMessage(
        role: AiMessageRole.assistant,
        message: localReply,
      );
      if (mounted) {
        setState(() => _isSending = false);
        _scrollToBottom();
      }
      return;
    }

    try {
      final contextSummary = _contextBuilder.buildSummary(
        profile: provider.profile,
        estimate: provider.energyEstimate,
        runningSessions: provider.runningSessions,
        workoutSessions: provider.workoutSessions,
        todayNutrition: provider.todayNutritionSummary,
        todayActivity: provider.todayActivitySummary,
        now: provider.now,
      );

      final allMessages = provider.aiMessages;
      final shouldTrimLast =
          allMessages.isNotEmpty &&
          allMessages.last.role == AiMessageRole.user &&
          allMessages.last.message == prompt;
      final priorHistory = shouldTrimLast
          ? allMessages.sublist(0, allMessages.length - 1)
          : allMessages;

      final reply = await _client.generateReply(
        userPrompt: prompt,
        contextSummary: contextSummary,
        recentHistory: priorHistory,
      );

      await provider.addAiMessage(
        role: AiMessageRole.assistant,
        message: reply,
      );
      if (mounted) {
        setState(() => _isSending = false);
        _scrollToBottom();
      }
    } on AiCoachException catch (error) {
      if (mounted) {
        setState(() {
          _isSending = false;
          _lastErrorMessage = error.message;
          _failedPrompt = prompt;
        });
        _scrollToBottom();
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isSending = false;
          _lastErrorMessage =
              'Gagal menghubungi BangunWeb AI Router. Silakan coba lagi.';
          _failedPrompt = prompt;
        });
        _scrollToBottom();
      }
    }
  }

  String _buildOfflineSummaryReply(FitAiProvider provider, String prompt) {
    final profile = provider.profile;
    final estimate = provider.energyEstimate;
    final activity = provider.todayActivitySummary;
    final nutrition = provider.todayNutritionSummary;
    final lower = prompt.toLowerCase();

    const header =
        '[Ringkasan Lokal Offline — API Key BangunWeb belum dikonfigurasi]\n';

    if (profile == null || estimate == null) {
      return '${header}Profil belum diatur di database. Tercatat ${activity.totalSessionCount} sesi aktivitas (${activity.totalCaloriesBurned} kkal) dan ${nutrition.totalCaloriesIn} kkal asupan hari ini. Lengkapi profil Anda untuk menghitung estimasi BMR/TDEE.';
    }

    if (lower.contains('bmr') || lower.contains('tdee')) {
      return '${header}Estimasi energi dihitung memakai ${estimate.methodName}:\n'
          '• BMR (istirahat dasar): ${estimate.bmrKcal} kkal/hari\n'
          '• TDEE (dengan tingkat ${profile.activityLevel.label}): ${estimate.tdeeKcal} kkal/hari\n'
          '• Target asupan (${profile.fitnessGoal.label}): ${estimate.targetCaloriesKcal} kkal/hari\n\n'
          'Catatan: Ini adalah estimasi matematis, bukan pengukuran medis.';
    }

    if (lower.contains('nutrisi') || lower.contains('makan')) {
      final remaining = estimate.targetCaloriesKcal - nutrition.totalCaloriesIn;
      final remainingText = remaining >= 0
          ? 'tersisa ~$remaining kkal dari target estimasi'
          : 'melebihi target estimasi sebesar ${remaining.abs()} kkal';
      return '${header}Ringkasan nutrisi aktual hari ini:\n'
          '• Kalori masuk: ${nutrition.totalCaloriesIn} / ${estimate.targetCaloriesKcal} kkal ($remainingText)\n'
          '• Protein: ${nutrition.totalProteinGrams.toStringAsFixed(1)} g / ${estimate.proteinTargetGrams} g\n'
          '• Karbohidrat: ${nutrition.totalCarbsGrams.toStringAsFixed(1)} g / ${estimate.carbsTargetGrams} g\n'
          '• Lemak: ${nutrition.totalFatGrams.toStringAsFixed(1)} g / ${estimate.fatTargetGrams} g';
    }

    if (lower.contains('lari')) {
      final runs = provider.runningSessions;
      final totalKm = runs.fold<double>(0.0, (s, r) => s + r.distanceKm);
      return '${header}Riwayat lari tercatat: ${runs.length} sesi (${totalKm.toStringAsFixed(2)} km total).\n'
          'Hari ini: ${activity.totalRunningDistanceKm.toStringAsFixed(2)} km.\n'
          'Saran umum: tingkatkan jarak mingguan secara bertahap (sekitar 10%) dan perhatikan pemulihan.';
    }

    final totalWorkouts = provider.workoutSessions.length;
    final goalHint = switch (profile.fitnessGoal) {
      FitnessGoal.weightLoss => 'Jaga defisit moderat dan latihan rutin.',
      FitnessGoal.muscleGain =>
        'Fokus latihan beban progresif & protein cukup.',
      FitnessGoal.improveEndurance => 'Bangun durasi kardio secara bertahap.',
      FitnessGoal.maintainFitness ||
      FitnessGoal.generalFitness => 'Pertahankan konsistensi aktivitas harian.',
    };
    return '${header}Progres tercatat:\n'
        '• Aktivitas hari ini: ${activity.totalDurationMinutes} mnt (${activity.totalCaloriesBurned} kkal tercatat)\n'
        '• Total sesi latihan kekuatan: $totalWorkouts sesi\n'
        '• Nutrisi hari ini: ${nutrition.totalCaloriesIn} / ${estimate.targetCaloriesKcal} kkal\n'
        '• $goalHint (Informasi edukatif, bukan saran medis.)';
  }

  Future<void> _openApiConfigDialog() async {
    final result = await showDialog<String?>(
      context: context,
      builder: (_) => _BangunWebConfigDialog(hasActiveKey: _client.hasApiKey),
    );
    if (result == null) return;
    setState(() {
      _client.setSessionApiKey(result);
      _lastErrorMessage = null;
    });
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            _client.hasApiKey
                ? 'API Key BangunWeb sesi aktif (model ${_client.modelName}).'
                : 'API Key sesi dihapus. Mode ringkasan lokal aktif.',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = FitAiScope.of(context);
    final messages = provider.aiMessages;

    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Coach'),
        actions: [
          IconButton(
            key: const Key('ai_config_button'),
            tooltip: 'Konfigurasi BangunWeb AI',
            icon: Icon(
              _client.hasApiKey
                  ? Icons.vpn_key_rounded
                  : Icons.vpn_key_outlined,
              color: _client.hasApiKey
                  ? FitAiColors.primary
                  : FitAiColors.textSecondary,
            ),
            onPressed: _openApiConfigDialog,
          ),
          if (messages.isNotEmpty)
            IconButton(
              key: const Key('ai_clear_history_button'),
              tooltip: 'Hapus riwayat chat',
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: _isSending ? null : provider.clearAiMessages,
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: const BoxDecoration(
                color: FitAiColors.surface,
                border: Border(bottom: BorderSide(color: FitAiColors.border)),
              ),
              child: Row(
                children: [
                  Icon(
                    _client.hasApiKey
                        ? Icons.cloud_done_outlined
                        : Icons.offline_bolt_outlined,
                    size: 16,
                    color: _client.hasApiKey
                        ? FitAiColors.success
                        : FitAiColors.warning,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _client.hasApiKey
                          ? 'Terhubung ke BangunWeb AI Router (${_client.modelName}) • Konteks aktif: ${provider.hasProfile ? 'Profil siap' : 'Profil belum diisi'}, ${provider.workoutSessions.length} latihan, ${provider.runningSessions.length} lari.'
                          : 'Mode Ringkasan Lokal (API key belum diisi) • Ketuk ikon kunci untuk mengaktifkan BangunWeb AI.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                controller: _scrollController,
                padding: const EdgeInsets.all(16),
                children: [
                  if (messages.isEmpty)
                    FitnessCard(
                      elevated: true,
                      borderColor: FitAiColors.primary.withValues(alpha: 0.3),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.auto_awesome_rounded,
                                color: FitAiColors.primary,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'FitAI Personal Coach',
                                style: theme.textTheme.titleSmall,
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            provider.hasProfile
                                ? 'Halo ${provider.profile!.name}! Pilih pertanyaan cepat di bawah atau ketik pertanyaan Anda. Hanya ringkasan aktivitas, nutrisi, dan target yang relevan yang dikirim ke BangunWeb AI Router.'
                                : 'Halo! Lengkapi profil Anda untuk analisis personal, atau ajukan pertanyaan umum mengenai kebugaran.',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ...messages.map((msg) {
                    final isUser = msg.role == AiMessageRole.user;
                    return Align(
                      alignment: isUser
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        constraints: const BoxConstraints(maxWidth: 320),
                        decoration: BoxDecoration(
                          color: isUser
                              ? FitAiColors.primary
                              : FitAiColors.surfaceElevated,
                          borderRadius: BorderRadius.circular(FitAiRadius.md),
                          border: isUser
                              ? null
                              : Border.all(color: FitAiColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              msg.message,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: isUser
                                    ? FitAiColors.onPrimary
                                    : FitAiColors.textPrimary,
                                fontWeight: isUser
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              DateFormatter.formatTime(msg.createdAt),
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontSize: 10,
                                color: isUser
                                    ? FitAiColors.onPrimary.withValues(
                                        alpha: 0.7,
                                      )
                                    : FitAiColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                  if (_isSending)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: LoadingState(
                        message: 'FitAI Coach sedang menganalisis data...',
                      ),
                    ),
                  if (_lastErrorMessage != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: ErrorState(
                        title: 'Gagal Memperoleh Respons AI',
                        message: _lastErrorMessage!,
                        retryLabel: 'Coba Lagi',
                        onRetry: _failedPrompt == null
                            ? null
                            : () => _sendPrompt(_failedPrompt!, isRetry: true),
                      ),
                    ),
                ],
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                children: _quickPrompts.map((prompt) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ActionChip(
                      label: Text(prompt),
                      onPressed: _isSending ? null : () => _sendPrompt(prompt),
                    ),
                  );
                }).toList(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('ai_coach_input'),
                      controller: _inputController,
                      enabled: !_isSending,
                      decoration: const InputDecoration(
                        hintText:
                            'Tanya seputar latihan, nutrisi, atau progres...',
                        isDense: true,
                      ),
                      onSubmitted: (v) => _sendPrompt(v),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    key: const Key('ai_coach_send_button'),
                    tooltip: 'Kirim pertanyaan',
                    style: IconButton.styleFrom(
                      backgroundColor: FitAiColors.primary,
                      foregroundColor: FitAiColors.onPrimary,
                    ),
                    onPressed: _isSending
                        ? null
                        : () => _sendPrompt(_inputController.text),
                    icon: const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BangunWebConfigDialog extends StatefulWidget {
  const _BangunWebConfigDialog({required this.hasActiveKey});

  final bool hasActiveKey;

  @override
  State<_BangunWebConfigDialog> createState() => _BangunWebConfigDialogState();
}

class _BangunWebConfigDialogState extends State<_BangunWebConfigDialog> {
  final _keyController = TextEditingController();

  @override
  void dispose() {
    _keyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AlertDialog(
      backgroundColor: FitAiColors.surface,
      title: const Text('Konfigurasi BangunWeb AI Router'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Keamanan API Key & Konfigurasi Demo:',
              style: theme.textTheme.labelLarge?.copyWith(
                color: FitAiColors.warning,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '• Endpoint: router.bangunweb.com/v1/chat/completions (model bw-swift).\n'
              '• API Key tidak ditanam di kode sumber dan tidak ditampilkan di UI/log.\n'
              '• Untuk pengujian lokal, jalankan dengan --dart-define=BANGUNWEB_API_KEY=... atau tempel key sesi sementara di bawah (hanya di memori, tidak disimpan ke disk).\n'
              '• Untuk produksi, wajib gunakan backend server sebagai perantara.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            TextField(
              key: const Key('bangunweb_api_key_field'),
              controller: _keyController,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                labelText: 'API Key BangunWeb Sesi (Opsional)',
                hintText: widget.hasActiveKey
                    ? 'Key sesi aktif (isi untuk mengganti)'
                    : 'Tempel API key Anda...',
              ),
            ),
          ],
        ),
      ),
      actions: [
        if (widget.hasActiveKey)
          TextButton(
            onPressed: () => Navigator.of(context).pop(''),
            child: const Text('Hapus Key'),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          key: const Key('apply_api_key_button'),
          onPressed: () =>
              Navigator.of(context).pop(_keyController.text.trim()),
          child: const Text('Terapkan'),
        ),
      ],
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../providers/rest_timer_controller.dart';
import '../theme/fitai_theme.dart';
import 'design_system/fitai_components.dart';

/// Interactive rest timer card with duration presets, Start/Pause/Resume/Reset.
class RestTimerCard extends StatelessWidget {
  const RestTimerCard({super.key, required this.controller});

  final RestTimerController controller;

  Future<void> _showCustomDurationDialog(BuildContext context) async {
    final result = await showDialog<int>(
      context: context,
      builder: (_) => _CustomDurationDialog(
        initialSeconds: controller.targetDurationSeconds,
      ),
    );
    if (result != null) {
      controller.setDurationSeconds(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final state = controller.state;
        final isCompleted = state == RestTimerState.completed;
        final ringColor = isCompleted
            ? FitAiColors.success
            : (state == RestTimerState.paused
                  ? FitAiColors.warning
                  : FitAiColors.primary);

        return FitnessCard(
          elevated: true,
          borderColor: ringColor.withValues(alpha: 0.35),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                title: 'Rest Timer Antar-Set',
                subtitle: isCompleted
                    ? 'Waktu istirahat selesai — siap set berikutnya!'
                    : 'Target: ${controller.targetDurationSeconds} detik',
                actionLabel: 'Ubah',
                actionIcon: Icons.tune_rounded,
                onAction: () => _showCustomDurationDialog(context),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  ProgressRing(
                    progress: controller.progress,
                    size: 78,
                    color: ringColor,
                    centerLabel: controller.formattedRemaining,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (state == RestTimerState.idle ||
                            state == RestTimerState.completed)
                          PrimaryButton(
                            key: const Key('rest_start_button'),
                            label: isCompleted ? 'Mulai Lagi' : 'Mulai',
                            icon: Icons.play_arrow_rounded,
                            onPressed: controller.start,
                            fullWidth: false,
                          ),
                        if (state == RestTimerState.running)
                          SecondaryButton(
                            key: const Key('rest_pause_button'),
                            label: 'Jeda',
                            icon: Icons.pause_rounded,
                            onPressed: controller.pause,
                          ),
                        if (state == RestTimerState.paused)
                          PrimaryButton(
                            key: const Key('rest_resume_button'),
                            label: 'Lanjutkan',
                            icon: Icons.play_arrow_rounded,
                            onPressed: controller.resume,
                            fullWidth: false,
                          ),
                        SecondaryButton(
                          key: const Key('rest_reset_button'),
                          label: 'Reset',
                          icon: Icons.refresh_rounded,
                          onPressed: controller.reset,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: RestTimerController.presetDurationsSeconds.map((
                    sec,
                  ) {
                    final selected = controller.targetDurationSeconds == sec;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text('$sec dtk'),
                        selected: selected,
                        onSelected: (_) => controller.setDurationSeconds(sec),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CustomDurationDialog extends StatefulWidget {
  const _CustomDurationDialog({required this.initialSeconds});

  final int initialSeconds;

  @override
  State<_CustomDurationDialog> createState() => _CustomDurationDialogState();
}

class _CustomDurationDialogState extends State<_CustomDurationDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialSeconds.toString());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: FitAiColors.surface,
      title: const Text('Atur Durasi Istirahat'),
      content: TextField(
        controller: _controller,
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(
          labelText: 'Durasi (detik)',
          hintText: '10–600 detik',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        TextButton(
          onPressed: () {
            final parsed = int.tryParse(_controller.text.trim());
            if (parsed != null && parsed >= 10 && parsed <= 600) {
              Navigator.of(context).pop(parsed);
            }
          },
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}

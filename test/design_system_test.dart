import 'package:fitai/theme/fitai_theme.dart';
import 'package:fitai/widgets/design_system/fitai_components.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('FitAI theme uses specified dark mode color tokens', (
    tester,
  ) async {
    final theme = FitAiTheme.darkTheme;
    expect(theme.brightness, Brightness.dark);
    expect(theme.scaffoldBackgroundColor, const Color(0xFF0B0F0D));
    expect(theme.colorScheme.primary, const Color(0xFFB7F34A));
    expect(theme.colorScheme.secondary, const Color(0xFF86B82E));
    expect(theme.colorScheme.surface, const Color(0xFF141A16));
    expect(theme.colorScheme.onSurface, const Color(0xFFF5F7F4));
    expect(theme.colorScheme.onSurfaceVariant, const Color(0xFF9BA69D));
    expect(theme.colorScheme.error, const Color(0xFFF87171));
  });

  testWidgets(
    'All 12 reusable design system components render and interact without overflow',
    (tester) async {
      var primaryTapped = false;
      var secondaryTapped = false;
      var retryTapped = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: FitAiTheme.darkTheme,
          home: Scaffold(
            body: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SectionHeader(
                      title: 'Ringkasan',
                      subtitle: 'Komponen UI',
                      actionLabel: 'Aksi',
                      onAction: () {},
                    ),
                    const SizedBox(height: 8),
                    FitnessCard(
                      child: Column(
                        children: [
                          Row(
                            children: const [
                              Expanded(
                                child: StatCard(
                                  label: 'Jarak',
                                  value: '5.2 km',
                                  icon: Icons.route,
                                ),
                              ),
                              SizedBox(width: 8),
                              Expanded(
                                child: MetricDisplay(
                                  label: 'Target',
                                  value: '2000',
                                  unit: 'kkal',
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          const ProgressRing(progress: 0.75),
                          const SizedBox(height: 12),
                          const ProgressBar(
                            title: 'Progres',
                            progress: 0.5,
                            detail: '50% tercapai',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    const InputField(label: 'Nama Latihan'),
                    const SizedBox(height: 12),
                    PrimaryButton(
                      label: 'Simpan',
                      onPressed: () => primaryTapped = true,
                    ),
                    const SizedBox(height: 8),
                    SecondaryButton(
                      label: 'Batal',
                      onPressed: () => secondaryTapped = true,
                    ),
                    const SizedBox(height: 12),
                    const EmptyState(
                      icon: Icons.inbox_outlined,
                      title: 'Kosong',
                      message: 'Belum ada data.',
                    ),
                    const SizedBox(height: 12),
                    const LoadingState(),
                    const SizedBox(height: 12),
                    ErrorState(
                      message: 'Gagal memuat',
                      onRetry: () => retryTapped = true,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 500));

      await tester.ensureVisible(find.text('Simpan'));
      await tester.tap(find.text('Simpan'));
      await tester.ensureVisible(find.text('Batal'));
      await tester.tap(find.text('Batal'));
      await tester.ensureVisible(find.text('Coba Lagi'));
      await tester.tap(find.text('Coba Lagi'));

      expect(primaryTapped, isTrue);
      expect(secondaryTapped, isTrue);
      expect(retryTapped, isTrue);
    },
  );
}

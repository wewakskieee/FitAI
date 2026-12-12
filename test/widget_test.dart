import 'package:fitai/data/fitai_database.dart';
import 'package:fitai/data/fitai_repository.dart';
import 'package:fitai/main.dart';
import 'package:fitai/screens/nutrition_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  DateTime fixedMorning() => DateTime(2026, 12, 12, 8, 30);

  Future<void> scrollDashboardTo(
    WidgetTester tester,
    Finder finder, {
    double delta = 300,
  }) async {
    await tester.scrollUntilVisible(
      finder,
      delta,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('dashboard_scroll_view')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'New user sees 5-tab navigation, empty state, and zeroed real metrics',
    (tester) async {
      final repo = FitAiRepository(database: InMemoryFitAiDatabase());

      await tester.pumpWidget(
        FitAiApp(repository: repo, nowProvider: fixedMorning),
      );
      await tester.pumpAndSettle();

      // 5-item bottom navigation bar in Bahasa Indonesia.
      final bottomNav = find.byKey(const Key('main_bottom_nav'));
      expect(bottomNav, findsOneWidget);
      expect(
        find.descendant(of: bottomNav, matching: find.text('Beranda')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: bottomNav, matching: find.text('Lari')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: bottomNav, matching: find.text('Latihan')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: bottomNav, matching: find.text('Nutrisi')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: bottomNav, matching: find.text('AI Coach')),
        findsOneWidget,
      );

      expect(find.text('Selamat Pagi,'), findsOneWidget);
      expect(find.text('Pengguna Baru'), findsOneWidget);
      expect(find.text('Sabtu, 12 Desember 2026'), findsOneWidget);
      expect(find.text('Buat Profil Sekarang'), findsOneWidget);

      await scrollDashboardTo(tester, find.text('Ringkasan Aktivitas Harian'));
      expect(find.text('0 kkal'), findsOneWidget);
      expect(find.text('0 mnt'), findsOneWidget);
      expect(find.text('0.00 km'), findsOneWidget);
      expect(find.text('0 sesi'), findsOneWidget);
      expect(
        find.text('Belum ada aktivitas tercatat hari ini.'),
        findsOneWidget,
      );

      await scrollDashboardTo(tester, find.text('Ringkasan Nutrisi Harian'));
      expect(find.text('Atur profil'), findsOneWidget);

      await scrollDashboardTo(tester, find.text('Aktivitas Terbaru'));
      expect(
        find.text(
          'Belum ada riwayat lari atau latihan. Mulai sesi pertama Anda!',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Profile creation, 5-tab navigation, food, workout, running, AI coach, and goal switching work end-to-end',
    (tester) async {
      final repo = FitAiRepository(database: InMemoryFitAiDatabase());

      await tester.pumpWidget(
        FitAiApp(repository: repo, nowProvider: fixedMorning),
      );
      await tester.pumpAndSettle();

      // 1. Create Profile via UI.
      await tester.tap(find.text('Buat Profil Sekarang'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('profile_name_field')),
        'Budi Santoso',
      );
      await tester.enterText(find.byKey(const Key('profile_age_field')), '29');
      await tester.enterText(
        find.byKey(const Key('profile_height_field')),
        '172',
      );
      await tester.enterText(
        find.byKey(const Key('profile_weight_field')),
        '74',
      );
      await tester.enterText(
        find.byKey(const Key('profile_target_weight_field')),
        '68',
      );

      await tester.ensureVisible(find.byKey(const Key('save_profile_button')));
      await tester.tap(find.byKey(const Key('save_profile_button')));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      expect(find.text('Budi Santoso'), findsOneWidget);
      expect(find.text('BS'), findsOneWidget);
      expect(find.text('Buat Profil Sekarang'), findsNothing);

      // 2. Add Food via Quick Action and verify Nutrisi tab & Dashboard update automatically.
      await scrollDashboardTo(tester, find.byKey(const Key('qa_add_food')));
      await tester.tap(find.byKey(const Key('qa_add_food')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('food_name_field')),
        'Nasi Ayam Bakar',
      );
      await tester.enterText(
        find.byKey(const Key('food_calories_field')),
        '520',
      );
      await tester.enterText(find.byKey(const Key('food_protein_field')), '38');
      await tester.enterText(find.byKey(const Key('food_carbs_field')), '55');
      await tester.enterText(find.byKey(const Key('food_fat_field')), '14');

      await tester.ensureVisible(find.byKey(const Key('save_food_button')));
      await tester.tap(find.byKey(const Key('save_food_button')));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      await scrollDashboardTo(tester, find.text('Nasi Ayam Bakar'));
      expect(find.text('Nasi Ayam Bakar'), findsOneWidget);
      expect(find.text('520 kkal'), findsOneWidget);

      // Also verify Nutrisi bottom nav tab displays the logged entry.
      final bottomNav = find.byKey(const Key('main_bottom_nav'));
      await tester.tap(
        find.descendant(of: bottomNav, matching: find.text('Nutrisi')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Nutrisi Harian'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Nasi Ayam Bakar'),
        250,
        scrollable: find
            .descendant(
              of: find.byType(NutritionScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.text('Nasi Ayam Bakar'), findsOneWidget);

      // Return to Beranda tab.
      await tester.tap(
        find.descendant(of: bottomNav, matching: find.text('Beranda')),
      );
      await tester.pumpAndSettle();

      // Scroll back up to Quick Actions.
      await scrollDashboardTo(
        tester,
        find.byKey(const Key('qa_start_workout')),
        delta: -300,
      );

      // 3. Complete Workout via Quick Action (switches to Latihan tab) and verify Dashboard updates.
      await tester.tap(find.byKey(const Key('qa_start_workout')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('workout_title_field')),
        'Latihan Kekuatan Atas',
      );
      await tester.enterText(
        find.byKey(const Key('workout_duration_field')),
        '40',
      );
      await tester.enterText(
        find.byKey(const Key('workout_calories_field')),
        '240',
      );
      await tester.ensureVisible(find.byKey(const Key('save_workout_button')));
      await tester.tap(find.byKey(const Key('save_workout_button')));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      await scrollDashboardTo(tester, find.text('Ringkasan Aktivitas Harian'));
      expect(find.text('240 kkal'), findsOneWidget);
      expect(find.text('40 mnt'), findsOneWidget);
      expect(find.text('1 sesi'), findsOneWidget);

      await scrollDashboardTo(tester, find.text('Latihan Kekuatan Atas'));
      expect(find.text('Latihan Kekuatan Atas'), findsOneWidget);

      // Scroll back up to Quick Actions.
      await scrollDashboardTo(
        tester,
        find.byKey(const Key('qa_start_running')),
        delta: -300,
      );

      // 4. Start Running via Quick Action (switches to Lari tab), use Catat Manual, and verify distance accumulates.
      await tester.tap(find.byKey(const Key('qa_start_running')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Catat Manual'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('run_title_field')),
        'Lari Santai',
      );
      await tester.enterText(
        find.byKey(const Key('run_distance_field')),
        '3.5',
      );
      await tester.enterText(find.byKey(const Key('run_duration_field')), '20');
      await tester.ensureVisible(find.byKey(const Key('save_run_button')));
      await tester.tap(find.byKey(const Key('save_run_button')));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      await scrollDashboardTo(tester, find.text('Ringkasan Aktivitas Harian'));
      expect(find.text('3.50 km'), findsOneWidget);
      expect(find.text('60 mnt'), findsOneWidget);

      await scrollDashboardTo(tester, find.text('Lari Santai'));
      expect(find.text('Lari Santai'), findsOneWidget);

      // 5. Change Fitness Goal from Dashboard Target Kebugaran card.
      await scrollDashboardTo(tester, find.text('Ubah Target'), delta: -200);
      await tester.tap(find.text('Ubah Target'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Penurunan Berat Badan'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Simpan Target'));
      await tester.tap(find.text('Simpan Target'));
      await tester.pumpAndSettle();

      expect(find.text('Ubah Target Kebugaran'), findsNothing);
      expect(find.text('Penurunan Berat Badan'), findsOneWidget);

      // 6. Verify Analytics screen reads the exact same logged data from Dashboard.
      await tester.tap(find.byKey(const Key('appbar_analytics_button')));
      await tester.pumpAndSettle();
      expect(find.text('Analitik Progres'), findsOneWidget);
      expect(find.text('3.50 km'), findsOneWidget);
      expect(find.text('1 sesi'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      // 7. Verify transparent energy calculation sheet distinguishes BMR and TDEE.
      await scrollDashboardTo(tester, find.text('Detail Metode'));
      await tester.tap(find.text('Detail Metode'));
      await tester.pumpAndSettle();

      expect(find.text('Transparansi Perhitungan Energi'), findsOneWidget);
      expect(find.text('Perbedaan BMR vs TDEE'), findsOneWidget);
      expect(
        find.text('Catatan Penting (Bukan Pengukuran Medis)'),
        findsOneWidget,
      );

      // Close bottom sheet and switch to AI Coach tab.
      Navigator.of(tester.element(find.text('Transparansi Perhitungan Energi')))
          .pop();
      await tester.pumpAndSettle();

      await scrollDashboardTo(
        tester,
        find.byKey(const Key('qa_ask_ai_coach')),
        delta: -350,
      );
      await tester.ensureVisible(find.byKey(const Key('qa_ask_ai_coach')));
      await tester.tap(find.byKey(const Key('qa_ask_ai_coach')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Jelaskan BMR & TDEE saya'));
      await tester.tap(find.text('Jelaskan BMR & TDEE saya'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Mifflin-St Jeor'), findsOneWidget);
    },
  );
}

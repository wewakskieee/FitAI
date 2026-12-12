import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:fitai/data/fitai_database.dart';
import 'package:fitai/data/fitai_repository.dart';
import 'package:fitai/models/activity_record.dart';
import 'package:fitai/models/ai_message.dart';
import 'package:fitai/models/fitness_goal.dart';
import 'package:fitai/models/food_entry.dart';
import 'package:fitai/models/user_profile.dart';
import 'package:fitai/providers/fitai_provider.dart';
import 'package:fitai/screens/ai_coach_screen.dart';
import 'package:fitai/services/ai_coach_service.dart';
import 'package:fitai/services/energy_calculator.dart';
import 'package:fitai/theme/fitai_theme.dart';
import 'package:fitai/widgets/design_system/fitai_components.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

class _FakeCoachClient implements AiCoachClient {
  _FakeCoachClient({this.failFirst = false});

  bool failFirst;
  int calls = 0;
  String? lastContextSummary;
  String _key = 'bwr_live_fake_session_key';

  @override
  bool get hasApiKey => _key.isNotEmpty;

  @override
  String get modelName => BangunWebCoachService.defaultModel;

  @override
  void setSessionApiKey(String? key) {
    _key = (key ?? '').trim();
  }

  @override
  Future<String> generateReply({
    required String userPrompt,
    required String contextSummary,
    required List<AiConversationMessage> recentHistory,
  }) async {
    calls++;
    lastContextSummary = contextSummary;
    await Future<void>.delayed(const Duration(milliseconds: 50));
    if (failFirst && calls == 1) {
      throw const AiCoachException(
        AiCoachErrorType.quotaExceeded,
        'Batas permintaan atau kuota BangunWeb AI Router terlampaui (HTTP 429).',
      );
    }
    return 'Rekomendasi BangunWeb ($modelName) untuk "$userPrompt".';
  }
}

void main() {
  group('UserCoachContextBuilder', () {
    test('builds bounded relevant summary with profile metrics and workout exercises without leaking personal name', () {
      const builder = UserCoachContextBuilder(maxContextChars: 2000);
      final now = DateTime(2026, 12, 12, 10, 0);
      final profile = UserProfile(
        name: 'Nama Rahasia Pribadi',
        age: 30,
        heightCm: 175,
        weightKg: 72,
        gender: Gender.male,
        fitnessGoal: FitnessGoal.weightLoss,
        activityLevel: ActivityLevel.moderatelyActive,
        targetWeightKg: 67,
        workoutPreferences: const [
          WorkoutPreference.running,
          WorkoutPreference.strength,
        ],
        updatedAt: now,
      );
      final estimate = const EnergyCalculator().calculate(profile);

      final summary = builder.buildSummary(
        profile: profile,
        estimate: estimate,
        runningSessions: [
          RunningSession(
            id: 'r1',
            title: 'Lari Pagi',
            distanceKm: 5.0,
            durationMinutes: 30,
            caloriesBurned: 340,
            startedAt: now,
          ),
        ],
        workoutSessions: [
          WorkoutSession(
            id: 'w1',
            workoutName: 'Latihan Dada & Bahu',
            category: WorkoutPreference.strength,
            startedAt: now.subtract(const Duration(days: 10)),
            durationMinutes: 45,
            caloriesBurned: 260,
            exerciseDetails: const [
              WorkoutExercise(
                id: 'ex1',
                sessionId: 'w1',
                exerciseName: 'Bench Press',
                sets: 3,
                reps: 10,
                weightKg: 40,
              ),
            ],
          ),
        ],
        todayNutrition: const DailyNutritionSummary(
          totalCaloriesIn: 1400,
          totalProteinGrams: 95,
          totalCarbsGrams: 150,
          totalFatGrams: 40,
          entryCount: 3,
        ),
        todayActivity: const DailyActivitySummary(
          totalCaloriesBurned: 340,
          totalDurationMinutes: 30,
          totalRunningDistanceKm: 5.0,
          workoutSessionCount: 0,
          runningSessionCount: 1,
        ),
        now: now,
      );

      expect(summary.length, lessThanOrEqualTo(2000));
      final decoded = jsonDecode(summary) as Map<String, dynamic>;
      final profileSummary = decoded['profile_summary'] as Map<String, dynamic>;
      expect(profileSummary['age_years'], 30);
      expect(profileSummary['height_cm'], 175.0);
      expect(profileSummary['current_weight_kg'], 72.0);
      expect(profileSummary['target_weight_kg'], 67.0);
      expect(profileSummary['fitness_goal'], 'Penurunan Berat Badan');

      final latestWorkouts = decoded['latest_workouts'] as List<dynamic>;
      expect(latestWorkouts, hasLength(1));
      expect((latestWorkouts.first as Map)['title'], 'Latihan Dada & Bahu');
      expect(summary, contains('Bench Press'));
      expect(summary, isNot(contains('Nama Rahasia Pribadi')));
    });
  });

  group('BangunWebCoachService', () {
    test('embeds context into system message, avoids consecutive user roles, uses UTF-8, and parses choices[0].message.content', () async {
      late http.Request capturedRequest;
      final mockHttp = MockClient((request) async {
        capturedRequest = request;
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'id': 'chatcmpl-123',
              'model': 'bw-swift',
              'choices': [
                {
                  'index': 0,
                  'message': {
                    'role': 'assistant',
                    'content': 'Mulai dengan latihan beban ringan 3× seminggu.',
                  },
                },
              ],
            }),
          ),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final service = BangunWebCoachService(
        httpClient: mockHttp,
        initialApiKey: 'bwr_test_secret_token',
        maxHistoryMessages: 4,
      );

      expect(service.timeout.inSeconds, greaterThanOrEqualTo(90));

      final reply = await service.generateReply(
        userPrompt: 'Buatkan rekomendasi latihan untuk pemula.',
        contextSummary: '{"fitness_goal":"Kebugaran Umum"}',
        recentHistory: [
          AiConversationMessage(
            id: '0',
            role: AiMessageRole.assistant,
            message: 'Pesan pembuka lama tanpa user',
            createdAt: DateTime(2026, 12, 12, 7, 50),
          ),
          AiConversationMessage(
            id: '1',
            role: AiMessageRole.user,
            message: 'Pesan lama 1',
            createdAt: DateTime(2026, 12, 12, 8),
          ),
          AiConversationMessage(
            id: '2',
            role: AiMessageRole.assistant,
            message: 'Jawaban lama 1',
            createdAt: DateTime(2026, 12, 12, 8, 1),
          ),
          AiConversationMessage(
            id: '3',
            role: AiMessageRole.user,
            message: 'Pertanyaan gagal yang belum dijawab',
            createdAt: DateTime(2026, 12, 12, 8, 2),
          ),
        ],
      );

      expect(reply, 'Mulai dengan latihan beban ringan 3× seminggu.');
      expect(capturedRequest.method, 'POST');
      expect(
        capturedRequest.url.toString(),
        'https://router.bangunweb.com/v1/chat/completions',
      );
      expect(
        capturedRequest.headers['Authorization'],
        'Bearer bwr_test_secret_token',
      );
      expect(
        capturedRequest.headers['Content-Type'],
        startsWith('application/json'),
      );

      final body = jsonDecode(capturedRequest.body) as Map<String, dynamic>;
      expect(body['model'], 'bw-swift');
      expect((body['max_tokens'] as num).toInt(), greaterThanOrEqualTo(2048));

      final messages = body['messages'] as List<dynamic>;
      // system (with context) + user(1) + assistant(1) + current user = 4 messages (no consecutive user roles).
      expect(messages, hasLength(4));
      expect((messages[0] as Map)['role'], 'system');
      expect(
        (messages[0] as Map)['content'] as String,
        allOf(
          contains('FitAI Personal Fitness Coach'),
          contains('Kebugaran Umum'),
        ),
      );
      expect((messages[1] as Map)['role'], 'user');
      expect((messages[2] as Map)['role'], 'assistant');
      expect((messages[3] as Map)['role'], 'user');
      expect(
        (messages[3] as Map)['content'],
        'Buatkan rekomendasi latihan untuk pemula.',
      );
    });

    test('falls back cleanly to reasoning_content or SSE stream payloads if content is empty or streamed', () async {
      final reasoningService = BangunWebCoachService(
        httpClient: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'choices': [
                {
                  'message': {
                    'role': 'assistant',
                    'content': '',
                    'reasoning_content':
                        'Analisis: latihan dada Anda sudah konsisten.',
                  },
                },
              ],
            }),
            200,
          ),
        ),
        initialApiKey: 'bwr_test_key',
      );

      final reasoningReply = await reasoningService.generateReply(
        userPrompt: 'Evaluasi latihan',
        contextSummary: '{}',
        recentHistory: const [],
      );
      expect(reasoningReply, 'Analisis: latihan dada Anda sudah konsisten.');

      final sseService = BangunWebCoachService(
        httpClient: MockClient(
          (_) async => http.Response(
            'data: {"choices":[{"delta":{"content":"Halo "}}]}\n\n'
            'data: {"choices":[{"delta":{"content":"FitAI!"}}]}\n\n'
            'data: [DONE]\n',
            200,
          ),
        ),
        initialApiKey: 'bwr_test_key',
      );

      final sseReply = await sseService.generateReply(
        userPrompt: 'Halo',
        contextSummary: '{}',
        recentHistory: const [],
      );
      expect(sseReply, 'Halo FitAI!');
    });

    test('handles missing key, invalid key, quota/402, timeout, malformed JSON, and network failure without exposing API key', () async {
      const secretKey = 'bwr_live_never_leak_this_key';

      final noKeyService = BangunWebCoachService(
        httpClient: MockClient((_) async => http.Response('{}', 200)),
        initialApiKey: '',
      );
      await expectLater(
        () => noKeyService.generateReply(
          userPrompt: 'Halo',
          contextSummary: '{}',
          recentHistory: const [],
        ),
        throwsA(
          isA<AiCoachException>().having(
            (e) => e.type,
            'type',
            AiCoachErrorType.missingApiKey,
          ),
        ),
      );

      final invalidKeyService = BangunWebCoachService(
        httpClient: MockClient(
          (_) async => http.Response('{"error":"Unauthorized"}', 401),
        ),
        initialApiKey: secretKey,
      );
      await expectLater(
        () => invalidKeyService.generateReply(
          userPrompt: 'Halo',
          contextSummary: '{}',
          recentHistory: const [],
        ),
        throwsA(
          isA<AiCoachException>()
              .having((e) => e.type, 'type', AiCoachErrorType.invalidApiKey)
              .having((e) => e.message, 'message', isNot(contains(secretKey))),
        ),
      );

      final quotaService = BangunWebCoachService(
        httpClient: MockClient((_) async => http.Response('{}', 429)),
        initialApiKey: secretKey,
      );
      await expectLater(
        () => quotaService.generateReply(
          userPrompt: 'Halo',
          contextSummary: '{}',
          recentHistory: const [],
        ),
        throwsA(
          isA<AiCoachException>().having(
            (e) => e.type,
            'type',
            AiCoachErrorType.quotaExceeded,
          ),
        ),
      );

      final creditService = BangunWebCoachService(
        httpClient: MockClient((_) async => http.Response('{}', 402)),
        initialApiKey: secretKey,
      );
      await expectLater(
        () => creditService.generateReply(
          userPrompt: 'Halo',
          contextSummary: '{}',
          recentHistory: const [],
        ),
        throwsA(
          isA<AiCoachException>().having(
            (e) => e.type,
            'type',
            AiCoachErrorType.quotaExceeded,
          ),
        ),
      );

      final invalidJsonService = BangunWebCoachService(
        httpClient: MockClient(
          (_) async => http.Response('<html>error</html>', 200),
        ),
        initialApiKey: secretKey,
      );
      await expectLater(
        () => invalidJsonService.generateReply(
          userPrompt: 'Halo',
          contextSummary: '{}',
          recentHistory: const [],
        ),
        throwsA(
          isA<AiCoachException>().having(
            (e) => e.type,
            'type',
            AiCoachErrorType.serverError,
          ),
        ),
      );

      final serverErrorWithSecret = BangunWebCoachService(
        httpClient: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'error': {'message': 'Invalid request with Bearer $secretKey'},
            }),
            400,
          ),
        ),
        initialApiKey: secretKey,
      );
      await expectLater(
        () => serverErrorWithSecret.generateReply(
          userPrompt: 'Halo',
          contextSummary: '{}',
          recentHistory: const [],
        ),
        throwsA(
          isA<AiCoachException>()
              .having((e) => e.type, 'type', AiCoachErrorType.serverError)
              .having((e) => e.message, 'message', isNot(contains(secretKey))),
        ),
      );

      final timeoutService = BangunWebCoachService(
        httpClient: MockClient((_) => throw TimeoutException('timeout')),
        initialApiKey: secretKey,
      );
      await expectLater(
        () => timeoutService.generateReply(
          userPrompt: 'Halo',
          contextSummary: '{}',
          recentHistory: const [],
        ),
        throwsA(
          isA<AiCoachException>().having(
            (e) => e.type,
            'type',
            AiCoachErrorType.timeout,
          ),
        ),
      );

      final offlineService = BangunWebCoachService(
        httpClient: MockClient(
          (_) => throw const SocketException('No internet'),
        ),
        initialApiKey: secretKey,
      );
      await expectLater(
        () => offlineService.generateReply(
          userPrompt: 'Halo',
          contextSummary: '{}',
          recentHistory: const [],
        ),
        throwsA(
          isA<AiCoachException>().having(
            (e) => e.type,
            'type',
            AiCoachErrorType.networkFailure,
          ),
        ),
      );
    });
  });

  testWidgets(
    'AiCoachScreen displays loading, error + retry, persists history, and hides API key in UI',
    (tester) async {
      final repo = FitAiRepository(database: InMemoryFitAiDatabase());
      final provider = FitAiProvider(
        repository: repo,
        nowProvider: () => DateTime(2026, 12, 12, 11, 0),
      );
      await provider.load();
      await provider.saveProfile(
        UserProfile(
          name: 'Tester FitAI',
          age: 26,
          heightCm: 170,
          weightKg: 68,
          gender: Gender.male,
          fitnessGoal: FitnessGoal.muscleGain,
          activityLevel: ActivityLevel.moderatelyActive,
          targetWeightKg: 72,
          workoutPreferences: const [WorkoutPreference.strength],
          updatedAt: DateTime(2026, 12, 12, 11, 0),
        ),
      );
      await provider.addWorkoutSession(
        title: 'Push Day Pemula',
        category: WorkoutPreference.strength,
        durationMinutes: 40,
        caloriesBurned: 230,
        totalSets: 6,
        exerciseDetails: const [
          WorkoutExercise(
            id: 'ex_push_1',
            sessionId: 'temp',
            exerciseName: 'Incline Push Up',
            sets: 3,
            reps: 12,
            weightKg: 0,
          ),
        ],
      );

      final fakeClient = _FakeCoachClient(failFirst: true);

      await tester.pumpWidget(
        FitAiScope(
          provider: provider,
          child: MaterialApp(
            theme: FitAiTheme.darkTheme,
            home: AiCoachScreen(coachClient: fakeClient),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('bw-swift'), findsOneWidget);
      expect(find.textContaining('Profil siap, 1 latihan'), findsOneWidget);
      expect(find.text('Analisis latihan saya'), findsOneWidget);

      // Update session API key via UI dialog and verify key is never shown in widget tree.
      await tester.tap(find.byKey(const Key('ai_config_button')));
      await tester.pumpAndSettle();

      const secretInput = 'bwr_live_secret_999';
      await tester.enterText(
        find.byKey(const Key('bangunweb_api_key_field')),
        secretInput,
      );
      await tester.tap(find.byKey(const Key('apply_api_key_button')));
      await tester.pumpAndSettle();
      expect(find.textContaining(secretInput), findsNothing);

      // Trigger request -> shows LoadingState -> error -> Retry succeeds.
      await tester.tap(find.text('Analisis latihan saya'));
      await tester.pump();
      expect(find.byType(LoadingState), findsOneWidget);

      await tester.pumpAndSettle();
      expect(find.text('Gagal Memperoleh Respons AI'), findsOneWidget);
      expect(find.text('Coba Lagi'), findsOneWidget);

      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();

      expect(find.text('Gagal Memperoleh Respons AI'), findsNothing);
      expect(
        find.textContaining('Rekomendasi BangunWeb (bw-swift)'),
        findsOneWidget,
      );
      expect(provider.aiMessages, hasLength(2));
      expect(fakeClient.calls, 2);
      expect(
        fakeClient.lastContextSummary,
        contains(FitnessGoal.muscleGain.label),
      );
      expect(fakeClient.lastContextSummary, contains('Push Day Pemula'));
      expect(fakeClient.lastContextSummary, contains('Incline Push Up'));
    },
  );
}

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/activity_record.dart';
import '../models/ai_message.dart';
import '../models/energy_estimate.dart';
import '../models/food_entry.dart';
import '../models/user_profile.dart';
import '../services/date_formatter.dart';
import '../services/workout_analytics_service.dart';

/// Error categories handled explicitly by [BangunWebCoachService].
enum AiCoachErrorType {
  missingApiKey,
  invalidApiKey,
  quotaExceeded,
  timeout,
  networkFailure,
  serverError,
}

/// Typed exception surfaced to the AI Coach UI with safe Indonesian messages.
class AiCoachException implements Exception {
  const AiCoachException(this.type, this.message);

  final AiCoachErrorType type;
  final String message;

  @override
  String toString() => message;
}

/// Builds a compact, privacy-scoped context summary for AI requests.
class UserCoachContextBuilder {
  const UserCoachContextBuilder({
    this.maxContextChars = 3500,
    this.workoutAnalytics = const WorkoutAnalyticsService(),
  });

  final int maxContextChars;
  final WorkoutAnalyticsService workoutAnalytics;

  /// Collects only relevant fitness summaries (no personal name or full DB dump).
  String buildSummary({
    required UserProfile? profile,
    required EnergyCalculationResult? estimate,
    required List<RunningSession> runningSessions,
    required List<WorkoutSession> workoutSessions,
    required DailyNutritionSummary todayNutrition,
    required DailyActivitySummary todayActivity,
    required DateTime now,
  }) {
    final sortedRuns = [...runningSessions]
      ..sort((a, b) => b.startTime.compareTo(a.startTime));
    final sortedWorkouts = [...workoutSessions]
      ..sort((a, b) => b.startTime.compareTo(a.startTime));

    final sevenDaysAgo = now.subtract(const Duration(days: 7));
    final recentRuns7d = sortedRuns
        .where((r) => !r.startTime.isBefore(sevenDaysAgo))
        .toList();
    final recentWorkouts7d = sortedWorkouts
        .where((w) => !w.startTime.isBefore(sevenDaysAgo))
        .toList();

    final runKm7d = recentRuns7d.fold<double>(
      0.0,
      (sum, r) => sum + r.distanceKm,
    );
    final runSecs7d = recentRuns7d.fold<int>(
      0,
      (sum, r) => sum + r.durationSeconds,
    );
    final avgPace7d = runKm7d > 0 && runSecs7d > 0
        ? (runSecs7d / 60.0) / runKm7d
        : null;

    final workoutStats7d = workoutAnalytics.summarize(
      recentWorkouts7d,
      now: now,
    );

    final activeDayKeys = <String>{};
    for (final r in recentRuns7d) {
      activeDayKeys.add(
        '${r.startTime.year}-${r.startTime.month}-${r.startTime.day}',
      );
    }
    for (final w in recentWorkouts7d) {
      activeDayKeys.add(
        '${w.startTime.year}-${w.startTime.month}-${w.startTime.day}',
      );
    }

    List<Map<String, dynamic>> buildWorkoutSummaries({
      required int limit,
      required bool includeExercises,
    }) {
      return sortedWorkouts.take(limit).map((w) {
        return <String, dynamic>{
          'date': DateFormatter.formatFullDate(w.startTime),
          'title': w.workoutName,
          'category': w.category.label,
          'min': w.durationMinutes,
          'calories_burned_kcal': w.caloriesBurned,
          'sets': w.totalSets,
          'volume_kg': w.totalVolume.round(),
          if (includeExercises)
            'exercises': w.exerciseDetails.isNotEmpty
                ? w.exerciseDetails
                      .take(6)
                      .map(
                        (ex) => {
                          'name': ex.exerciseName,
                          'sets': ex.sets,
                          'reps': ex.reps,
                          'weight_kg': ex.weightKg,
                        },
                      )
                      .toList()
                : w.exercises.take(6).toList(),
        };
      }).toList();
    }

    List<Map<String, dynamic>> buildRunSummaries(int limit) {
      return sortedRuns.take(limit).map((r) {
        return <String, dynamic>{
          'date': DateFormatter.formatFullDate(r.startTime),
          'title': r.title,
          'km': double.parse(r.distanceKm.toStringAsFixed(2)),
          'min': r.durationMinutes,
          'calories_burned_kcal': r.caloriesBurned,
        };
      }).toList();
    }

    Map<String, dynamic> buildPayload({
      required int workoutLimit,
      required int runLimit,
      required bool includeExercises,
    }) {
      return <String, dynamic>{
        'date': DateFormatter.formatFullDate(now),
        'profile_summary': profile == null
            ? 'not_configured'
            : {
                'configured': true,
                'age_years': profile.age,
                'height_cm': profile.heightCm,
                'gender': profile.gender.label,
                'current_weight_kg': profile.currentWeight,
                'target_weight_kg': profile.targetWeight,
                'fitness_goal': profile.fitnessGoal.label,
                'activity_level': profile.activityLevel.label,
                'workout_preferences': profile.workoutPreferences
                    .map((p) => p.label)
                    .toList(),
              },
        if (estimate != null)
          'estimated_daily_targets_math': {
            'bmr_kcal_estimate': estimate.bmrKcal,
            'tdee_kcal_estimate': estimate.tdeeKcal,
            'target_intake_kcal_estimate': estimate.targetCaloriesKcal,
            'protein_target_g': estimate.proteinTargetGrams,
            'carbs_target_g': estimate.carbsTargetGrams,
            'fat_target_g': estimate.fatTargetGrams,
          },
        'today_measured_activity': {
          'calories_burned_logged_kcal': todayActivity.totalCaloriesBurned,
          'duration_minutes': todayActivity.totalDurationMinutes,
          'running_distance_km': double.parse(
            todayActivity.totalRunningDistanceKm.toStringAsFixed(2),
          ),
          'workout_sessions': todayActivity.workoutSessionCount,
        },
        'today_logged_nutrition': {
          'calories_in_kcal': todayNutrition.totalCaloriesIn,
          'protein_g': double.parse(
            todayNutrition.totalProteinGrams.toStringAsFixed(1),
          ),
          'carbs_g': double.parse(
            todayNutrition.totalCarbsGrams.toStringAsFixed(1),
          ),
          'fat_g': double.parse(
            todayNutrition.totalFatGrams.toStringAsFixed(1),
          ),
          'entries_count': todayNutrition.entryCount,
        },
        'all_time_totals': {
          'running_sessions': sortedRuns.length,
          'workout_sessions': sortedWorkouts.length,
        },
        'weekly_trends_7d': {
          'active_days': activeDayKeys.length,
          'running_sessions': recentRuns7d.length,
          'running_distance_km': double.parse(runKm7d.toStringAsFixed(2)),
          'running_avg_pace_min_km': avgPace7d == null
              ? null
              : double.parse(avgPace7d.toStringAsFixed(2)),
          'workout_sessions': workoutStats7d.totalSessions,
          'workout_total_sets': workoutStats7d.totalSets,
          'workout_total_volume_kg': workoutStats7d.totalVolumeKg.round(),
        },
        'latest_runs': buildRunSummaries(runLimit),
        'latest_workouts': buildWorkoutSummaries(
          limit: workoutLimit,
          includeExercises: includeExercises,
        ),
      };
    }

    final candidates = <String>[
      jsonEncode(
        buildPayload(workoutLimit: 5, runLimit: 5, includeExercises: true),
      ),
      jsonEncode(
        buildPayload(workoutLimit: 3, runLimit: 3, includeExercises: true),
      ),
      jsonEncode(
        buildPayload(workoutLimit: 2, runLimit: 2, includeExercises: false),
      ),
      jsonEncode(
        buildPayload(workoutLimit: 1, runLimit: 1, includeExercises: false),
      ),
    ];

    for (final candidate in candidates) {
      if (candidate.length <= maxContextChars) {
        return candidate;
      }
    }
    return candidates.last.substring(0, maxContextChars);
  }
}

/// Abstract AI Coach client interface for BangunWeb AI Router & test mocks.
abstract class AiCoachClient {
  bool get hasApiKey;
  String get modelName;
  void setSessionApiKey(String? key);
  Future<String> generateReply({
    required String userPrompt,
    required String contextSummary,
    required List<AiConversationMessage> recentHistory,
  });
}

/// BangunWeb AI Router client (`OpenAI-compatible` `/v1/chat/completions`, model `bw-swift`).
class BangunWebCoachService implements AiCoachClient {
  BangunWebCoachService({
    http.Client? httpClient,
    String? initialApiKey,
    this.baseUrl = defaultBaseUrl,
    this.modelName = defaultModel,
    this.timeout = const Duration(seconds: 120),
    this.maxHistoryMessages = 6,
  }) : _httpClient = httpClient ?? http.Client(),
       _sessionApiKey = initialApiKey?.trim().isNotEmpty == true
           ? initialApiKey!.trim()
           : _compileTimeApiKey;

  static const String defaultBaseUrl = 'https://router.bangunweb.com/v1';
  static const String chatCompletionsPath = '/chat/completions';
  static const String defaultModel = 'bw-swift';
  static const String _compileTimeApiKey = String.fromEnvironment(
    'BANGUNWEB_API_KEY',
  );

  /// Strict evidence-informed, non-medical system instruction for FitAI Personal Coach.
  static const String systemInstruction =
      'Kamu adalah FitAI Personal Fitness Coach, asisten kebugaran berbasis bukti. '
      'Berikan panduan kebugaran umum yang jelas, praktis, dan personal berdasarkan ringkasan data aktivitas pengguna. '
      'Jangan pernah mengarang statistik pengguna. Bedakan data aktual yang tercatat dari angka estimasi. '
      'Jangan mendiagnosis penyakit atau menggantikan tenaga medis profesional. '
      'Hindari saran penurunan berat badan ekstrem, diet berbahaya, atau instruksi latihan yang tidak aman. '
      'Jika pengguna melaporkan cedera, gejala serius, atau kondisi medis, sarankan evaluasi oleh tenaga kesehatan profesional. '
      'Jawab dalam Bahasa Indonesia secara suportif, realistis, dan ringkas.';

  final http.Client _httpClient;
  final String baseUrl;
  @override
  final String modelName;
  final Duration timeout;
  final int maxHistoryMessages;
  String _sessionApiKey;

  @override
  bool get hasApiKey => _sessionApiKey.trim().isNotEmpty;

  @override
  void setSessionApiKey(String? key) {
    _sessionApiKey = (key ?? '').trim();
  }

  Uri _buildEndpoint() {
    final normalizedBase = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    return Uri.parse('$normalizedBase$chatCompletionsPath');
  }

  List<Map<String, String>> _buildMessages({
    required String userPrompt,
    required String contextSummary,
    required List<AiConversationMessage> recentHistory,
  }) {
    final trimmedContext = contextSummary.trim();
    final systemContent = trimmedContext.isEmpty
        ? systemInstruction
        : '$systemInstruction\n\n'
              'RINGKASAN DATA PENGGUNA TERKINI (JSON, sumber kebenaran utama aplikasi):\n'
              'Selalu gunakan data profil, target, nutrisi, lari, dan latihan pada JSON ini saat menjawab. '
              'Jika ada pesan lama di riwayat chat yang menyebut data belum tersedia, abaikan klaim lama tersebut.\n'
              '$trimmedContext';

    final sliced = recentHistory.length > maxHistoryMessages
        ? recentHistory.sublist(recentHistory.length - maxHistoryMessages)
        : recentHistory;

    // Normalize history so roles alternate cleanly (`user`, `assistant`, ...)
    // without leading `assistant` turns or trailing unanswered `user` turns.
    final normalized = <Map<String, String>>[];
    for (final msg in sliced) {
      final text = msg.message.trim();
      if (text.isEmpty) continue;
      final role = msg.role == AiMessageRole.user ? 'user' : 'assistant';
      if (normalized.isEmpty && role == 'assistant') {
        continue;
      }
      if (normalized.isNotEmpty && normalized.last['role'] == role) {
        normalized.last['content'] = '${normalized.last['content']}\n$text';
      } else {
        normalized.add({'role': role, 'content': text});
      }
    }
    while (normalized.isNotEmpty && normalized.last['role'] == 'user') {
      normalized.removeLast();
    }

    return <Map<String, String>>[
      {'role': 'system', 'content': systemContent},
      ...normalized,
      {'role': 'user', 'content': userPrompt.trim()},
    ];
  }

  @override
  Future<String> generateReply({
    required String userPrompt,
    required String contextSummary,
    required List<AiConversationMessage> recentHistory,
  }) async {
    final apiKey = _sessionApiKey.trim();
    if (apiKey.isEmpty) {
      throw const AiCoachException(
        AiCoachErrorType.missingApiKey,
        'API Key BangunWeb belum dikonfigurasi. Jalankan dengan --dart-define=BANGUNWEB_API_KEY=... atau masukkan key sementara melalui ikon kunci di kanan atas.',
      );
    }

    final messages = _buildMessages(
      userPrompt: userPrompt,
      contextSummary: contextSummary,
      recentHistory: recentHistory,
    );

    final requestBody = jsonEncode({
      'model': modelName,
      'messages': messages,
      'temperature': 0.5,
      'max_tokens': 2048,
    });

    try {
      final response = await _httpClient
          .post(
            _buildEndpoint(),
            headers: {
              'Authorization': 'Bearer $apiKey',
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: requestBody,
          )
          .timeout(timeout);

      final responseBody = utf8.decode(
        response.bodyBytes,
        allowMalformed: true,
      );

      if (response.statusCode == 200) {
        final upstreamError = _extractApiErrorMessage(responseBody, apiKey);
        if (upstreamError != null) {
          throw AiCoachException(
            AiCoachErrorType.serverError,
            'BangunWeb AI Router melaporkan kendala: $upstreamError',
          );
        }

        final reply = _extractReplyText(responseBody);
        if (reply != null && reply.isNotEmpty) {
          return reply;
        }
        throw const AiCoachException(
          AiCoachErrorType.serverError,
          'Respons BangunWeb AI Router tidak berisi teks jawaban. Silakan coba lagi.',
        );
      }

      if (response.statusCode == 401 || response.statusCode == 403) {
        throw const AiCoachException(
          AiCoachErrorType.invalidApiKey,
          'API Key BangunWeb tidak valid atau tidak memiliki izin akses.',
        );
      }

      if (response.statusCode == 402) {
        throw const AiCoachException(
          AiCoachErrorType.quotaExceeded,
          'Saldo atau kuota token BangunWeb AI Router tidak mencukupi (HTTP 402).',
        );
      }

      if (response.statusCode == 429) {
        throw const AiCoachException(
          AiCoachErrorType.quotaExceeded,
          'Batas permintaan atau kuota BangunWeb AI Router terlampaui (HTTP 429). Silakan tunggu beberapa saat.',
        );
      }

      final detail = _extractApiErrorMessage(responseBody, apiKey);
      throw AiCoachException(
        AiCoachErrorType.serverError,
        detail == null
            ? 'Layanan BangunWeb AI Router mengembalikan status HTTP ${response.statusCode}. Silakan coba lagi.'
            : 'BangunWeb AI Router (HTTP ${response.statusCode}): $detail',
      );
    } on AiCoachException {
      rethrow;
    } on TimeoutException {
      throw const AiCoachException(
        AiCoachErrorType.timeout,
        'Permintaan ke BangunWeb AI Router melebihi batas waktu (timeout). Periksa koneksi internet Anda.',
      );
    } on SocketException {
      throw const AiCoachException(
        AiCoachErrorType.networkFailure,
        'Tidak ada koneksi internet saat menghubungi BangunWeb AI Router.',
      );
    } on http.ClientException {
      throw const AiCoachException(
        AiCoachErrorType.networkFailure,
        'Gagal terhubung ke BangunWeb AI Router. Periksa jaringan Anda.',
      );
    } on FormatException {
      throw const AiCoachException(
        AiCoachErrorType.serverError,
        'Format respons BangunWeb AI Router tidak valid (gagal membaca JSON).',
      );
    } catch (_) {
      throw const AiCoachException(
        AiCoachErrorType.serverError,
        'Terjadi kesalahan saat memproses respons BangunWeb AI Router.',
      );
    }
  }

  String _sanitizeSensitiveText(String raw, String apiKey) {
    var sanitized = raw.replaceAll(
      RegExp(r'Bearer\s+\S+', caseSensitive: false),
      'Bearer [REDACTED]',
    );
    if (apiKey.isNotEmpty) {
      sanitized = sanitized.replaceAll(apiKey, '[REDACTED]');
    }
    sanitized = sanitized.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (sanitized.length > 180) {
      return '${sanitized.substring(0, 177)}...';
    }
    return sanitized;
  }

  String? _extractApiErrorMessage(String responseBody, String apiKey) {
    try {
      final decoded = jsonDecode(responseBody);
      if (decoded is! Map<String, dynamic>) return null;
      final error = decoded['error'];
      if (error is String && error.trim().isNotEmpty) {
        return _sanitizeSensitiveText(error, apiKey);
      }
      if (error is Map<String, dynamic>) {
        final message = error['message'];
        if (message is String && message.trim().isNotEmpty) {
          return _sanitizeSensitiveText(message, apiKey);
        }
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  String? _extractContentFromValue(dynamic content) {
    if (content is String) {
      final trimmed = content.trim();
      return trimmed.isEmpty ? null : trimmed;
    }
    if (content is List) {
      final buffer = StringBuffer();
      for (final part in content) {
        if (part is String && part.trim().isNotEmpty) {
          buffer.writeln(part.trim());
        } else if (part is Map<String, dynamic>) {
          final text = part['text'] ?? part['content'];
          if (text is String && text.trim().isNotEmpty) {
            buffer.writeln(text.trim());
          }
        }
      }
      final joined = buffer.toString().trim();
      return joined.isEmpty ? null : joined;
    }
    return null;
  }

  String? _extractReplyText(String responseBody) {
    final trimmedBody = responseBody.trim();
    if (trimmedBody.isEmpty) return null;

    if (trimmedBody.startsWith('data:')) {
      return _extractFromSse(trimmedBody);
    }

    final decoded = jsonDecode(trimmedBody);
    if (decoded is! Map<String, dynamic>) return null;
    final choices = decoded['choices'];
    if (choices is! List || choices.isEmpty) return null;

    final firstChoice = choices.first;
    if (firstChoice is! Map<String, dynamic>) return null;

    final message = firstChoice['message'];
    if (message is Map<String, dynamic>) {
      final content = _extractContentFromValue(message['content']);
      if (content != null) return content;

      final reasoning = _extractContentFromValue(message['reasoning_content']);
      if (reasoning != null) return reasoning;
    }

    final legacyText = firstChoice['text'];
    if (legacyText is String && legacyText.trim().isNotEmpty) {
      return legacyText.trim();
    }
    return null;
  }

  String? _extractFromSse(String sseBody) {
    final contentBuffer = StringBuffer();
    final reasoningBuffer = StringBuffer();

    for (final rawLine in sseBody.split('\n')) {
      final line = rawLine.trim();
      if (!line.startsWith('data:')) continue;
      final data = line.substring(5).trim();
      if (data.isEmpty || data == '[DONE]') continue;

      final decoded = jsonDecode(data);
      if (decoded is! Map<String, dynamic>) continue;
      final choices = decoded['choices'];
      if (choices is! List || choices.isEmpty) continue;
      final first = choices.first;
      if (first is! Map<String, dynamic>) continue;

      final delta = first['delta'];
      if (delta is Map<String, dynamic>) {
        if (delta['content'] is String) {
          contentBuffer.write(delta['content']);
        }
        if (delta['reasoning_content'] is String) {
          reasoningBuffer.write(delta['reasoning_content']);
        }
      }

      final message = first['message'];
      if (message is Map<String, dynamic>) {
        final msgText = _extractContentFromValue(message['content']);
        if (msgText != null) contentBuffer.write(msgText);
      }
    }

    final content = contentBuffer.toString().trim();
    if (content.isNotEmpty) return content;
    final reasoning = reasoningBuffer.toString().trim();
    return reasoning.isEmpty ? null : reasoning;
  }
}

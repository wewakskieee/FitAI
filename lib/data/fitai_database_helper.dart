import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart' as sqflite;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../models/activity_record.dart';
import '../models/ai_message.dart';
import '../models/fitness_goal_record.dart';
import '../models/food_entry.dart';
import '../models/user_profile.dart';
import 'database_exception.dart';
import 'fitai_database.dart';

/// SQLite database helper managing schema creation, migrations, relations, and transactions.
class FitAiDatabaseHelper implements FitAiDatabase {
  FitAiDatabaseHelper({
    String? dbPath,
    sqflite.DatabaseFactory? databaseFactory,
  }) : _customDbPath = dbPath,
       _customFactory = databaseFactory;

  static const int currentVersion = 2;
  static const String defaultDbFileName = 'fitai.db';

  final String? _customDbPath;
  final sqflite.DatabaseFactory? _customFactory;
  sqflite.Database? _database;

  static bool _ffiInitialized = false;

  sqflite.DatabaseFactory _resolveFactory() {
    if (_customFactory != null) return _customFactory;
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      if (!_ffiInitialized) {
        sqfliteFfiInit();
        _ffiInitialized = true;
      }
      return databaseFactoryFfi;
    }
    return sqflite.databaseFactory;
  }

  Future<String> _resolvePath(sqflite.DatabaseFactory factory) async {
    if (_customDbPath != null) return _customDbPath;
    final dir = await factory.getDatabasesPath();
    return p.join(dir, defaultDbFileName);
  }

  Future<sqflite.Database> get database async {
    if (_database != null && _database!.isOpen) {
      return _database!;
    }
    try {
      final factory = _resolveFactory();
      final dbPath = await _resolvePath(factory);
      _database = await factory.openDatabase(
        dbPath,
        options: sqflite.OpenDatabaseOptions(
          version: currentVersion,
          onConfigure: (db) async {
            await db.execute('PRAGMA foreign_keys = ON');
          },
          onCreate: (db, version) async {
            await createV1Schema(db);
            if (version >= 2) {
              await migrateV1ToV2(db);
            }
          },
          onUpgrade: (db, oldVersion, newVersion) async {
            if (oldVersion < 2 && newVersion >= 2) {
              await migrateV1ToV2(db);
            }
          },
        ),
      );
      return _database!;
    } catch (error) {
      throw FitAiDatabaseException(
        'Gagal membuka database lokal FitAI.',
        error,
      );
    }
  }

  /// Initial v1 relational schema.
  static Future<void> createV1Schema(sqflite.Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS users (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        age INTEGER NOT NULL,
        height REAL NOT NULL,
        current_weight REAL NOT NULL,
        target_weight REAL NOT NULL,
        gender TEXT NOT NULL,
        fitness_goal TEXT NOT NULL,
        activity_level TEXT NOT NULL,
        workout_preferences TEXT NOT NULL,
        avatar_color_index INTEGER NOT NULL DEFAULT 0,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS running_sessions (
        id TEXT PRIMARY KEY,
        user_id TEXT,
        title TEXT NOT NULL,
        start_time TEXT NOT NULL,
        end_time TEXT NOT NULL,
        duration_seconds INTEGER NOT NULL,
        distance_meters REAL NOT NULL,
        average_pace REAL,
        calories_burned INTEGER NOT NULL,
        route_data TEXT NOT NULL,
        notes TEXT,
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE SET NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS workout_sessions (
        id TEXT PRIMARY KEY,
        user_id TEXT,
        workout_name TEXT NOT NULL,
        category TEXT NOT NULL,
        start_time TEXT NOT NULL,
        end_time TEXT NOT NULL,
        duration_seconds INTEGER NOT NULL,
        calories_burned INTEGER NOT NULL DEFAULT 0,
        total_sets INTEGER NOT NULL DEFAULT 0,
        notes TEXT,
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE SET NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS workout_exercises (
        id TEXT PRIMARY KEY,
        session_id TEXT NOT NULL,
        exercise_name TEXT NOT NULL,
        sets INTEGER NOT NULL,
        reps INTEGER NOT NULL,
        weight_kg REAL NOT NULL,
        rest_seconds INTEGER NOT NULL,
        FOREIGN KEY (session_id) REFERENCES workout_sessions (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS food_entries (
        id TEXT PRIMARY KEY,
        user_id TEXT,
        food_name TEXT NOT NULL,
        calories INTEGER NOT NULL,
        protein REAL NOT NULL,
        carbohydrates REAL NOT NULL,
        fat REAL NOT NULL,
        meal_category TEXT NOT NULL,
        consumed_at TEXT NOT NULL,
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE SET NULL
      )
    ''');
  }

  /// Schema migration from v1 to v2: adds `serving_size`, `fitness_goals`, `ai_conversations`, and indexes.
  static Future<void> migrateV1ToV2(sqflite.Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info(food_entries)');
    final hasServingSize = columns.any((col) => col['name'] == 'serving_size');
    if (!hasServingSize) {
      await db.execute(
        "ALTER TABLE food_entries ADD COLUMN serving_size TEXT NOT NULL DEFAULT '1 porsi'",
      );
    }

    await db.execute('''
      CREATE TABLE IF NOT EXISTS fitness_goals (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        goal_type TEXT NOT NULL,
        target_value REAL NOT NULL,
        unit TEXT NOT NULL,
        start_date TEXT NOT NULL,
        end_date TEXT,
        status TEXT NOT NULL,
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS ai_conversations (
        id TEXT PRIMARY KEY,
        user_id TEXT,
        role TEXT NOT NULL,
        message TEXT NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE SET NULL
      )
    ''');

    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_running_start ON running_sessions (start_time DESC)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_workout_start ON workout_sessions (start_time DESC)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_exercises_session ON workout_exercises (session_id)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_food_consumed ON food_entries (consumed_at DESC)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_ai_created ON ai_conversations (created_at ASC)',
    );
  }

  Future<String?> _resolveActiveUserId(sqflite.DatabaseExecutor db) async {
    final rows = await db.query('users', columns: ['id'], limit: 1);
    if (rows.isEmpty) return null;
    return rows.first['id'] as String?;
  }

  @override
  Future<UserProfile?> readProfile() async {
    try {
      final db = await database;
      final rows = await db.query('users', limit: 1);
      if (rows.isEmpty) return null;
      return UserProfile.fromDbMap(rows.first);
    } catch (error) {
      if (error is FitAiDatabaseException) rethrow;
      throw FitAiDatabaseException('Gagal membaca profil pengguna.', error);
    }
  }

  @override
  Future<void> writeProfile(
    UserProfile profile, {
    FitnessGoalRecord? goalRecord,
  }) async {
    try {
      final db = await database;
      await db.transaction((txn) async {
        final updatedCount = await txn.update(
          'users',
          profile.toDbMap(),
          where: 'id = ?',
          whereArgs: [profile.id],
        );
        if (updatedCount == 0) {
          await txn.insert('users', profile.toDbMap());
        }

        // Attach any pre-profile entries created during onboarding to this user.
        await txn.update('running_sessions', {
          'user_id': profile.id,
        }, where: 'user_id IS NULL');
        await txn.update('workout_sessions', {
          'user_id': profile.id,
        }, where: 'user_id IS NULL');
        await txn.update('food_entries', {
          'user_id': profile.id,
        }, where: 'user_id IS NULL');
        await txn.update('ai_conversations', {
          'user_id': profile.id,
        }, where: 'user_id IS NULL');

        if (goalRecord != null) {
          await txn.update(
            'fitness_goals',
            {
              'status': GoalStatus.archived.name,
              'end_date': goalRecord.startDate.toIso8601String(),
            },
            where: 'user_id = ? AND status = ?',
            whereArgs: [profile.id, GoalStatus.active.name],
          );
          await txn.insert(
            'fitness_goals',
            goalRecord.toDbMap(),
            conflictAlgorithm: sqflite.ConflictAlgorithm.replace,
          );
        }
      });
    } catch (error) {
      if (error is FitAiDatabaseException) rethrow;
      throw FitAiDatabaseException('Gagal menyimpan profil pengguna.', error);
    }
  }

  @override
  Future<List<FitnessGoalRecord>> readFitnessGoals() async {
    try {
      final db = await database;
      final rows = await db.query('fitness_goals', orderBy: 'start_date DESC');
      return rows.map(FitnessGoalRecord.fromDbMap).toList();
    } catch (error) {
      if (error is FitAiDatabaseException) rethrow;
      throw FitAiDatabaseException('Gagal membaca riwayat target.', error);
    }
  }

  @override
  Future<List<RunningSession>> readRunningSessions() async {
    try {
      final db = await database;
      final rows = await db.query(
        'running_sessions',
        orderBy: 'start_time DESC',
      );
      return rows.map(RunningSession.fromDbMap).toList();
    } catch (error) {
      if (error is FitAiDatabaseException) rethrow;
      throw FitAiDatabaseException('Gagal membaca sesi lari.', error);
    }
  }

  @override
  Future<void> insertRunningSession(RunningSession session) async {
    try {
      final db = await database;
      final activeUserId = await _resolveActiveUserId(db);
      final map = session.toDbMap();
      map['user_id'] = activeUserId;
      await db.insert(
        'running_sessions',
        map,
        conflictAlgorithm: sqflite.ConflictAlgorithm.replace,
      );
    } catch (error) {
      if (error is FitAiDatabaseException) rethrow;
      throw FitAiDatabaseException('Gagal menyimpan sesi lari.', error);
    }
  }

  @override
  Future<void> deleteRunningSession(String id) async {
    try {
      final db = await database;
      await db.delete('running_sessions', where: 'id = ?', whereArgs: [id]);
    } catch (error) {
      if (error is FitAiDatabaseException) rethrow;
      throw FitAiDatabaseException('Gagal menghapus sesi lari.', error);
    }
  }

  @override
  Future<List<WorkoutSession>> readWorkoutSessions() async {
    try {
      final db = await database;
      final sessionRows = await db.query(
        'workout_sessions',
        orderBy: 'start_time DESC',
      );
      if (sessionRows.isEmpty) return [];

      final exerciseRows = await db.query('workout_exercises');
      final groupedExercises = <String, List<WorkoutExercise>>{};
      for (final row in exerciseRows) {
        final exercise = WorkoutExercise.fromDbMap(row);
        groupedExercises
            .putIfAbsent(exercise.sessionId, () => [])
            .add(exercise);
      }

      return sessionRows.map((row) {
        final sessionId = row['id'] as String? ?? '';
        return WorkoutSession.fromDbMap(
          row,
          exerciseDetails: groupedExercises[sessionId] ?? const [],
        );
      }).toList();
    } catch (error) {
      if (error is FitAiDatabaseException) rethrow;
      throw FitAiDatabaseException('Gagal membaca sesi latihan.', error);
    }
  }

  @override
  Future<void> insertWorkoutSession(WorkoutSession session) async {
    try {
      final db = await database;
      await db.transaction((txn) async {
        final activeUserId = await _resolveActiveUserId(txn);
        final map = session.toDbMap();
        map['user_id'] = activeUserId;

        final updatedCount = await txn.update(
          'workout_sessions',
          map,
          where: 'id = ?',
          whereArgs: [session.id],
        );
        if (updatedCount == 0) {
          await txn.insert('workout_sessions', map);
        }

        for (final exercise in session.exerciseDetails) {
          await txn.insert(
            'workout_exercises',
            exercise.toDbMap(),
            conflictAlgorithm: sqflite.ConflictAlgorithm.replace,
          );
        }
      });
    } catch (error) {
      if (error is FitAiDatabaseException) rethrow;
      throw FitAiDatabaseException('Gagal menyimpan sesi latihan.', error);
    }
  }

  @override
  Future<void> deleteWorkoutSession(String id) async {
    try {
      final db = await database;
      await db.delete('workout_sessions', where: 'id = ?', whereArgs: [id]);
    } catch (error) {
      if (error is FitAiDatabaseException) rethrow;
      throw FitAiDatabaseException('Gagal menghapus sesi latihan.', error);
    }
  }

  @override
  Future<List<FoodEntry>> readFoodEntries() async {
    try {
      final db = await database;
      final rows = await db.query('food_entries', orderBy: 'consumed_at DESC');
      return rows.map(FoodEntry.fromDbMap).toList();
    } catch (error) {
      if (error is FitAiDatabaseException) rethrow;
      throw FitAiDatabaseException('Gagal membaca catatan makanan.', error);
    }
  }

  @override
  Future<void> insertFoodEntry(FoodEntry entry) async {
    try {
      final db = await database;
      final activeUserId = await _resolveActiveUserId(db);
      final map = entry.toDbMap();
      map['user_id'] = activeUserId;
      await db.insert(
        'food_entries',
        map,
        conflictAlgorithm: sqflite.ConflictAlgorithm.replace,
      );
    } catch (error) {
      if (error is FitAiDatabaseException) rethrow;
      throw FitAiDatabaseException('Gagal menyimpan catatan makanan.', error);
    }
  }

  @override
  Future<void> updateFoodEntry(FoodEntry entry) async {
    try {
      final db = await database;
      final activeUserId = await _resolveActiveUserId(db);
      final map = entry.toDbMap();
      map['user_id'] = activeUserId;
      await db.update(
        'food_entries',
        map,
        where: 'id = ?',
        whereArgs: [entry.id],
      );
    } catch (error) {
      if (error is FitAiDatabaseException) rethrow;
      throw FitAiDatabaseException('Gagal memperbarui catatan makanan.', error);
    }
  }

  @override
  Future<void> deleteFoodEntry(String id) async {
    try {
      final db = await database;
      await db.delete('food_entries', where: 'id = ?', whereArgs: [id]);
    } catch (error) {
      if (error is FitAiDatabaseException) rethrow;
      throw FitAiDatabaseException('Gagal menghapus catatan makanan.', error);
    }
  }

  @override
  Future<List<AiConversationMessage>> readAiMessages() async {
    try {
      final db = await database;
      final rows = await db.query(
        'ai_conversations',
        orderBy: 'created_at ASC',
      );
      return rows.map(AiConversationMessage.fromDbMap).toList();
    } catch (error) {
      if (error is FitAiDatabaseException) rethrow;
      throw FitAiDatabaseException('Gagal membaca riwayat AI Coach.', error);
    }
  }

  @override
  Future<void> insertAiMessage(AiConversationMessage message) async {
    try {
      final db = await database;
      final activeUserId = await _resolveActiveUserId(db);
      final map = message.toDbMap();
      map['user_id'] = activeUserId;
      await db.insert(
        'ai_conversations',
        map,
        conflictAlgorithm: sqflite.ConflictAlgorithm.replace,
      );
    } catch (error) {
      if (error is FitAiDatabaseException) rethrow;
      throw FitAiDatabaseException('Gagal menyimpan pesan AI Coach.', error);
    }
  }

  @override
  Future<void> clearAiMessages() async {
    try {
      final db = await database;
      await db.delete('ai_conversations');
    } catch (error) {
      if (error is FitAiDatabaseException) rethrow;
      throw FitAiDatabaseException('Gagal menghapus riwayat AI Coach.', error);
    }
  }

  @override
  Future<void> clearAll() async {
    try {
      final db = await database;
      await db.transaction((txn) async {
        await txn.delete('ai_conversations');
        await txn.delete('fitness_goals');
        await txn.delete('food_entries');
        await txn.delete('workout_exercises');
        await txn.delete('workout_sessions');
        await txn.delete('running_sessions');
        await txn.delete('users');
      });
    } catch (error) {
      if (error is FitAiDatabaseException) rethrow;
      throw FitAiDatabaseException('Gagal membersihkan seluruh data.', error);
    }
  }

  @override
  Future<void> close() async {
    if (_database != null && _database!.isOpen) {
      await _database!.close();
      _database = null;
    }
  }
}

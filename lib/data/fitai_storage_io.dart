import 'fitai_database.dart';
import 'fitai_database_helper.dart';

/// Creates the default persistent SQLite database for IO platforms (Android, Windows, etc.).
FitAiDatabase createDefaultFitAiDatabase({String? customFilePath}) {
  return FitAiDatabaseHelper(dbPath: customFilePath);
}

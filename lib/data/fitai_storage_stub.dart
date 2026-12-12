import 'fitai_database.dart';

/// Fallback database factory for non-IO platforms (e.g. Web).
FitAiDatabase createDefaultFitAiDatabase({String? customFilePath}) {
  return InMemoryFitAiDatabase();
}

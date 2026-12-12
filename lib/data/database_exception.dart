/// Domain exception thrown when input validation fails before persistence.
class FitAiValidationException implements Exception {
  const FitAiValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Domain exception wrapping SQLite or local storage failures cleanly.
class FitAiDatabaseException implements Exception {
  const FitAiDatabaseException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() => message;
}

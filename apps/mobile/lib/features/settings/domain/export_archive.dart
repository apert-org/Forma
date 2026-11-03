class BackupExport {
  const BackupExport({
    required this.json,
    required this.sizeBytes,
    required this.workoutSessions,
    required this.workoutSets,
    required this.nutritionEntries,
    required this.measurements,
  });

  final String json;
  final int sizeBytes;
  final int workoutSessions;
  final int workoutSets;
  final int nutritionEntries;
  final int measurements;
}

class ImportSummary {
  const ImportSummary({required this.inserted, required this.skipped});

  final int inserted;
  final int skipped;
}

class BackupValidationException implements Exception {
  const BackupValidationException(this.message);

  final String message;
}

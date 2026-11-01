enum ResultKind { loadReps, reps, duration, durationDistance, assistedReps }

/// Shared, read-only catalog reference. Source identity is never a display name.
class Exercise {
  Exercise({
    required this.sourceNamespace,
    required this.sourceId,
    required this.name,
    required this.resultKind,
    required List<String> muscles,
    required this.equipment,
    required this.image,
    required this.animation,
    this.technique,
    this.commonErrors,
    this.searchAlias = '',
  }) : muscles = List.unmodifiable(muscles);

  final String sourceNamespace;
  final String sourceId;
  String get key => '$sourceNamespace:$sourceId';
  final String name;
  final ResultKind resultKind;
  final List<String> muscles;
  final String equipment;
  final String image;
  final String animation;
  final String? technique;
  final String? commonErrors;
  final String searchAlias;
}

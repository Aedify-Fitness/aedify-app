/// Library facts that decide how a generated exercise is logged and loaded.
class ExerciseFacts {
  const ExerciseFacts({
    required this.name,
    this.loggingType,
    this.isLowerBody = false,
  });

  final String name;
  final String? loggingType;
  final bool isLowerBody;
}

/// Numbers that turn percentages into kilograms.
class LoadBasis {
  const LoadBasis({this.oneRepMaxKg = const {}, this.bodyweightKg});

  /// Known or estimated one-rep max by exercise id.
  final Map<int, double> oneRepMaxKg;
  final double? bodyweightKg;
}

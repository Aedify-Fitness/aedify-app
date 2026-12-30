/// How a finished session felt, stored as the session's perceived
/// difficulty: Easy = 1 … Brutal = 4. Optional.
enum SessionFeel {
  easy(1),
  good(2),
  hard(3),
  brutal(4);

  const SessionFeel(this.value);

  /// The stored perceived-difficulty value.
  final int value;

  /// The feel for a stored value, or null when unset or out of range.
  static SessionFeel? fromValue(int? value) =>
      SessionFeel.values.where((feel) => feel.value == value).firstOrNull;

  static bool isValid(int? value) => value == null || fromValue(value) != null;
}

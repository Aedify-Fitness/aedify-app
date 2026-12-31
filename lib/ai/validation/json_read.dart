/// Typed reads over JSON that already passed its schema.
class JsonRead {
  JsonRead._();

  static Map<String, Object?> map(Object? value) =>
      value is Map<String, Object?> ? value : const {};

  static List<Map<String, Object?>> maps(Object? value) => value is List
      ? value.whereType<Map<String, Object?>>().toList()
      : const [];

  static List<String> strings(Object? value) =>
      value is List ? value.whereType<String>().toList() : const [];

  static int? integer(Object? value) => value is num ? value.toInt() : null;

  static double? number(Object? value) =>
      value is num ? value.toDouble() : null;

  static String? text(Object? value) => value is String ? value : null;
}

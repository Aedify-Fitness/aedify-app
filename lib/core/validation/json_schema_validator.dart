/// One place where JSON does not match its schema.
///
/// [keyword] and [path] come from the schema and list positions, never from
/// values, so an issue is safe to log.
class JsonSchemaIssue {
  const JsonSchemaIssue({
    required this.path,
    required this.keyword,
    required this.expected,
  });

  final String path;
  final String keyword;
  final String expected;
}

class JsonSchemaResult {
  const JsonSchemaResult({
    required this.value,
    required this.issues,
    required this.removedPaths,
  });

  /// A copy without properties the schema does not list.
  final Object? value;
  final List<JsonSchemaIssue> issues;

  /// Where unlisted properties were dropped. Names the parent only.
  final List<String> removedPaths;

  bool get isValid => issues.isEmpty;
}

/// Validates decoded JSON against the JSON Schema subset Aedify uses.
///
/// Supports `type`, `properties`, `required`, `enum`, `const`, `items`,
/// `minItems`, `maxItems`, `minLength`, `minimum`, `maximum`, `anyOf`,
/// `$defs` and `$ref`. Unlisted properties are removed, not kept.
class JsonSchemaValidator {
  const JsonSchemaValidator();

  JsonSchemaResult validate(Object? value, Map<String, Object?> schema) {
    final run = _Run((schema[r'$defs'] as Map<String, Object?>?) ?? const {});
    final clean = run.visit(value, schema, r'$');
    return JsonSchemaResult(
      value: clean,
      issues: run.issues,
      removedPaths: run.removed,
    );
  }
}

class _Run {
  _Run(this._definitions);

  static const _refPrefix = r'#/$defs/';

  final Map<String, Object?> _definitions;
  final issues = <JsonSchemaIssue>[];
  final removed = <String>[];

  Object? visit(Object? value, Map<String, Object?> schema, String path) {
    final ref = schema[r'$ref'];
    if (ref is String) {
      final target = _definitions[ref.substring(_refPrefix.length)];
      return visit(value, target! as Map<String, Object?>, path);
    }
    final options = schema['anyOf'];
    if (options is List) return _anyOf(value, options, path);

    final types = switch (schema['type']) {
      final String type => [type],
      final List<Object?> list => list.cast<String>(),
      _ => const <String>[],
    };
    if (types.isNotEmpty && !types.any((type) => _isType(value, type))) {
      _add(path, 'type', types.join(' or '));
      return value;
    }
    if (value == null) return null;
    if (schema.containsKey('const') && value != schema['const']) {
      _add(path, 'const', '${schema['const']}');
    }
    final allowed = schema['enum'];
    if (allowed is List && !allowed.contains(value)) {
      _add(path, 'enum', allowed.join(', '));
    }
    return switch (value) {
      final num number => _number(number, schema, path, types),
      final String text => _string(text, schema, path),
      final List<Object?> list => _list(list, schema, path),
      final Map<Object?, Object?> map => _map(map, schema, path),
      _ => value,
    };
  }

  Object? _anyOf(Object? value, List<Object?> options, String path) {
    _Run? closest;
    Object? closestValue;
    for (final option in options.cast<Map<String, Object?>>()) {
      final attempt = _Run(_definitions);
      final result = attempt.visit(value, option, path);
      if (attempt.issues.isEmpty) {
        removed.addAll(attempt.removed);
        return result;
      }
      if (closest == null || attempt.issues.length < closest.issues.length) {
        closest = attempt;
        closestValue = result;
      }
    }
    issues.addAll(closest?.issues ?? const []);
    return closestValue;
  }

  num _number(
    num value,
    Map<String, Object?> schema,
    String path,
    List<String> types,
  ) {
    final minimum = schema['minimum'];
    if (minimum is num && value < minimum) _add(path, 'minimum', '$minimum');
    final maximum = schema['maximum'];
    if (maximum is num && value > maximum) _add(path, 'maximum', '$maximum');
    // 5.0 is a valid integer; keep one representation for the app.
    return types.contains('integer') && !types.contains('number')
        ? value.toInt()
        : value;
  }

  String _string(String value, Map<String, Object?> schema, String path) {
    final minimum = schema['minLength'];
    if (minimum is int && value.trim().length < minimum) {
      _add(path, 'minLength', '$minimum');
    }
    return value;
  }

  List<Object?> _list(
    List<Object?> value,
    Map<String, Object?> schema,
    String path,
  ) {
    final minimum = schema['minItems'];
    if (minimum is int && value.length < minimum) {
      _add(path, 'minItems', '$minimum');
    }
    final maximum = schema['maxItems'];
    if (maximum is int && value.length > maximum) {
      _add(path, 'maxItems', '$maximum');
    }
    final items = schema['items'];
    if (items is! Map<String, Object?>) return value;
    return [
      for (var i = 0; i < value.length; i++)
        visit(value[i], items, '$path[$i]'),
    ];
  }

  Map<String, Object?> _map(
    Map<Object?, Object?> value,
    Map<String, Object?> schema,
    String path,
  ) {
    final properties = schema['properties'];
    if (properties is! Map<String, Object?>) {
      return value.map((key, item) => MapEntry('$key', item));
    }
    for (final name in (schema['required'] as List<Object?>?) ?? const []) {
      if (!value.containsKey(name)) _add('$path.$name', 'required', 'present');
    }
    final output = <String, Object?>{};
    for (final entry in value.entries) {
      final property = properties[entry.key];
      if (property is Map<String, Object?>) {
        output['${entry.key}'] = visit(
          entry.value,
          property,
          '$path.${entry.key}',
        );
      } else {
        removed.add(path);
      }
    }
    return output;
  }

  bool _isType(Object? value, String type) => switch (type) {
    'null' => value == null,
    'string' => value is String,
    'boolean' => value is bool,
    'array' => value is List,
    'object' => value is Map,
    'number' => value is num && value.isFinite,
    'integer' => value is num && value.isFinite && value == value.truncate(),
    _ => false,
  };

  void _add(String path, String keyword, String expected) => issues.add(
    JsonSchemaIssue(path: path, keyword: keyword, expected: expected),
  );
}

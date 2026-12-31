import 'package:aedify/ai/validation/ai_validation_issue.dart';
import 'package:aedify/ai/validation/json_read.dart';

/// Checks warm-up order and load against the working set they lead into.
class WarmupRuleValidator {
  const WarmupRuleValidator();

  static const _warmup = 'warmup';
  static const maxPercent = 80.0;
  static const _bands = [(20.0, 40.0), (40.0, 60.0), (60.0, 80.0)];
  static const _loadFields = {
    'absolute': 'value_kg',
    'percent_1rm': 'percent_1rm',
    'bodyweight_based': 'bodyweight_multiplier',
  };
  static const _tolerance = 0.01;
  static const _usualMaximum = 3;

  List<AiValidationIssue> validate(
    List<Map<String, Object?>> sets,
    String path, {
    required bool isImport,
    required bool requiresWarmup,
  }) {
    final issues = <AiValidationIssue>[];
    void add(AiIssueCode code, int index, [String? expected]) => issues.add(
      AiValidationIssue(code, path: '$path[$index]', expected: expected),
    );

    final warmups = <int>[];
    final working = <int>[];
    for (var i = 0; i < sets.length; i++) {
      if (sets[i]['set_type'] == _warmup) {
        if (working.isNotEmpty && !isImport) {
          add(AiIssueCode.warmupAfterWorkingSet, i, 'before working sets');
        }
        warmups.add(i);
      } else {
        working.add(i);
      }
    }
    if (warmups.isEmpty) {
      if (requiresWarmup) {
        issues.add(
          AiValidationIssue(
            AiIssueCode.missingWarmup,
            path: path,
            expected: '1-3 warmup sets before the working sets',
          ),
        );
      }
      return issues;
    }
    if (warmups.length > _usualMaximum) {
      add(AiIssueCode.tooManyWarmups, warmups.last);
    }
    // Imports preserve what the source says, even unusual warm-ups.
    if (isImport) return issues;

    String? unit(int index) {
      final type = JsonRead.map(sets[index]['weight'])['type'];
      return _loadFields.containsKey(type) ? type as String : null;
    }

    // Kilograms and percentages can't be compared, so the limit could not be
    // checked.
    final units = working.map(unit).nonNulls.toSet();
    for (final index in warmups) {
      final own = unit(index);
      if (own != null && units.isNotEmpty && !units.contains(own)) {
        add(
          AiIssueCode.warmupUnitMismatch,
          index,
          'the same weight type as the working sets',
        );
      }
    }
    for (final entry in _loadFields.entries) {
      _checkLoads(sets, warmups, working, entry.key, entry.value, add);
    }
    return issues;
  }

  void _checkLoads(
    List<Map<String, Object?>> sets,
    List<int> warmups,
    List<int> working,
    String type,
    String field,
    void Function(AiIssueCode, int, [String?]) add,
  ) {
    double? load(int index) {
      final weight = JsonRead.map(sets[index]['weight']);
      if (weight['type'] != type) return null;
      final value = JsonRead.number(weight[field]);
      return value == null || value <= 0 ? null : value;
    }

    final loads = [for (final index in working) load(index)].nonNulls;
    if (loads.isEmpty) return;
    final heaviest = loads.reduce((a, b) => a > b ? a : b);
    double? previous;
    for (var order = 0; order < warmups.length; order++) {
      final index = warmups[order];
      final value = load(index);
      if (value == null) continue;
      final derived = JsonRead.integer(
        sets[index]['derived_from_working_set_index'],
      );
      final target = _targetLoad(sets, working, derived, load) ?? heaviest;
      final percent = value / target * 100;
      if (percent > maxPercent + _tolerance) {
        add(AiIssueCode.warmupExceedsLimit, index, 'at most 80%');
      } else if (warmups.length == _bands.length) {
        final (low, high) = _bands[order];
        if (percent < low - _tolerance || percent > high + _tolerance) {
          add(
            AiIssueCode.warmupOutsideBand,
            index,
            '${low.toInt()}-${high.toInt()}% of the working weight',
          );
        }
      }
      if (previous != null && value <= previous) {
        add(AiIssueCode.warmupNotIncreasing, index, 'heavier than the last');
      }
      previous = value;
    }
  }

  /// The working set a warm-up names, by `set_index` in the whole list or by
  /// its position among working sets. Models use both readings.
  double? _targetLoad(
    List<Map<String, Object?>> sets,
    List<int> working,
    int? derived,
    double? Function(int) load,
  ) {
    if (derived == null) return null;
    for (final index in working) {
      if (sets[index]['set_index'] == derived) return load(index);
    }
    return derived >= 1 && derived <= working.length
        ? load(working[derived - 1])
        : null;
  }
}

import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/core/db/daos/strength_anchor_dao.dart';
import 'package:aedify/shared/domain/profile_strength_lift.dart';
import 'package:aedify/shared/domain/strength_anchor_source.dart';
import 'package:aedify/shared/domain/strength_anchor_type.dart';
import 'package:drift/drift.dart';

/// Writes profile-owned max lifts inside the caller's profile transaction.
abstract final class ProfileStrengthAnchorWriter {
  static double? weight(
    List<StrengthAnchor> anchors,
    ProfileStrengthLift lift,
  ) {
    return anchors
        .where(
          (anchor) =>
              anchor.id == lift.anchorId &&
              anchor.exerciseId == lift.exerciseId &&
              anchor.anchorType == StrengthAnchorType.known1rm.dbValue &&
              anchor.source == StrengthAnchorSource.userEntered.dbValue,
        )
        .firstOrNull
        ?.weightKg;
  }

  static Future<void> save(
    StrengthAnchorDao dao,
    Map<ProfileStrengthLift, double?> weights,
    DateTime now,
  ) async {
    final existing = await dao.getAllAnchors();
    for (final entry in weights.entries) {
      final lift = entry.key;
      final weight = entry.value;
      final anchor = existing.where((a) => a.id == lift.anchorId).firstOrNull;
      if (anchor != null &&
          anchor.exerciseId == lift.exerciseId &&
          anchor.anchorType == StrengthAnchorType.known1rm.dbValue &&
          anchor.source == StrengthAnchorSource.userEntered.dbValue &&
          anchor.weightKg == weight) {
        continue;
      }
      await dao.upsertAnchor(
        StrengthAnchorsCompanion(
          id: Value(lift.anchorId),
          exerciseId: Value(lift.exerciseId),
          anchorType: Value(StrengthAnchorType.known1rm.dbValue),
          weightKg: Value(weight),
          source: Value(StrengthAnchorSource.userEntered.dbValue),
          reps: const Value(null),
          rpe: const Value(null),
          rir: const Value(null),
          sourceSetLogId: const Value(null),
          confidence: const Value(null),
          loggedAt: Value(weight == null ? null : now),
          createdAt: Value(anchor?.createdAt ?? now),
          updatedAt: Value(now),
        ),
      );
    }
  }
}

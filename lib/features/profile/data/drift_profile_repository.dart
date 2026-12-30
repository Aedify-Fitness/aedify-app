import 'dart:convert';
import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/core/db/body_measurement_recorder.dart';
import 'package:aedify/core/db/daos/strength_anchor_dao.dart';
import 'package:aedify/core/db/daos/user_profile_dao.dart';
import 'package:aedify/core/db/profile_strength_anchor_writer.dart';
import 'package:aedify/core/logging/app_logger.dart';
import 'package:aedify/features/profile/data/profile_repository.dart';
import 'package:aedify/features/profile/domain/profile_edit_draft.dart';
import 'package:aedify/features/profile/domain/profile_save_impact.dart';
import 'package:aedify/features/profile/domain/profile_view_data.dart';
import 'package:aedify/shared/domain/enum_codec.dart';
import 'package:aedify/shared/domain/equipment_tag.dart';
import 'package:aedify/shared/domain/experience_level.dart';
import 'package:aedify/shared/domain/goal_tag.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/domain/profile_strength_lift.dart';
import 'package:aedify/shared/domain/sex.dart';
import 'package:aedify/shared/domain/training_day.dart';
import 'package:drift/drift.dart';

class DriftProfileRepository implements ProfileRepository {
  DriftProfileRepository({
    required AppDatabase database,
    required UserProfileDao userProfileDao,
    required StrengthAnchorDao strengthAnchorDao,
  }) : _database = database,
       _userProfileDao = userProfileDao,
       _strengthAnchorDao = strengthAnchorDao;

  static final _logger = AppLogger(name: 'DriftProfileRepository');

  final AppDatabase _database;
  final UserProfileDao _userProfileDao;
  final StrengthAnchorDao _strengthAnchorDao;

  @override
  Future<ProfileViewData?> getProfile() async {
    _logger.debug('get');
    final profile = await _userProfileDao.getProfile();
    if (profile == null) return null;

    final anchors = await _strengthAnchorDao.getAllAnchors();

    return ProfileViewData(
      displayName: profile.name,
      experienceLevel: ExperienceLevel.fromDb(profile.experienceLevel),
      sex: profile.sex == null || profile.sex!.isEmpty
          ? null
          : Sex.fromDb(profile.sex!),
      dateOfBirth: profile.dateOfBirth,
      bench1RmKg: ProfileStrengthAnchorWriter.weight(
        anchors,
        ProfileStrengthLift.bench,
      ),
      squat1RmKg: ProfileStrengthAnchorWriter.weight(
        anchors,
        ProfileStrengthLift.squat,
      ),
      deadlift1RmKg: ProfileStrengthAnchorWriter.weight(
        anchors,
        ProfileStrengthLift.deadlift,
      ),
      goals: EnumCodec.decodeSet(profile.goalsJson, GoalTag.fromDb),
      equipmentAccess: EnumCodec.decodeSet(
        profile.equipmentAccessJson,
        EquipmentTag.fromDb,
      ),
      trainingDaysPerWeek: profile.trainingDaysPerWeek,
      trainingDays: EnumCodec.decodeList(
        profile.trainingDayNamesJson,
        TrainingDay.fromDb,
      ),
      targetSessionLengthMinutes: profile.targetSessionLengthMinutes,
      preferredUnits: PreferredUnit.fromDb(profile.preferredUnits),
      heightCm: profile.heightCm,
      bodyweightKg: profile.bodyweightKg,
      favoriteExerciseIds: _decodeIntList(profile.favoriteExerciseIdsJson),
      substitutedExerciseIds: _decodeIntList(
        profile.substitutedExerciseIdsJson,
      ),
      injuriesLimitations: _decodeJsonList(profile.injuriesLimitationsJson),
      otherNotes: profile.otherNotes,
      createdAt: profile.createdAt,
    );
  }

  @override
  Future<void> saveProfile(ProfileEditDraft draft) async {
    _logger.info('save');
    final now = DateTime.now();
    await _database.inTransaction(() async {
      final existing = await _userProfileDao.getProfile();
      await _userProfileDao.upsertProfile(
        UserProfileCompanion(
          id: const Value('default'),
          name: Value(draft.displayName),
          sex: Value(draft.sex?.dbValue),
          dateOfBirth: Value(draft.dateOfBirth),
          experienceLevel: Value(draft.experienceLevel?.dbValue ?? ''),
          goalsJson: Value(
            EnumCodec.encodeSet(draft.goals, (value) => value.dbValue),
          ),
          equipmentAccessJson: Value(
            EnumCodec.encodeSet(
              draft.equipmentAccess,
              (value) => value.dbValue,
            ),
          ),
          trainingDaysPerWeek: Value(draft.trainingDaysPerWeek),
          trainingDayNamesJson: Value(
            EnumCodec.encodeList(draft.trainingDays, (value) => value.dbValue),
          ),
          targetSessionLengthMinutes: Value(draft.targetSessionLengthMinutes),
          preferredUnits: Value(draft.preferredUnits.dbValue),
          heightCm: Value(draft.heightCm),
          bodyweightKg: Value(draft.bodyweightKg),
          favoriteExerciseIdsJson: Value(
            _encodeJsonIntList(draft.favoriteExerciseIds),
          ),
          substitutedExerciseIdsJson: Value(
            _encodeJsonIntList(draft.substitutedExerciseIds),
          ),
          injuriesLimitationsJson: Value(
            _encodeJsonList(draft.injuriesLimitations),
          ),
          otherNotes: Value(draft.otherNotes),
          createdAt: Value(existing?.createdAt ?? now),
          updatedAt: Value(now),
        ),
      );

      if (existing?.bodyweightKg != draft.bodyweightKg) {
        await BodyMeasurementRecorder.record(
          _database,
          draft.bodyweightKg,
          now,
        );
      }
      await ProfileStrengthAnchorWriter.save(_strengthAnchorDao, {
        ProfileStrengthLift.bench: draft.bench1RmKg,
        ProfileStrengthLift.squat: draft.squat1RmKg,
        ProfileStrengthLift.deadlift: draft.deadlift1RmKg,
      }, now);
    });
  }

  @override
  Future<ProfileSaveImpact> evaluateSaveImpact(ProfileEditDraft draft) async {
    final active = await (_database.select(
      _database.programs,
    )..where((row) => row.active.equals(true))).getSingleOrNull();
    final current = await getProfile();
    if (active == null || current == null) return ProfileSaveImpact.none;
    final changed =
        current.experienceLevel != draft.experienceLevel ||
        !_sameValues(current.goals, draft.goals) ||
        !_sameValues(current.equipmentAccess, draft.equipmentAccess) ||
        !_sameValues(current.trainingDays, draft.trainingDays) ||
        current.targetSessionLengthMinutes !=
            draft.targetSessionLengthMinutes ||
        !_sameValues(
          current.substitutedExerciseIds,
          draft.substitutedExerciseIds,
        ) ||
        !_sameValues(current.injuriesLimitations, draft.injuriesLimitations) ||
        current.bodyweightKg != draft.bodyweightKg ||
        current.bench1RmKg != draft.bench1RmKg ||
        current.squat1RmKg != draft.squat1RmKg ||
        current.deadlift1RmKg != draft.deadlift1RmKg;
    return changed
        ? ProfileSaveImpact.mayAffectActiveProgrammes
        : ProfileSaveImpact.none;
  }

  static bool _sameValues<T>(Iterable<T> first, Iterable<T> second) =>
      first.length == second.length && first.toSet().containsAll(second);

  List<int> _decodeIntList(String json) {
    final list = jsonDecode(json) as List<dynamic>;
    return list.cast<int>();
  }

  List<String> _decodeJsonList(String json) {
    final list = jsonDecode(json) as List<dynamic>;
    return list.cast<String>();
  }

  String _encodeJsonList(List<String> list) => jsonEncode(list);

  String _encodeJsonIntList(List<int> list) => jsonEncode(list);
}

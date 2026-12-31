import 'package:aedify/features/workout_builder/domain/set_arrangement.dart';
import 'package:aedify/features/workout_builder/domain/warmup_load_estimator.dart';
import 'package:aedify/shared/components/app_dialog.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:go_router/go_router.dart';
import 'package:aedify/features/workout_builder/domain/set_prescription_draft.dart';
import 'package:aedify/features/workout_builder/presentation/workout_builder_strings.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/exercise_logging_type.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/formatters/distance_formatter.dart';
import 'package:aedify/shared/formatters/weight_formatter.dart';
import 'package:aedify/shared/domain/set_type.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:aedify/shared/widgets/dashed_border_painter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

/// Text <-> prescription conversions shared by the set grid cells.
abstract final class BuilderSetFormat {
  static String number(double value) => value == value.truncateToDouble()
      ? value.toInt().toString()
      : value.toString();

  static String reps(SetPrescriptionDraft set) {
    if (set.prescribedRepsExact != null) return '${set.prescribedRepsExact}';
    final min = set.prescribedRepsMin;
    final max = set.prescribedRepsMax;
    if (min != null && max != null && min != max) return '$min-$max';
    if (min != null) return '$min';
    return '';
  }

  /// Effort as typed: `8`, `7.5-8.5`, or `RIR 2`.
  static String effort(SetPrescriptionDraft set) {
    final min = set.prescribedRpeMin;
    if (min != null) {
      final max = set.prescribedRpeMax;
      return max == null || max == min
          ? number(min)
          : '${number(min)}-${number(max)}';
    }
    if (set.prescribedRir != null) {
      return '${AppStrings.rir} ${set.prescribedRir}';
    }
    return '';
  }

  /// Planned weight in kg, or lb with imperial units.
  static String weight(SetPrescriptionDraft set, PreferredUnit unit) =>
      WeightFormatter.input(set.prescribedWeightKg, unit);

  static String duration(int? seconds) => seconds == null
      ? ''
      : '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

  static SetPrescriptionDraft? applyReps(SetPrescriptionDraft set, String raw) {
    final text = raw.trim();
    if (text.isEmpty) return set.clearReps();
    final parts = text.split(RegExp('[-–]'));
    if (parts.length == 2) {
      final min = int.tryParse(parts[0].trim());
      final max = int.tryParse(parts[1].trim());
      if (min == null || max == null) return null;
      return set.clearReps().copyWith(
        prescribedRepsMin: min,
        prescribedRepsMax: max,
      );
    }
    final exact = int.tryParse(text);
    return exact == null
        ? null
        : set.clearReps().copyWith(prescribedRepsExact: exact);
  }

  static SetPrescriptionDraft? applyEffort(
    SetPrescriptionDraft set,
    String raw,
  ) {
    final text = raw.trim();
    if (text.isEmpty) return set.clearTarget();
    final upper = text.toUpperCase();
    if (upper.startsWith(AppStrings.rir.toUpperCase())) {
      final rir = int.tryParse(text.substring(AppStrings.rir.length).trim());
      return rir == null
          ? null
          : set.clearTarget().copyWith(prescribedRir: rir);
    }
    final body = upper.startsWith(AppStrings.rpe.toUpperCase())
        ? text.substring(AppStrings.rpe.length).trim()
        : text;
    final parts = body.split(RegExp('[-–]'));
    final min = double.tryParse(parts.first.trim());
    final max = parts.length == 2 ? double.tryParse(parts.last.trim()) : min;
    if (min == null || max == null || parts.length > 2) return null;
    return set.clearTarget().copyWith(
      prescribedRpeMin: min,
      prescribedRpeMax: max,
    );
  }

  /// Typed kg (or lb with imperial units), stored as kg.
  static SetPrescriptionDraft? applyWeight(
    SetPrescriptionDraft set,
    String raw,
    PreferredUnit unit,
  ) {
    if (raw.trim().isEmpty) return set.clearWeight();
    final kilograms = WeightFormatter.parse(raw, unit);
    return kilograms == null
        ? null
        : set.copyWith(prescribedWeightKg: kilograms);
  }

  static String distance(SetPrescriptionDraft set, PreferredUnit unit) =>
      DistanceFormatter.input(set.distanceMeters, unit);

  /// Typed metres (or yards with imperial units), stored as metres.
  static SetPrescriptionDraft? applyDistance(
    SetPrescriptionDraft set,
    String raw,
    PreferredUnit unit,
  ) {
    if (raw.trim().isEmpty) return set.clearDistance();
    final metres = DistanceFormatter.parse(raw, unit);
    return metres == null ? null : set.copyWith(distanceMeters: metres);
  }

  static SetPrescriptionDraft? applyDuration(
    SetPrescriptionDraft set,
    String raw,
  ) {
    final text = raw.trim();
    if (text.isEmpty) return set.clearDuration();
    final parts = text.split(':');
    int? seconds;
    if (parts.length == 2) {
      final minutes = int.tryParse(parts[0]);
      final secs = int.tryParse(parts[1]);
      if (minutes != null && secs != null && secs < 60) {
        seconds = minutes * 60 + secs;
      }
    } else if (parts.length == 1) {
      seconds = int.tryParse(text);
    }
    if (seconds == null || seconds < 0) return null;
    return set.copyWith(durationSeconds: seconds);
  }
}

/// v2 set grid: header row, one row per set, then `+ Set` and Rest.
class BuilderSetGrid extends StatelessWidget {
  const BuilderSetGrid({
    super.key,
    required this.sets,
    required this.loggingType,
    this.unit = PreferredUnit.metric,
    required this.onUpdate,
    required this.onRemove,
    required this.onArrange,
    required this.onAdd,
    required this.onRest,
  });

  final List<SetPrescriptionDraft> sets;
  final ExerciseLoggingType loggingType;

  /// Units weights and distances are typed in.
  final PreferredUnit unit;
  final ValueChanged<SetPrescriptionDraft> onUpdate;
  final ValueChanged<SetPrescriptionDraft> onRemove;
  final void Function(SetPrescriptionDraft set, SetArrangement arrangement)
  onArrange;
  final VoidCallback onAdd;
  final VoidCallback onRest;

  List<String> get _columns => switch (loggingType) {
    ExerciseLoggingType.repsWeight => [
      WorkoutBuilderStrings.type,
      AppStrings.weight,
      AppStrings.reps,
      AppStrings.rpe,
    ],
    ExerciseLoggingType.repsOnly => [
      WorkoutBuilderStrings.type,
      AppStrings.reps,
      AppStrings.rpe,
    ],
    ExerciseLoggingType.duration => [
      WorkoutBuilderStrings.type,
      WorkoutBuilderStrings.time,
    ],
    ExerciseLoggingType.distance => [
      WorkoutBuilderStrings.type,
      unit.distanceUnit,
      WorkoutBuilderStrings.time,
    ],
    ExerciseLoggingType.durationWeight => [
      WorkoutBuilderStrings.type,
      AppStrings.weight,
      WorkoutBuilderStrings.time,
    ],
  };

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final rests = sets.map((s) => s.restSeconds).toSet();
    final rest = rests.length == 1 ? rests.single : null;
    var working = 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: _GridRow(
            leading: Text(
              WorkoutBuilderStrings.set,
              style: _headerStyle(context),
            ),
            cells: [
              for (final column in _columns)
                Text(column, style: _headerStyle(context)),
            ],
          ),
        ),
        for (final set in sets)
          Padding(
            padding: const EdgeInsets.only(top: AppBuilderTokens.gridGap),
            child: _SetRow(
              key: ValueKey('builder_set_${set.id}'),
              set: set,
              label: set.setType == SetType.warmup
                  ? WorkoutBuilderStrings.warmupShort
                  : '${++working}',
              loggingType: loggingType,
              unit: unit,
              onUpdate: onUpdate,
              onRemove: () => onRemove(set),
              onArrange: (arrangement) => onArrange(set, arrangement),
              isFirst: set.id == sets.first.id,
              isLast: set.id == sets.last.id,
              estimatedWarmupKg: WarmupLoadEstimator.estimate(
                sets,
                set.id,
                unit,
              ),
            ),
          ),
        if (sets.isNotEmpty) ...[
          AppWhiteSpace.hXs,
          Text(
            WorkoutBuilderStrings.setHint,
            style: AppTextStyles.labelSm.copyWith(
              fontSize: AppFontSizes.xs,
              fontWeight: FontWeight.w400,
              color: cs.onSurfaceVariant,
            ),
          ),
        ],
        const SizedBox(height: AppBuilderTokens.cardGap),
        Row(
          children: [
            Expanded(
              child: _GridButton(
                key: const ValueKey('builder_add_set'),
                label: WorkoutBuilderStrings.addSetShort,
                semanticLabel: AppStrings.addSet,
                dashed: true,
                onPressed: onAdd,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _GridButton(
                key: const ValueKey('builder_rest'),
                label: WorkoutBuilderStrings.rest(
                  rest ?? (sets.isEmpty ? 0 : null),
                ),
                onPressed: onRest,
              ),
            ),
          ],
        ),
      ],
    );
  }

  static TextStyle _headerStyle(BuildContext context) =>
      AppTextStyles.labelSm.copyWith(
        fontSize: AppFontSizes.xs,
        fontWeight: FontWeight.w600,
        color: context.colorScheme.onSurfaceVariant,
      );
}

class _GridRow extends StatelessWidget {
  const _GridRow({required this.leading, required this.cells});

  final Widget leading;
  final List<Widget> cells;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      SizedBox(width: AppBuilderTokens.setColumn, child: leading),
      for (final cell in cells) ...[
        const SizedBox(width: AppBuilderTokens.gridGap),
        Expanded(child: cell),
      ],
    ],
  );
}

class _SetRow extends StatefulWidget {
  const _SetRow({
    super.key,
    required this.set,
    required this.label,
    required this.loggingType,
    required this.unit,
    required this.onUpdate,
    required this.onRemove,
    required this.onArrange,
    required this.isFirst,
    required this.isLast,
    required this.estimatedWarmupKg,
  });

  final SetPrescriptionDraft set;
  final String label;
  final ExerciseLoggingType loggingType;
  final PreferredUnit unit;
  final ValueChanged<SetPrescriptionDraft> onUpdate;
  final VoidCallback onRemove;
  final ValueChanged<SetArrangement> onArrange;
  final bool isFirst;
  final bool isLast;

  /// Null when the set isn't a warm-up or there's nothing to estimate from.
  final double? estimatedWarmupKg;

  @override
  State<_SetRow> createState() => _SetRowState();
}

class _SetRowState extends State<_SetRow> {
  /// Latest edit, so quick successive edits build on each other even before
  /// the parent rebuilds with the stored set.
  late SetPrescriptionDraft _current = widget.set;
  late final _weight = TextEditingController(
    text: BuilderSetFormat.weight(widget.set, widget.unit),
  );
  late final _reps = TextEditingController(
    text: BuilderSetFormat.reps(widget.set),
  );
  late final _effort = TextEditingController(
    text: BuilderSetFormat.effort(widget.set),
  );
  late final _duration = TextEditingController(
    text: BuilderSetFormat.duration(widget.set.durationSeconds),
  );
  late final _distance = TextEditingController(
    text: BuilderSetFormat.distance(widget.set, widget.unit),
  );

  @override
  void didUpdateWidget(_SetRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    _current = widget.set;
    _sync(_weight, (s) => BuilderSetFormat.weight(s, widget.unit));
    _sync(_reps, BuilderSetFormat.reps);
    _sync(_effort, BuilderSetFormat.effort);
    _sync(_duration, (s) => BuilderSetFormat.duration(s.durationSeconds));
    _sync(_distance, (s) => BuilderSetFormat.distance(s, widget.unit));
  }

  /// Rewrites a field only when the stored value means something else, so
  /// half-typed input such as `6-` is not replaced while editing.
  void _sync(
    TextEditingController controller,
    String Function(SetPrescriptionDraft) format,
  ) {
    final next = format(widget.set);
    if (format(_parsedOrSelf(controller, format)) == next) return;
    controller.text = next;
  }

  SetPrescriptionDraft _parsedOrSelf(
    TextEditingController controller,
    String Function(SetPrescriptionDraft) format,
  ) {
    final apply = controller == _weight
        ? _applyWeight
        : controller == _reps
        ? BuilderSetFormat.applyReps
        : controller == _effort
        ? BuilderSetFormat.applyEffort
        : controller == _distance
        ? _applyDistance
        : BuilderSetFormat.applyDuration;
    return apply(widget.set, controller.text) ?? widget.set;
  }

  @override
  void dispose() {
    _weight.dispose();
    _reps.dispose();
    _effort.dispose();
    _duration.dispose();
    _distance.dispose();
    super.dispose();
  }

  SetPrescriptionDraft? _applyWeight(SetPrescriptionDraft set, String raw) =>
      BuilderSetFormat.applyWeight(set, raw, widget.unit);

  SetPrescriptionDraft? _applyDistance(SetPrescriptionDraft set, String raw) =>
      BuilderSetFormat.applyDistance(set, raw, widget.unit);

  void _changed(
    String text,
    SetPrescriptionDraft? Function(SetPrescriptionDraft, String) apply,
  ) {
    final next = apply(_current, text);
    if (next == null) return;
    _current = next;
    widget.onUpdate(next);
  }

  void _apply(SetPrescriptionDraft next) {
    _current = next;
    widget.onUpdate(next);
  }

  Future<void> _editNote() async {
    final note = await _SetNoteDialog.show(context, _current.note);
    if (note == null || !mounted) return;
    final text = note.trim();
    _apply(text.isEmpty ? _current.clearNote() : _current.copyWith(note: text));
  }

  bool get _hasWeight =>
      widget.loggingType == ExerciseLoggingType.repsWeight ||
      widget.loggingType == ExerciseLoggingType.durationWeight;

  List<PopupMenuEntry<VoidCallback>> _options(BuildContext context) => [
    PopupMenuItem(
      value: () => widget.onArrange(SetArrangement.duplicate),
      child: const Text(WorkoutBuilderStrings.duplicateSet),
    ),
    PopupMenuItem(
      value: () => widget.onArrange(SetArrangement.insertBelow),
      child: const Text(WorkoutBuilderStrings.insertSet),
    ),
    if (!widget.isFirst)
      PopupMenuItem(
        value: () => widget.onArrange(SetArrangement.moveUp),
        child: const Text(WorkoutBuilderStrings.moveUp),
      ),
    if (!widget.isLast)
      PopupMenuItem(
        value: () => widget.onArrange(SetArrangement.moveDown),
        child: const Text(WorkoutBuilderStrings.moveDown),
      ),
    if (widget.set.setType == SetType.warmup && _hasWeight)
      PopupMenuItem(
        enabled: widget.estimatedWarmupKg != null,
        value: () => _apply(
          _current.copyWith(prescribedWeightKg: widget.estimatedWarmupKg),
        ),
        child: Text(
          widget.estimatedWarmupKg == null
              ? WorkoutBuilderStrings.estimateWarmupUnavailable
              : WorkoutBuilderStrings.estimateWarmup,
        ),
      ),
    PopupMenuItem(
      value: _editNote,
      child: Text(
        widget.set.note == null
            ? WorkoutBuilderStrings.addSetNote
            : WorkoutBuilderStrings.editSetNote,
      ),
    ),
    PopupMenuItem(
      value: widget.onRemove,
      child: Text(
        AppStrings.removeSet,
        style: AppTextStyles.bodyMd.copyWith(color: context.colorScheme.error),
      ),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final set = widget.set;
    final id = set.id;
    final number = set.setIndex + 1;
    final cells = <Widget>[
      _TypeCell(
        key: ValueKey('builder_type_$id'),
        warmup: set.setType == SetType.warmup,
        onTap: () {
          _current = _current.copyWith(
            setType: _current.setType == SetType.warmup
                ? SetType.working
                : SetType.warmup,
          );
          widget.onUpdate(_current);
        },
      ),
      if (widget.loggingType == ExerciseLoggingType.repsWeight ||
          widget.loggingType == ExerciseLoggingType.durationWeight)
        _FieldCell(
          key: ValueKey('builder_weight_$id'),
          controller: _weight,
          label:
              '${AppStrings.weight} ${WorkoutBuilderStrings.setLabel(number)}',
          hint: widget.unit.weightUnit,
          decimal: true,
          onChanged: (t) => _changed(t, _applyWeight),
        ),
      if (widget.loggingType == ExerciseLoggingType.distance)
        _FieldCell(
          key: ValueKey('builder_distance_$id'),
          controller: _distance,
          label:
              '${AppStrings.distance} (${widget.unit.distanceUnit}) '
              '${WorkoutBuilderStrings.setLabel(number)}',
          hint: widget.unit.isImperial
              ? WorkoutBuilderStrings.distanceHintImperial
              : WorkoutBuilderStrings.distanceHintMetric,
          decimal: true,
          onChanged: (t) => _changed(t, _applyDistance),
        ),
      if (widget.loggingType == ExerciseLoggingType.repsWeight ||
          widget.loggingType == ExerciseLoggingType.repsOnly) ...[
        _FieldCell(
          key: ValueKey('builder_reps_$id'),
          controller: _reps,
          label: '${AppStrings.reps} ${WorkoutBuilderStrings.setLabel(number)}',
          onChanged: (t) => _changed(t, BuilderSetFormat.applyReps),
        ),
        _FieldCell(
          key: ValueKey('builder_rpe_$id'),
          controller: _effort,
          label: '${AppStrings.rpe} ${WorkoutBuilderStrings.setLabel(number)}',
          hint: '—',
          text: true,
          onChanged: (t) => _changed(t, BuilderSetFormat.applyEffort),
        ),
      ] else
        _FieldCell(
          key: ValueKey('builder_duration_$id'),
          controller: _duration,
          label:
              '${WorkoutBuilderStrings.time} ${WorkoutBuilderStrings.setLabel(number)}',
          hint: '0:45',
          text: true,
          onChanged: (t) => _changed(t, BuilderSetFormat.applyDuration),
        ),
    ];
    return Semantics(
      customSemanticsActions: {
        CustomSemanticsAction(
          label: WorkoutBuilderStrings.removeSetLabel(number),
        ): widget.onRemove,
      },
      child: Dismissible(
        key: ValueKey('builder_dismiss_$id'),
        direction: DismissDirection.endToStart,
        onDismissed: (_) => widget.onRemove(),
        background: Container(
          alignment: AlignmentDirectional.centerEnd,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          decoration: BoxDecoration(
            color: context.semanticColors.emberSoft,
            borderRadius: BorderRadius.circular(AppBuilderTokens.gridRadius),
          ),
          child: Text(
            AppStrings.removeSet,
            style: AppTextStyles.labelSm.copyWith(
              fontWeight: FontWeight.w600,
              color: context.semanticColors.ember,
            ),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _GridRow(
              leading: PopupMenuButton<VoidCallback>(
                key: ValueKey('builder_set_menu_$id'),
                tooltip: WorkoutBuilderStrings.setOptions(number),
                padding: EdgeInsets.zero,
                popUpAnimationStyle: MediaQuery.disableAnimationsOf(context)
                    ? AnimationStyle.noAnimation
                    : null,
                onSelected: (action) => action(),
                itemBuilder: _options,
                child: SizedBox(
                  height: AppBuilderTokens.gridField,
                  child: Center(
                    child: Text(
                      widget.label,
                      style: AppTextStyles.bodyMd.copyWith(
                        fontWeight: FontWeight.w600,
                        color: context.colorScheme.onSurface,
                      ),
                    ),
                  ),
                ),
              ),
              cells: cells,
            ),
            if (set.note case final note?)
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  start: AppBuilderTokens.setColumn + AppBuilderTokens.gridGap,
                  top: AppSpacing.xs,
                ),
                child: Text(
                  note,
                  style: AppTextStyles.labelSm.copyWith(
                    fontWeight: FontWeight.w400,
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Asks for a set's note. Returns null on Cancel and '' to clear it.
class _SetNoteDialog extends StatefulWidget {
  const _SetNoteDialog({required this.note});

  final String? note;

  static Future<String?> show(BuildContext context, String? note) =>
      showDialog<String>(
        context: context,
        builder: (_) => _SetNoteDialog(note: note),
      );

  @override
  State<_SetNoteDialog> createState() => _SetNoteDialogState();
}

class _SetNoteDialogState extends State<_SetNoteDialog> {
  static const _maxLength = 200;
  late final _controller = TextEditingController(text: widget.note);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppDialog(
    icon: OutlinedSvgAssets.pencilSquare,
    title: WorkoutBuilderStrings.setNoteTitle,
    message: WorkoutBuilderStrings.setNoteMessage,
    body: TextField(
      key: const ValueKey('builder_set_note_field'),
      controller: _controller,
      autofocus: true,
      maxLength: _maxLength,
      minLines: 1,
      maxLines: 3,
      decoration: const InputDecoration(
        hintText: WorkoutBuilderStrings.setNoteHint,
      ),
    ),
    actions: [
      AppDialogAction(
        key: const ValueKey('builder_set_note_save'),
        label: AppStrings.save,
        style: AppDialogActionStyle.primary,
        onPressed: () => context.pop(_controller.text),
      ),
      AppDialogAction(label: AppStrings.cancel, onPressed: () => context.pop()),
    ],
  );
}

class _TypeCell extends StatelessWidget {
  const _TypeCell({super.key, required this.warmup, required this.onTap});

  final bool warmup;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    return Semantics(
      button: true,
      label: warmup ? AppStrings.setTypeWarmup : AppStrings.setTypeWorking,
      excludeSemantics: true,
      child: Material(
        color: warmup ? semantic.irisSoft : semantic.surface2,
        borderRadius: BorderRadius.circular(AppBuilderTokens.gridRadius),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppBuilderTokens.gridRadius),
          onTap: onTap,
          child: SizedBox(
            height: AppBuilderTokens.gridField,
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  warmup ? AppStrings.setTypeWarmup : AppStrings.setTypeWorking,
                  style: AppTextStyles.labelSm.copyWith(
                    fontWeight: FontWeight.w600,
                    color: warmup
                        ? semantic.iris
                        : context.colorScheme.onSurface,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FieldCell extends StatelessWidget {
  const _FieldCell({
    super.key,
    required this.controller,
    required this.label,
    required this.onChanged,
    this.hint,
    this.decimal = false,
    this.text = false,
  });

  final TextEditingController controller;
  final String label;
  final ValueChanged<String> onChanged;
  final String? hint;
  final bool decimal;
  final bool text;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppBuilderTokens.gridRadius),
      borderSide: BorderSide.none,
    );
    return Semantics(
      label: label,
      textField: true,
      child: SizedBox(
        height: AppBuilderTokens.gridField,
        child: TextField(
          controller: controller,
          onChanged: onChanged,
          expands: true,
          maxLines: null,
          textAlign: TextAlign.center,
          textAlignVertical: TextAlignVertical.center,
          keyboardType: text
              ? TextInputType.text
              : TextInputType.numberWithOptions(decimal: decimal),
          inputFormatters: text
              ? null
              : [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,\-–]'))],
          style: AppTextStyles.bodyMd.copyWith(
            fontWeight: FontWeight.w600,
            color: cs.onSurface,
          ),
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: context.semanticColors.surface2,
            hintText: hint,
            hintStyle: AppTextStyles.bodyMd.copyWith(
              color: cs.onSurfaceVariant,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xs,
            ),
            border: border,
            enabledBorder: border,
            focusedBorder: border.copyWith(
              borderSide: BorderSide(color: context.semanticColors.blueText),
            ),
          ),
        ),
      ),
    );
  }
}

class _GridButton extends StatelessWidget {
  const _GridButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.semanticLabel,
    this.dashed = false,
  });

  final String label;
  final String? semanticLabel;
  final VoidCallback onPressed;
  final bool dashed;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final button = Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: semanticLabel != null,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          foregroundColor: cs.onSurface,
          backgroundColor: dashed ? null : context.semanticColors.surface2,
          minimumSize: const Size.fromHeight(AppBuilderTokens.gridField),
          textStyle: AppTextStyles.bodySm.copyWith(
            fontWeight: FontWeight.w600,
            inherit: false,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(
              AppBuilderTokens.gridButtonRadius,
            ),
          ),
        ),
        child: Text(label, textAlign: TextAlign.center),
      ),
    );
    if (!dashed) return button;
    return CustomPaint(
      foregroundPainter: DashedBorderPainter(
        color: context.semanticColors.line,
        strokeWidth: AppSizing.strokeWidth,
        dashWidth: AppBuilderTokens.dash,
        gapWidth: AppBuilderTokens.dash,
        borderRadius: AppBuilderTokens.gridButtonRadius,
      ),
      child: button,
    );
  }
}

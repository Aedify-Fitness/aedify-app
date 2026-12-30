import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/programmes/domain/saved_workout_list_item.dart';
import 'package:aedify/features/programmes/presentation/plan_strings.dart';
import 'package:aedify/features/workout_builder/application/workout_builder_state.dart';
import 'package:aedify/features/workout_execution/presentation/log_workout_strings.dart';
import 'package:aedify/shared/components/app_radio_card.dart';
import 'package:aedify/shared/components/app_sheet_panel.dart';
import 'package:aedify/shared/components/app_text_field.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/saved_workout_status.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// What the sheet asks for: a name, and optionally a workout to copy.
typedef CreateTemplateChoice = ({String name, String? copyOfId});

/// "Create template" (design `ShQuickTemplate`): name a new workout and
/// start it empty or as a copy of a saved one, then open the builder.
class CreateTemplateSheet extends ConsumerStatefulWidget {
  const CreateTemplateSheet({super.key});

  static const _builderKey = (
    mode: WorkoutBuilderMode.create,
    savedWorkoutId: null,
  );

  /// Shows the sheet, prepares the builder and opens it. Completes with
  /// the builder's result, or null when the sheet was closed.
  static Future<bool?> openBuilder(BuildContext context, WidgetRef ref) async {
    final choice = await AppSheetPanel.show<CreateTemplateChoice>(
      context,
      const CreateTemplateSheet(),
    );
    if (choice == null || !context.mounted) return null;
    final provider = AppProviders.workoutBuilderControllerProvider(_builderKey);
    await ref.read(provider.future);
    await ref
        .read(provider.notifier)
        .startNew(name: choice.name, copyOfId: choice.copyOfId);
    if (!context.mounted) return null;
    return context.pushNamed<bool>(AppRoutes.workoutBuilderCreate().name);
  }

  @override
  ConsumerState<CreateTemplateSheet> createState() =>
      _CreateTemplateSheetState();
}

class _CreateTemplateSheetState extends ConsumerState<CreateTemplateSheet> {
  final _name = TextEditingController();
  bool _copy = false;
  String? _copyOfId;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool get _canOpen =>
      _name.text.trim().isNotEmpty && (!_copy || _copyOfId != null);

  void _choose(SavedWorkoutListItem item) => setState(() {
    _copyOfId = item.id;
    if (_name.text.trim().isEmpty) {
      _name.text = PlanStrings.copyName(item.name);
    }
  });

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final workouts = [
      for (final item
          in ref
                  .watch(AppProviders.savedWorkoutLibraryControllerProvider)
                  .asData
                  ?.value
                  .items ??
              const <SavedWorkoutListItem>[])
        if (item.status == SavedWorkoutStatus.active) item,
    ];
    final label = AppTextStyles.labelMd.copyWith(
      fontSize: AppFontSizes.sm,
      color: cs.onSurface,
    );
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: AppSheetPanel(
        title: AppStrings.createTemplate,
        children: [
          AppTextField(
            key: const ValueKey('create_template_name'),
            controller: _name,
            labelText: AppStrings.workoutName,
            hintText: PlanStrings.templateNameHint,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.done,
            onChanged: (_) => setState(() {}),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(PlanStrings.startFrom, style: label),
              AppWhiteSpace.hSm,
              AppRadioCard(
                key: const ValueKey('create_template_empty'),
                label: LogWorkoutStrings.emptyTitle,
                subtitle: PlanStrings.emptyWorkoutHint,
                selected: !_copy,
                onTap: () => setState(() => _copy = false),
              ),
              const SizedBox(height: AppRadioCardTokens.gap),
              AppRadioCard(
                key: const ValueKey('create_template_copy'),
                label: PlanStrings.copyWorkout,
                subtitle: workouts.isEmpty
                    ? PlanStrings.noWorkoutsToCopy
                    : PlanStrings.workoutsToChoose(workouts.length),
                selected: _copy,
                onTap: workouts.isEmpty
                    ? null
                    : () => setState(() => _copy = true),
              ),
            ],
          ),
          if (_copy)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(PlanStrings.chooseWorkout, style: label),
                AppWhiteSpace.hXs,
                for (final item in workouts)
                  _WorkoutRow(
                    key: ValueKey('create_template_workout_${item.id}'),
                    item: item,
                    selected: item.id == _copyOfId,
                    onTap: () => _choose(item),
                  ),
              ],
            ),
          FilledButton(
            key: const ValueKey('create_template_open'),
            style: AppPillButtons.primary(context).copyWith(
              minimumSize: const WidgetStatePropertyAll(
                Size.fromHeight(AppWorkoutSheetTokens.buttonHeight),
              ),
            ),
            onPressed: _canOpen
                ? () => context.pop<CreateTemplateChoice>((
                    name: _name.text.trim(),
                    copyOfId: _copy ? _copyOfId : null,
                  ))
                : null,
            child: const Text(PlanStrings.openInBuilder),
          ),
        ],
      ),
    );
  }
}

class _WorkoutRow extends StatelessWidget {
  const _WorkoutRow({
    super.key,
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final SavedWorkoutListItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final accent = context.semanticColors.blueText;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(
            minHeight: AppSizing.minTouchTarget,
          ),
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: context.semanticColors.line),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: AppTextStyles.labelMd.copyWith(
                        fontSize: AppFontSizes.body,
                        color: selected ? accent : cs.onSurface,
                      ),
                    ),
                    Text(
                      PlanStrings.exerciseMeta(
                        item.exerciseCount,
                        item.estimatedDurationMinutes,
                      ),
                      style: AppTextStyles.bodySm.copyWith(
                        fontSize: AppFontSizes.label,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: AppRadioCardTokens.dot,
                height: AppRadioCardTokens.dot,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? accent : context.semanticColors.line,
                    width: selected
                        ? AppRadioCardTokens.dotSelected
                        : AppRadioCardTokens.dotBorder,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

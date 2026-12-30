import 'package:aedify/features/programmes/domain/programme_training_block_draft.dart';
import 'package:aedify/features/programmes/presentation/programme_builder_strings.dart';
import 'package:aedify/features/programmes/presentation/widgets/programme_v2_parts.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/domain/training_day.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Step 2 (design `ProgBuildBlocks`): a week distribution bar, one open block
/// card and the other blocks collapsed.
class ProgrammeBuilderTrainingBlocks extends StatefulWidget {
  const ProgrammeBuilderTrainingBlocks({
    super.key,
    required this.blocks,
    required this.onAdd,
    required this.onUpdate,
    required this.onResize,
    required this.onRemove,
    required this.onToggleTrainingDay,
  });

  final List<ProgrammeTrainingBlockDraft> blocks;
  final VoidCallback onAdd;
  final void Function(
    String id, {
    String? name,
    TrainingBlockFocus? focus,
    String? progressionNotes,
  })
  onUpdate;
  final void Function(ProgrammeTrainingBlockDraft block, int weeks) onResize;
  final ValueChanged<ProgrammeTrainingBlockDraft> onRemove;
  final void Function(ProgrammeTrainingBlockDraft block, TrainingDay day)
  onToggleTrainingDay;

  @override
  State<ProgrammeBuilderTrainingBlocks> createState() =>
      _ProgrammeBuilderTrainingBlocksState();
}

class _ProgrammeBuilderTrainingBlocksState
    extends State<ProgrammeBuilderTrainingBlocks> {
  String? _openId;

  @override
  void didUpdateWidget(ProgrammeBuilderTrainingBlocks old) {
    super.didUpdateWidget(old);
    final oldIds = {for (final b in old.blocks) b.id};
    final added = widget.blocks.where((b) => !oldIds.contains(b.id));
    // A newly added block opens so it can be named straight away.
    if (added.isNotEmpty) _openId = added.last.id;
  }

  String? get _open {
    final ids = widget.blocks.map((b) => b.id);
    if (_openId != null && ids.contains(_openId)) return _openId;
    return widget.blocks.isEmpty ? null : widget.blocks.first.id;
  }

  @override
  Widget build(BuildContext context) {
    final blocks = widget.blocks;
    var nextWeek = 1;
    final starts = <int>[];
    for (final block in blocks) {
      starts.add(nextWeek);
      nextWeek += block.weekCount;
    }
    final open = _open;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ProgrammeStepIntro(
          title: ProgrammeBuilderStrings.blocksTitle,
          subtitle: ProgrammeBuilderStrings.blocksSubtitle,
        ),
        const SizedBox(height: AppProgrammeV2Tokens.gap),
        if (blocks.isNotEmpty) ...[
          _DistributionBar(blocks: blocks, starts: starts),
          const SizedBox(height: AppProgrammeV2Tokens.gap),
        ],
        for (var i = 0; i < blocks.length; i++) ...[
          if (blocks[i].id == open)
            _OpenBlockCard(
              key: ValueKey('training_block_${blocks[i].id}'),
              block: blocks[i],
              number: i + 1,
              firstWeek: starts[i],
              onUpdate: widget.onUpdate,
              onResize: widget.onResize,
              onRemove: widget.onRemove,
              onToggleTrainingDay: widget.onToggleTrainingDay,
            )
          else
            _CollapsedBlockRow(
              key: ValueKey('training_block_${blocks[i].id}'),
              block: blocks[i],
              number: i + 1,
              firstWeek: starts[i],
              colour: _BlockColours.of(context, blocks[i], i).bar,
              onTap: () => setState(() => _openId = blocks[i].id),
            ),
          const SizedBox(height: AppProgrammeV2Tokens.gap),
        ],
        ProgrammeDashedButton(
          key: const ValueKey('programme_add_training_block'),
          label: ProgrammeBuilderStrings.addBlock,
          onPressed: widget.onAdd,
        ),
      ],
    );
  }
}

class _BlockColours {
  const _BlockColours(this.bar, this.label);

  final Color bar;
  final Color label;

  static _BlockColours of(
    BuildContext context,
    ProgrammeTrainingBlockDraft block,
    int index,
  ) {
    final cs = context.colorScheme;
    final semantic = context.semanticColors;
    if (block.focus == TrainingBlockFocus.deload) {
      return _BlockColours(semantic.irisSoft, semantic.iris);
    }
    return index.isEven
        ? _BlockColours(semantic.blueText, cs.surfaceContainerLowest)
        : _BlockColours(cs.primary, cs.onPrimary);
  }
}

class _DistributionBar extends StatelessWidget {
  const _DistributionBar({required this.blocks, required this.starts});

  final List<ProgrammeTrainingBlockDraft> blocks;
  final List<int> starts;

  @override
  Widget build(BuildContext context) {
    final total = blocks.fold<int>(0, (sum, b) => sum + b.weekCount);
    const outer = Radius.circular(AppProgrammeV2Tokens.blockBarRadius);
    const inner = Radius.circular(AppProgrammeV2Tokens.blockInnerRadius);
    return Semantics(
      label: ProgrammeBuilderStrings.barSemantics(total, blocks.length),
      excludeSemantics: true,
      child: SizedBox(
        key: const ValueKey('programme_block_bar'),
        height: AppProgrammeV2Tokens.blockBar,
        child: Row(
          children: [
            for (var i = 0; i < blocks.length; i++) ...[
              if (i > 0)
                const SizedBox(width: AppProgrammeV2Tokens.blockBarGap),
              Expanded(
                flex: blocks[i].weekCount,
                child: Builder(
                  builder: (context) {
                    final colours = _BlockColours.of(context, blocks[i], i);
                    return Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: colours.bar,
                        borderRadius: BorderRadius.horizontal(
                          left: i == 0 ? outer : inner,
                          right: i == blocks.length - 1 ? outer : inner,
                        ),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.xxs,
                          ),
                          child: Text(
                            ProgrammeBuilderStrings.barLabel(
                              starts[i],
                              starts[i] + blocks[i].weekCount - 1,
                            ),
                            style: AppTextStyles.labelSm.copyWith(
                              fontSize: AppFontSizes.xs,
                              fontWeight: FontWeight.w600,
                              color: colours.label,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CollapsedBlockRow extends StatelessWidget {
  const _CollapsedBlockRow({
    super.key,
    required this.block,
    required this.number,
    required this.firstWeek,
    required this.colour,
    required this.onTap,
  });

  final ProgrammeTrainingBlockDraft block;
  final int number;
  final int firstWeek;
  final Color colour;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final range = AppStrings.trainingBlockWeekRange(
      firstWeek,
      firstWeek + block.weekCount - 1,
    );
    return ProgrammeCard(
      key: ValueKey('training_block_row_${block.id}'),
      radius: AppProgrammeV2Tokens.rowRadius,
      padding: const EdgeInsets.symmetric(
        horizontal: AppProgrammeV2Tokens.cardPadding,
        vertical: AppProgrammeV2Tokens.cardVertical,
      ),
      onTap: onTap,
      child: Semantics(
        button: true,
        expanded: false,
        child: Row(
          children: [
            Container(
              width: AppProgrammeV2Tokens.blockSwatchWidth,
              height: AppProgrammeV2Tokens.blockSwatchHeight,
              decoration: BoxDecoration(
                color: colour,
                borderRadius: BorderRadius.circular(
                  AppProgrammeV2Tokens.blockSwatchRadius,
                ),
              ),
            ),
            AppWhiteSpace.wMd,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ProgrammeBuilderStrings.blockTitle(number, block.name),
                    style: AppTextStyles.bodyMd.copyWith(
                      fontWeight: FontWeight.w600,
                      color: cs.onSurface,
                    ),
                  ),
                  AppWhiteSpace.hXxs,
                  Text(
                    ProgrammeBuilderStrings.blockMeta(
                      range,
                      block.focus.label,
                      block.trainingDays.length,
                    ),
                    key: ValueKey('training_block_range_${block.id}'),
                    style: AppTextStyles.labelSm.copyWith(
                      fontWeight: FontWeight.w400,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            SvgPicture.asset(
              OutlinedSvgAssets.chevronDown,
              width: AppSizing.iconSm,
              height: AppSizing.iconSm,
              colorFilter: ColorFilter.mode(
                cs.onSurfaceVariant,
                BlendMode.srcIn,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OpenBlockCard extends StatelessWidget {
  const _OpenBlockCard({
    super.key,
    required this.block,
    required this.number,
    required this.firstWeek,
    required this.onUpdate,
    required this.onResize,
    required this.onRemove,
    required this.onToggleTrainingDay,
  });

  final ProgrammeTrainingBlockDraft block;
  final int number;
  final int firstWeek;
  final void Function(
    String id, {
    String? name,
    TrainingBlockFocus? focus,
    String? progressionNotes,
  })
  onUpdate;
  final void Function(ProgrammeTrainingBlockDraft block, int weeks) onResize;
  final ValueChanged<ProgrammeTrainingBlockDraft> onRemove;
  final void Function(ProgrammeTrainingBlockDraft block, TrainingDay day)
  onToggleTrainingDay;

  InputDecoration _decoration(BuildContext context, {String? hint}) {
    final semantic = context.semanticColors;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(
        AppProgrammeV2Tokens.smallFieldRadius,
      ),
      borderSide: BorderSide(color: semantic.line),
    );
    return InputDecoration(
      isDense: true,
      filled: true,
      fillColor: context.colorScheme.surface,
      hintText: hint,
      hintStyle: AppTextStyles.bodySm.copyWith(
        color: context.colorScheme.onSurfaceVariant,
      ),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.controlGap,
        vertical: AppSpacing.compact,
      ),
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: BorderSide(
          color: semantic.blueText,
          width: AppProgrammeV2Tokens.openBorder,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final semantic = context.semanticColors;
    final range = AppStrings.trainingBlockWeekRange(
      firstWeek,
      firstWeek + block.weekCount - 1,
    );
    return ProgrammeCard(
      highlighted: true,
      radius: AppProgrammeV2Tokens.openRadius,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  ProgrammeBuilderStrings.blockHeader(number, range),
                  key: ValueKey('training_block_range_${block.id}'),
                  style: AppTextStyles.labelSm.copyWith(
                    fontWeight: FontWeight.w600,
                    color: semantic.blueText,
                  ),
                ),
              ),
              IconButton(
                key: ValueKey('training_block_remove_${block.id}'),
                tooltip: AppStrings.removeTrainingBlock,
                onPressed: () => onRemove(block),
                icon: SvgPicture.asset(
                  OutlinedSvgAssets.xMark,
                  width: AppSizing.iconSm,
                  height: AppSizing.iconSm,
                  colorFilter: ColorFilter.mode(
                    cs.onSurfaceVariant,
                    BlendMode.srcIn,
                  ),
                ),
              ),
            ],
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const ProgrammeFieldLabel(
                      ProgrammeBuilderStrings.blockName,
                      small: true,
                    ),
                    AppWhiteSpace.hXs,
                    SizedBox(
                      height: AppProgrammeV2Tokens.smallFieldHeight,
                      child: TextFormField(
                        key: ValueKey('training_block_name_${block.id}'),
                        initialValue: block.name,
                        textCapitalization: TextCapitalization.words,
                        style: AppTextStyles.bodyMd.copyWith(
                          fontWeight: FontWeight.w600,
                          color: cs.onSurface,
                        ),
                        expands: true,
                        maxLines: null,
                        textAlignVertical: TextAlignVertical.center,
                        decoration: _decoration(
                          context,
                          hint: ProgrammeBuilderStrings.blockNameHint,
                        ),
                        onChanged: (value) => onUpdate(block.id, name: value),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.compact),
              SizedBox(
                width: AppProgrammeV2Tokens.blockLengthWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const ProgrammeFieldLabel(
                      ProgrammeBuilderStrings.length,
                      small: true,
                    ),
                    AppWhiteSpace.hXs,
                    Container(
                      height: AppProgrammeV2Tokens.smallFieldHeight,
                      decoration: BoxDecoration(
                        color: cs.surface,
                        borderRadius: BorderRadius.circular(
                          AppProgrammeV2Tokens.smallFieldRadius,
                        ),
                        border: Border.all(color: semantic.line),
                      ),
                      child: Row(
                        children: [
                          ProgrammeRoundButton(
                            key: ValueKey(
                              'training_block_decrease_${block.id}',
                            ),
                            plus: false,
                            outlined: false,
                            size: AppProgrammeV2Tokens.stepperSmall,
                            tooltip: AppStrings.decreaseBlockWeeks,
                            onPressed: block.weekCount > 1
                                ? () => onResize(block, block.weekCount - 1)
                                : null,
                          ),
                          Expanded(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                ProgrammeBuilderStrings.blockLength(
                                  block.weekCount,
                                ),
                                semanticsLabel:
                                    AppStrings.programmeDurationWeeks(
                                      block.weekCount,
                                    ),
                                style: AppTextStyles.bodyMd.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: cs.onSurface,
                                ),
                              ),
                            ),
                          ),
                          ProgrammeRoundButton(
                            key: ValueKey(
                              'training_block_increase_${block.id}',
                            ),
                            plus: true,
                            outlined: false,
                            size: AppProgrammeV2Tokens.stepperSmall,
                            tooltip: AppStrings.increaseBlockWeeks,
                            onPressed: () =>
                                onResize(block, block.weekCount + 1),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          AppWhiteSpace.hMd,
          const ProgrammeFieldLabel(
            ProgrammeBuilderStrings.trainingFocus,
            small: true,
          ),
          AppWhiteSpace.hSnug,
          Wrap(
            spacing: AppSpacing.snug,
            runSpacing: AppSpacing.xxs,
            children: [
              for (final focus in TrainingBlockFocus.values)
                ProgrammeChoiceChip(
                  key: ValueKey(
                    'training_block_focus_${block.id}_${focus.name}',
                  ),
                  label: focus.label,
                  selected: block.focus == focus,
                  onTap: () => onUpdate(block.id, focus: focus),
                ),
            ],
          ),
          AppWhiteSpace.hMd,
          const ProgrammeFieldLabel(
            ProgrammeBuilderStrings.trainingDays,
            suffix: ProgrammeBuilderStrings.optional,
            small: true,
          ),
          AppWhiteSpace.hSnug,
          Row(
            children: [
              for (final day in TrainingDay.values) ...[
                if (day.index > 0) AppWhiteSpace.wXs,
                Expanded(
                  child: _DayCell(
                    key: ValueKey('training_block_day_${block.id}_${day.name}'),
                    day: day,
                    on: block.trainingDays.contains(day),
                    onTap: () => onToggleTrainingDay(block, day),
                  ),
                ),
              ],
            ],
          ),
          AppWhiteSpace.hMd,
          const ProgrammeFieldLabel(
            ProgrammeBuilderStrings.progressionNotes,
            small: true,
          ),
          AppWhiteSpace.hXs,
          TextFormField(
            key: ValueKey('training_block_notes_${block.id}'),
            initialValue: block.progressionNotes,
            minLines: 2,
            maxLines: 4,
            style: AppTextStyles.bodySm.copyWith(color: cs.onSurface),
            decoration: _decoration(
              context,
              hint: ProgrammeBuilderStrings.progressionHint,
            ),
            onChanged: (value) => onUpdate(block.id, progressionNotes: value),
          ),
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    super.key,
    required this.day,
    required this.on,
    required this.onTap,
  });

  final TrainingDay day;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return Semantics(
      button: true,
      toggled: on,
      label: day.fullDisplayLabel,
      excludeSemantics: true,
      child: Material(
        color: on ? cs.onSurface : context.semanticColors.surface2,
        borderRadius: BorderRadius.circular(AppProgrammeV2Tokens.dayCellRadius),
        child: InkWell(
          borderRadius: BorderRadius.circular(
            AppProgrammeV2Tokens.dayCellRadius,
          ),
          onTap: onTap,
          child: SizedBox(
            height: AppProgrammeV2Tokens.dayCell,
            child: Center(
              child: Text(
                ProgrammeBuilderStrings.dayInitials[day.index],
                style: AppTextStyles.labelSm.copyWith(
                  fontWeight: FontWeight.w600,
                  color: on ? cs.surface : cs.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

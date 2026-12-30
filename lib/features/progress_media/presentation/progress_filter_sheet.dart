import 'package:aedify/features/progress_media/application/progress_gallery_providers.dart';
import 'package:aedify/features/progress_media/domain/progress_checkins.dart';
import 'package:aedify/features/progress_media/domain/progress_gallery.dart';
import 'package:aedify/features/progress_media/domain/progress_media.dart';
import 'package:aedify/features/progress_media/presentation/progress_checkin_widgets.dart';
import 'package:aedify/features/progress_media/presentation/progress_photo_components.dart';
import 'package:aedify/features/progress_media/progress_strings.dart';
import 'package:aedify/shared/components/app_sheet_panel.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Media type, view and date filters for the check-ins timeline. Returns the
/// chosen filter on "Show N check-ins"; nothing is saved.
class ProgressFilterSheet extends ConsumerStatefulWidget {
  const ProgressFilterSheet({
    super.key,
    required this.initial,
    required this.now,
  });
  final ProgressGalleryFilter initial;
  final DateTime now;

  @override
  ConsumerState<ProgressFilterSheet> createState() =>
      _ProgressFilterSheetState();
}

class _ProgressFilterSheetState extends ConsumerState<ProgressFilterSheet> {
  late ProgressGalleryFilter _draft = widget.initial;

  void _set({
    ProgressMediaType? type,
    ProgressMediaPose? pose,
    DateTime? from,
    DateTime? through,
    bool setType = false,
    bool setPose = false,
    bool setDates = false,
  }) => setState(
    () => _draft = ProgressGalleryFilter(
      type: setType ? type : _draft.type,
      pose: setPose ? pose : _draft.pose,
      from: setDates ? from : _draft.from,
      through: setDates ? through : _draft.through,
    ),
  );

  Future<void> _pick({required bool start}) async {
    final today = DateTime(widget.now.year, widget.now.month, widget.now.day);
    final current = start ? _draft.from : _draft.through;
    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime(today.year - 20),
      lastDate: today,
      initialDate: current ?? today,
    );
    if (!mounted || picked == null) return;
    var from = start ? picked : _draft.from;
    var through = start ? _draft.through : picked;
    // Keep the range in order.
    if (from != null && through != null && from.isAfter(through)) {
      if (start) {
        through = from;
      } else {
        from = through;
      }
    }
    _set(from: from, through: through, setDates: true);
  }

  @override
  Widget build(BuildContext context) {
    final count = ref
        .watch(ProgressGalleryProviders.filteredProvider(_draft))
        .asData
        ?.value
        .length;
    final preset = ProgressDatePreset.matching(
      _draft.from,
      _draft.through,
      widget.now,
    );
    final heading = AppTextStyles.labelMd.copyWith(
      fontSize: AppFontSizes.sm,
      color: context.colorScheme.onSurface,
    );
    final large = ProgressCheckinFormat.largeText(context);
    final from = _DateField(
      key: const ValueKey('progress_filter_from'),
      label: ProgressStrings.from,
      date: _draft.from,
      now: widget.now,
      onTap: () => _pick(start: true),
    );
    final to = _DateField(
      key: const ValueKey('progress_filter_to'),
      label: ProgressStrings.to,
      date: _draft.through,
      now: widget.now,
      onTap: () => _pick(start: false),
    );
    return AppSheetPanel(
      key: const ValueKey('progress_filter_sheet'),
      title: ProgressStrings.filters,
      subtitle: ProgressStrings.filtersSubtitle,
      children: [
        _Group(
          title: ProgressStrings.mediaType,
          style: heading,
          child: _Options(
            columns: large ? 1 : 2,
            children: [
              for (final type in [null, ...ProgressMediaType.values])
                _Option(
                  key: ValueKey('progress_filter_type_${type?.name ?? 'all'}'),
                  label: ProgressCheckinFormat.type(type),
                  selected: _draft.type == type,
                  onTap: () => _set(type: type, setType: true),
                ),
            ],
          ),
        ),
        _Group(
          title: ProgressStrings.view,
          style: heading,
          child: _Options(
            columns: large ? 2 : 3,
            children: [
              for (final pose in [null, ...ProgressPhotoLabels.poses])
                _Option(
                  key: ValueKey('progress_filter_pose_${pose?.name ?? 'all'}'),
                  label: ProgressCheckinFormat.pose(pose),
                  selected: _draft.pose == pose,
                  onTap: () => _set(pose: pose, setPose: true),
                ),
            ],
          ),
        ),
        _Group(
          title: ProgressStrings.dateRange,
          style: heading,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: AppSpacing.snug,
                runSpacing: AppSpacing.snug,
                children: [
                  for (final option in ProgressDatePreset.values)
                    _Preset(
                      key: ValueKey('progress_filter_preset_${option.name}'),
                      label: ProgressFilterLabels.preset(option),
                      selected: preset == option,
                      onTap: () {
                        final range = option.range(widget.now);
                        _set(
                          from: range?.from,
                          through: range?.through,
                          setDates: true,
                        );
                      },
                    ),
                ],
              ),
              const SizedBox(height: AppCheckinTokens.gap),
              if (large)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    from,
                    const SizedBox(height: AppCheckinTokens.gap),
                    to,
                  ],
                )
              else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: from),
                    const SizedBox(width: AppCheckinTokens.gap),
                    Expanded(child: to),
                  ],
                ),
            ],
          ),
        ),
        Row(
          children: [
            FilledButton(
              key: const ValueKey('progress_filter_clear'),
              style: AppPillButtons.secondary(context).copyWith(
                minimumSize: const WidgetStatePropertyAll(
                  Size(
                    AppSizing.minTouchTarget,
                    AppStatsTokens.primaryButtonHeight,
                  ),
                ),
              ),
              onPressed: () =>
                  setState(() => _draft = const ProgressGalleryFilter()),
              child: const Text(ProgressStrings.clearFilters),
            ),
            const SizedBox(width: AppSpacing.compact),
            Expanded(
              child: FilledButton(
                key: const ValueKey('progress_filter_apply'),
                style: AppPillButtons.primary(context),
                onPressed: count == null ? null : () => context.pop(_draft),
                child: Text(
                  ProgressStrings.showCount(count ?? 0),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.title, required this.style, required this.child});
  final String title;
  final TextStyle style;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(header: true, child: Text(title, style: style)),
      const SizedBox(height: AppCheckinTokens.gap),
      child,
    ],
  );
}

class _Options extends StatelessWidget {
  const _Options({required this.columns, required this.children});
  final int columns;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const gap = AppSpacing.snug;
      final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final child in children) SizedBox(width: width, child: child),
        ],
      );
    },
  );
}

class _Option extends StatelessWidget {
  const _Option({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      button: true,
      child: Material(
        color: selected ? cs.primary : cs.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppCheckinTokens.optionRadius),
          side: selected
              ? BorderSide.none
              : BorderSide(color: context.semanticColors.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppCheckinTokens.optionHeight,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xs,
                vertical: AppSpacing.xs,
              ),
              child: Center(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.labelMd.copyWith(
                    fontSize: AppFontSizes.sm,
                    color: selected ? cs.onPrimary : cs.onSurface,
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

class _Preset extends StatelessWidget {
  const _Preset({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? cs.onSurface : Colors.transparent,
        shape: StadiumBorder(
          side: selected
              ? BorderSide.none
              : BorderSide(color: context.semanticColors.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppCheckinTokens.presetHeight,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.compact,
                vertical: AppSpacing.xs,
              ),
              child: Text(
                label,
                style: AppTextStyles.labelSm.copyWith(
                  fontWeight: FontWeight.w500,
                  color: selected ? cs.surface : cs.onSurface,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({
    super.key,
    required this.label,
    required this.date,
    required this.now,
    required this.onTap,
  });
  final String label;
  final DateTime? date;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final value = date == null
        ? ProgressStrings.anyDate
        : ProgressCheckinFormat.dayWithYear(date!);
    return Semantics(
      button: true,
      label: '$label $value',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            label,
            style: AppTextStyles.labelXs.copyWith(
              fontSize: AppFontSizes.xs,
              color: cs.onSurfaceVariant,
            ),
          ),
          AppWhiteSpace.hXs,
          Material(
            color: cs.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(
                AppCheckinTokens.optionRadius,
              ),
              side: BorderSide(color: context.semanticColors.line),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppCheckinTokens.dateFieldHeight,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.compact,
                    vertical: AppSpacing.xs,
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      value,
                      style: AppTextStyles.labelMd.copyWith(
                        color: cs.onSurface,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:aedify/features/progress_media/application/progress_gallery_providers.dart';
import 'package:aedify/features/progress_media/application/progress_media_providers.dart';
import 'package:aedify/features/progress_media/application/progress_photo_providers.dart';
import 'package:aedify/features/progress_media/domain/progress_gallery.dart';
import 'package:aedify/features/progress_media/domain/progress_media.dart';
import 'package:aedify/features/progress_media/presentation/progress_checkin_widgets.dart';
import 'package:aedify/features/progress_media/presentation/progress_filter_sheet.dart';
import 'package:aedify/features/progress_media/presentation/progress_gallery_components.dart';
import 'package:aedify/features/progress_media/progress_strings.dart';
import 'package:aedify/shared/components/app_sheet_panel.dart';
import 'package:aedify/shared/constants/app_error_strings.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// "Your check-ins": baseline vs latest, next reminder, a filterable
/// timeline and a new check-in. Storage now lives in Settings and on each
/// check-in's page.
class ProgressGalleryScreen extends ConsumerStatefulWidget {
  const ProgressGalleryScreen({super.key});
  @override
  ConsumerState<ProgressGalleryScreen> createState() =>
      _ProgressGalleryScreenState();
}

class _ProgressGalleryScreenState extends ConsumerState<ProgressGalleryScreen> {
  ProgressGalleryFilter _filter = const ProgressGalleryFilter();

  Future<void> _filters(DateTime now) async {
    final chosen = await AppSheetPanel.show<ProgressGalleryFilter>(
      context,
      ProgressFilterSheet(initial: _filter, now: now),
    );
    if (!mounted || chosen == null) return;
    setState(() => _filter = chosen);
  }

  @override
  Widget build(BuildContext context) {
    final timeline = ref.watch(ProgressMediaProviders.timelineProvider);
    final now = ref.watch(ProgressMediaProviders.clockProvider)();
    final unit =
        ref.watch(ProgressPhotoProviders.unitsProvider).asData?.value ??
        PreferredUnit.metric;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: timeline.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Column(
            children: [
              const _Header(),
              Expanded(
                child: Center(
                  child: ProgressGalleryMessage(
                    message: AppErrorStrings.progressMediaUnavailable,
                    retry: () =>
                        ref.invalidate(ProgressMediaProviders.timelineProvider),
                  ),
                ),
              ),
            ],
          ),
          data: (sessions) => _Body(
            sessions: sessions,
            filter: _filter,
            unit: unit,
            now: now,
            onFilters: () => _filters(now),
            onClear: () =>
                setState(() => _filter = const ProgressGalleryFilter()),
          ),
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({
    required this.sessions,
    required this.filter,
    required this.unit,
    required this.now,
    required this.onFilters,
    required this.onClear,
  });
  final List<ProgressMediaSession> sessions;
  final ProgressGalleryFilter filter;
  final PreferredUnit unit;
  final DateTime now;
  final VoidCallback onFilters;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final pair = sessions.length < 2
        ? null
        : ProgressComparisonPolicy.select(
                sessions,
                ProgressComparisonMode.baselineLatest,
              ) ??
              // No baseline marked: compare the oldest with the latest.
              (first: sessions.last.id, second: sessions.first.id);
    final children = <Widget>[
      const _Header(),
      if (sessions.isEmpty)
        const _Empty()
      else ...[
        if (pair != null)
          ProgressCompareCard(
            baselineId: pair.first,
            latestId: pair.second,
            unit: unit,
            now: now,
          )
        else
          Text(
            AppStrings.progressCompareNeedsTwo,
            style: AppTextStyles.bodySm.copyWith(
              color: context.colorScheme.onSurfaceVariant,
            ),
          ),
        ProgressReminderBanner(now: now),
        _Timeline(
          total: sessions.length,
          filter: filter,
          unit: unit,
          now: now,
          onFilters: onFilters,
          onClear: onClear,
        ),
      ],
      const _NewCheckin(),
    ];
    return ListView.separated(
      padding: EdgeInsets.only(
        left: AppSpacing.marginMobile,
        right: AppSpacing.marginMobile,
        top: AppSpacing.sm,
        bottom: AppSpacing.xl + MediaQuery.paddingOf(context).bottom,
      ),
      itemCount: children.length,
      separatorBuilder: (_, _) =>
          const SizedBox(height: AppCheckinTokens.sectionGap),
      itemBuilder: (_, i) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppProgressPhotoTokens.maxWidth,
          ),
          child: children[i],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final title = Semantics(
      header: true,
      child: Text(
        AppStrings.progressTimeline,
        style: AppTextStyles.titleLg.copyWith(
          fontFamily: AppTextStyles.interTight,
          color: context.colorScheme.onSurface,
        ),
      ),
    );
    final back = context.canPop()
        ? ProgressHeaderButton(
            key: const ValueKey('progress_back'),
            asset: OutlinedSvgAssets.chevronLeft,
            tooltip: ProgressStrings.back,
            onPressed: () => context.pop(),
          )
        : null;
    final reminders = ProgressHeaderButton(
      key: const ValueKey('progress_reminders'),
      asset: OutlinedSvgAssets.bell,
      tooltip: ProgressStrings.reminderSettings,
      onPressed: () => context.pushNamed(AppRoutes.progressReminders().name),
    );
    // Large text: the title gets its own line so it never breaks mid-word.
    if (ProgressCheckinFormat.largeText(context)) {
      return Padding(
        padding: const EdgeInsets.only(top: AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [?back, const Spacer(), reminders]),
            AppWhiteSpace.hSm,
            title,
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Row(
        children: [
          if (back != null) ...[
            back,
            const SizedBox(width: AppSpacing.compact),
          ],
          Expanded(child: title),
          const SizedBox(width: AppSpacing.compact),
          reminders,
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        AppStrings.progressEmpty,
        style: AppTextStyles.titleMd.copyWith(
          fontFamily: AppTextStyles.interTight,
          color: context.colorScheme.onSurface,
        ),
      ),
      AppWhiteSpace.hSm,
      Text(
        AppStrings.progressEmptyHint,
        style: AppTextStyles.bodyMd.copyWith(
          color: context.colorScheme.onSurfaceVariant,
        ),
      ),
    ],
  );
}

class _Timeline extends ConsumerWidget {
  const _Timeline({
    required this.total,
    required this.filter,
    required this.unit,
    required this.now,
    required this.onFilters,
    required this.onClear,
  });
  final int total;
  final ProgressGalleryFilter filter;
  final PreferredUnit unit;
  final DateTime now;
  final VoidCallback onFilters;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = context.colorScheme;
    final provider = ProgressGalleryProviders.filteredProvider(filter);
    final shown = ref.watch(provider);
    final caption = AppTextStyles.labelSm.copyWith(
      fontWeight: FontWeight.w400,
      color: cs.onSurfaceVariant,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: AppSpacing.sm,
          children: [
            Semantics(
              header: true,
              child: Text(
                ProgressStrings.timeline,
                style: AppTextStyles.titleMd.copyWith(
                  fontFamily: AppTextStyles.interTight,
                  color: cs.onSurface,
                ),
              ),
            ),
            Text(
              ProgressStrings.countOf(
                shown.asData?.value.length ?? total,
                total,
              ),
              key: const ValueKey('progress_count'),
              style: caption.copyWith(fontFamily: AppTextStyles.interTight),
            ),
          ],
        ),
        const SizedBox(height: AppCheckinTokens.gap),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: Row(
            children: [
              ProgressFilterChip(
                key: const ValueKey('progress_filter_type'),
                label: ProgressStrings.type,
                value: ProgressCheckinFormat.type(filter.type),
                active: filter.type != null,
                onTap: onFilters,
              ),
              const SizedBox(width: AppSpacing.snug),
              ProgressFilterChip(
                key: const ValueKey('progress_filter_view'),
                label: ProgressStrings.view,
                value: ProgressCheckinFormat.pose(filter.pose),
                active: filter.pose != null,
                onTap: onFilters,
              ),
              const SizedBox(width: AppSpacing.snug),
              ProgressFilterChip(
                key: const ValueKey('progress_filter_date'),
                label: ProgressStrings.date,
                value: ProgressFilterLabels.date(filter, now),
                active: filter.from != null || filter.through != null,
                onTap: onFilters,
              ),
            ],
          ),
        ),
        if (filter.isActive) ...[
          AppWhiteSpace.hXs,
          Row(
            children: [
              Expanded(
                child: Text(
                  ProgressFilterLabels.showing(filter, now),
                  style: caption.copyWith(fontSize: AppFontSizes.xs),
                ),
              ),
              TextButton(
                key: const ValueKey('progress_clear_filters'),
                onPressed: onClear,
                child: const Text(ProgressStrings.clearFilters),
              ),
            ],
          ),
        ],
        const SizedBox(height: AppCheckinTokens.gap),
        shown.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (_, _) => ProgressGalleryMessage(
            message: AppErrorStrings.progressMediaUnavailable,
            retry: () {
              ref.invalidate(ProgressMediaProviders.timelineProvider);
              ref.invalidate(provider);
            },
          ),
          data: (sessions) => sessions.isEmpty
              ? ProgressGalleryMessage(message: AppStrings.progressNoMatches)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, session) in sessions.indexed) ...[
                      if (i > 0) const SizedBox(height: AppCheckinTokens.gap),
                      ProgressCheckinRow(
                        session: session,
                        unit: unit,
                        now: now,
                      ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

class _NewCheckin extends StatelessWidget {
  const _NewCheckin();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FilledButton(
        key: const ValueKey('progress_new'),
        style: AppPillButtons.primary(context).copyWith(
          minimumSize: const WidgetStatePropertyAll(
            Size.fromHeight(AppCheckinTokens.newButtonHeight),
          ),
          textStyle: WidgetStatePropertyAll(
            AppTextStyles.labelMd.copyWith(fontSize: AppFontSizes.md),
          ),
        ),
        onPressed: () => context.pushNamed(AppRoutes.progressCapture().name),
        child: const Text(AppStrings.progressNewSession),
      ),
      const SizedBox(height: AppSpacing.compact),
      Text(
        AppStrings.progressLocal,
        textAlign: TextAlign.center,
        style: AppTextStyles.labelSm.copyWith(
          fontWeight: FontWeight.w400,
          color: context.colorScheme.onSurfaceVariant,
        ),
      ),
    ],
  );
}

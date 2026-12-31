import 'package:aedify/features/analytics/domain/analytics_view_data.dart';
import 'package:aedify/features/analytics/presentation/widgets/analytics_components.dart';
import 'package:aedify/features/analytics/stats_strings.dart';
import 'package:aedify/features/bodymap/application/bodymap_body_provider.dart';
import 'package:aedify/features/bodymap/domain/bodymap_view_side.dart';
import 'package:aedify/features/bodymap/presentation/widgets/bodymap_figure.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Muscles trained in the range, on the front and back of the body. Those with
/// at least half the sets of the most-trained muscle get the stronger colour.
class StatsMusclesCard extends ConsumerWidget {
  const StatsMusclesCard({super.key, required this.data, required this.range});

  final AnalyticsViewData data;
  final AnalyticsRange range;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sorted = data.muscleSets.entries.toList()
      ..sort((a, b) {
        final bySets = b.value.compareTo(a.value);
        return bySets != 0 ? bySets : a.key.index.compareTo(b.key.index);
      });
    if (sorted.isEmpty) return const SizedBox.shrink();
    final most = sorted.first.value;
    final primary = {
      for (final entry in sorted)
        if (entry.value * 2 >= most) entry.key,
    };
    final secondary = data.muscleSets.keys.toSet().difference(primary);
    final body = ref.watch(BodymapBodyProvider.body);
    return AnalyticsPanel(
      key: const ValueKey('stats_muscles'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AnalyticsSectionTitle(
            StatsStrings.musclesTrained,
            trailing: AnalyticsCaption(StatsStrings.rangeTitle(range)),
          ),
          const SizedBox(height: AppStatsTokens.cardGap),
          ExcludeSemantics(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (final side in BodymapViewSide.values)
                  Flexible(
                    child: BodymapFigure(
                      side: side,
                      body: body,
                      primary: primary,
                      secondary: secondary,
                      height: AppStatsTokens.muscleFigureHeight,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppStatsTokens.cardGap),
          AnalyticsCaption(
            [
              for (final entry in sorted)
                StatsStrings.muscleSets(entry.key.label, entry.value),
            ].join(' · '),
          ),
          AppWhiteSpace.hXs,
          const AnalyticsCaption(StatsStrings.musclesHint),
        ],
      ),
    );
  }
}

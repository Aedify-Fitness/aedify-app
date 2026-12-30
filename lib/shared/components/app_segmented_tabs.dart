import 'package:aedify/shared/components/app_word_fit_text.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';

/// v2 pill segmented control on `surface2`; the selected segment is raised.
///
/// Segments stack vertically when large text would not fit side by side.
class AppSegmentedTabs extends StatelessWidget {
  const AppSegmentedTabs({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
    this.keyPrefix = 'segment',
    this.height = AppSegmentedTabsTokens.height,
  });

  final List<String> labels;

  /// -1 selects nothing.
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  /// Each segment gets `ValueKey('${keyPrefix}_$index')`.
  final String keyPrefix;
  final double height;

  static bool _stacked(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(AppFontSizes.sm) >
      AppFontSizes.sm * AppSegmentedTabsTokens.largeTextScale;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final stacked = _stacked(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.semanticColors.surface2,
        borderRadius: BorderRadius.circular(
          stacked ? AppRadius.card : AppRadius.full,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSegmentedTabsTokens.padding),
        child: IntrinsicHeight(
          child: Flex(
            direction: stacked ? Axis.vertical : Axis.horizontal,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, label) in labels.indexed)
                Flexible(
                  fit: stacked ? FlexFit.loose : FlexFit.tight,
                  child: Semantics(
                    key: ValueKey('${keyPrefix}_$index'),
                    selected: index == selectedIndex,
                    button: true,
                    inMutuallyExclusiveGroup: true,
                    child: Material(
                      color: index == selectedIndex
                          ? cs.surfaceContainerLowest
                          : Colors.transparent,
                      shape: const StadiumBorder(),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => onSelected(index),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(minHeight: height),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: AppSpacing.xs,
                            ),
                            child: Center(
                              child: AppWordFitText(
                                label,
                                textAlign: TextAlign.center,
                                style: AppTextStyles.labelMd.copyWith(
                                  fontSize: AppFontSizes.sm,
                                  fontWeight: FontWeight.w600,
                                  color: index == selectedIndex
                                      ? cs.onSurface
                                      : cs.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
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

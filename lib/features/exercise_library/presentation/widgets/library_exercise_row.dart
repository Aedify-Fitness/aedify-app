import 'package:aedify/features/exercise_library/domain/exercise_list_item.dart';
import 'package:aedify/features/exercise_library/presentation/library_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/constants/svg_assets_solid.dart';
import 'package:aedify/shared/domain/equipment_tag.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// v2 Library row: equipment tile, name, short meta, favourite star; rows are
/// separated by a hairline.
class LibraryExerciseRow extends StatelessWidget {
  const LibraryExerciseRow({
    super.key,
    required this.item,
    required this.onTap,
    required this.onFavorite,
  });

  final ExerciseListItem item;
  final VoidCallback onTap;
  final VoidCallback onFavorite;

  static String _words(String value) => value
      .replaceAll('_', ' ')
      .split(' ')
      .where((word) => word.isNotEmpty)
      .join(' ');

  static String _capitalised(String value) =>
      value.isEmpty ? value : '${value[0].toUpperCase()}${value.substring(1)}';

  static String meta(ExerciseListItem item) {
    final equipment = item.equipment;
    final muscle = item.muscleGroups.isEmpty
        ? ''
        : item.muscleGroups.first.label.toLowerCase();
    return _capitalised(
      LibraryStrings.meta([
        if (equipment != null) _words(equipment.dbValue),
        muscle,
        if (item.difficulty case final difficulty?) difficulty.dbValue,
        if (item.isCustom) LibraryStrings.custom.toLowerCase(),
      ]),
    );
  }

  static String icon(EquipmentTag? equipment) => switch (equipment) {
    EquipmentTag.dumbbell ||
    EquipmentTag.kettlebell ||
    EquipmentTag.medicineBall => OutlinedSvgAssets.equipmentDumbbell,
    EquipmentTag.cable ||
    EquipmentTag.machine ||
    EquipmentTag.bands ||
    EquipmentTag.trx ||
    EquipmentTag.vitruvian ||
    EquipmentTag.cardioMachine => OutlinedSvgAssets.equipmentCable,
    EquipmentTag.bodyweight ||
    EquipmentTag.pullUpBar ||
    EquipmentTag.bosuBall => OutlinedSvgAssets.bodyFigure,
    _ => OutlinedSvgAssets.equipmentBarbell,
  };

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final semantic = context.semanticColors;
    final favouriteColor = item.isFavorite
        ? semantic.ember
        : cs.onSurfaceVariant;
    return DecoratedBox(
      key: ValueKey('library_exercise_${item.id}'),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: semantic.line)),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: AppLibraryTokens.rowVertical,
          ),
          child: Row(
            children: [
              ExcludeSemantics(
                child: Container(
                  width: AppLibraryTokens.rowTileSize,
                  height: AppLibraryTokens.rowTileSize,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: semantic.surface2,
                    borderRadius: BorderRadius.circular(
                      AppLibraryTokens.rowTileRadius,
                    ),
                  ),
                  child: SvgPicture.asset(
                    icon(item.equipment),
                    width: AppLibraryTokens.rowTileIconSize,
                    height: AppLibraryTokens.rowTileIconSize,
                    colorFilter: ColorFilter.mode(
                      cs.onSurfaceVariant,
                      BlendMode.srcIn,
                    ),
                  ),
                ),
              ),
              AppWhiteSpace.wControlGap,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: AppTextStyles.labelMd.copyWith(
                        color: cs.onSurface,
                      ),
                    ),
                    AppWhiteSpace.custom(height: AppLibraryTokens.rowTextGap),
                    Text(
                      meta(item),
                      style: AppTextStyles.labelSm.copyWith(
                        color: cs.onSurfaceVariant,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                key: ValueKey('library_favorite_${item.id}'),
                tooltip: item.isFavorite
                    ? LibraryStrings.removeFavourite
                    : LibraryStrings.addFavourite,
                isSelected: item.isFavorite,
                onPressed: onFavorite,
                style: IconButton.styleFrom(
                  fixedSize: const Size.square(AppSizing.minTouchTarget),
                ),
                icon: SvgPicture.asset(
                  item.isFavorite
                      ? SolidSvgAssets.star
                      : OutlinedSvgAssets.star,
                  width: AppLibraryTokens.favoriteIconSize,
                  height: AppLibraryTokens.favoriteIconSize,
                  colorFilter: ColorFilter.mode(
                    favouriteColor,
                    BlendMode.srcIn,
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

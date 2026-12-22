import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

/// Colour of the dialog's icon tile.
enum AppDialogTone {
  /// Accent tile: entering a value (bodyweight, measurement, publish).
  accent,

  /// Iris-soft tile: neutral confirmations (archive, add week, recover).
  iris,

  /// Ember-soft tile: destructive confirmations (delete, discard, cancel).
  ember,
}

/// How an [AppDialogAction] is drawn.
enum AppDialogActionStyle {
  /// Full-width accent pill (52 px).
  primary,

  /// Full-width ember pill (52 px) for destructive actions.
  destructive,

  /// Full-width surface-2 pill (48 px).
  secondary,

  /// Plain text button, for a rare third option.
  quiet,
}

/// One button in an [AppDialog]. Actions stack top to bottom in list order.
class AppDialogAction {
  const AppDialogAction({
    required this.label,
    required this.onPressed,
    this.style = AppDialogActionStyle.secondary,
    this.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppDialogActionStyle style;
  final Key? key;
}

/// v2 dialog (design: Dlg*): an icon tile, a title, an optional message and
/// body, then full-width stacked actions. Scrolls when text is large.
class AppDialog extends StatelessWidget {
  const AppDialog({
    super.key,
    required this.icon,
    required this.title,
    this.tone = AppDialogTone.accent,
    this.message,
    this.body,
    this.actions = const [],
  });

  /// Outlined SVG asset shown in the tile.
  final String icon;
  final String title;
  final AppDialogTone tone;
  final String? message;

  /// Extra content under the message (inputs, chips, error text).
  final Widget? body;
  final List<AppDialogAction> actions;

  /// Two-button confirmation. Resolves `true` only when [confirmLabel] is
  /// tapped; Cancel and tapping outside resolve `false`.
  static Future<bool> confirm(
    BuildContext context, {
    required String icon,
    required String title,
    required String confirmLabel,
    String? message,
    AppDialogTone tone = AppDialogTone.iris,
    bool destructive = false,
    String cancelLabel = AppStrings.cancel,
    Key? confirmKey,
    Key? cancelKey,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AppDialog(
        icon: icon,
        tone: tone,
        title: title,
        message: message,
        actions: [
          AppDialogAction(
            key: confirmKey,
            label: confirmLabel,
            style: destructive
                ? AppDialogActionStyle.destructive
                : AppDialogActionStyle.primary,
            onPressed: () => dialogContext.pop(true),
          ),
          AppDialogAction(
            key: cancelKey,
            label: cancelLabel,
            onPressed: () => dialogContext.pop(false),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final semantic = context.semanticColors;
    final (tileColor, iconColor) = switch (tone) {
      AppDialogTone.accent => (cs.primary, cs.onPrimary),
      AppDialogTone.iris => (semantic.irisSoft, semantic.iris),
      AppDialogTone.ember => (semantic.emberSoft, semantic.ember),
    };
    return Dialog(
      backgroundColor: cs.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(AppDialogTokens.inset),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDialogTokens.radius),
        side: BorderSide(color: semantic.line),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppDialogTokens.maxWidth),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppDialogTokens.padding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Container(
                  width: AppDialogTokens.iconSize,
                  height: AppDialogTokens.iconSize,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: tileColor,
                    borderRadius: BorderRadius.circular(
                      AppDialogTokens.iconRadius,
                    ),
                  ),
                  child: SvgPicture.asset(
                    icon,
                    width: AppSizing.iconMd,
                    height: AppSizing.iconMd,
                    colorFilter: ColorFilter.mode(iconColor, BlendMode.srcIn),
                  ),
                ),
              ),
              const SizedBox(height: AppDialogTokens.sectionGap),
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: AppTextStyles.headlineMd.copyWith(color: cs.onSurface),
                ),
              ),
              if (message case final text? when text.isNotEmpty) ...[
                const SizedBox(height: AppDialogTokens.titleGap),
                Text(
                  text,
                  style: AppTextStyles.bodyMd.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ],
              if (body case final content?) ...[
                const SizedBox(height: AppDialogTokens.sectionGap),
                content,
              ],
              if (actions.isNotEmpty) ...[
                const SizedBox(
                  height:
                      AppDialogTokens.sectionGap +
                      AppDialogTokens.actionsTopGap,
                ),
                for (var i = 0; i < actions.length; i++) ...[
                  if (i > 0) const SizedBox(height: AppDialogTokens.actionGap),
                  _ActionButton(action: actions[i]),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({required this.action});
  final AppDialogAction action;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final semantic = context.semanticColors;
    final label = Text(action.label, textAlign: TextAlign.center);
    if (action.style == AppDialogActionStyle.quiet) {
      return TextButton(
        key: action.key,
        style: TextButton.styleFrom(
          foregroundColor: cs.onSurfaceVariant,
          minimumSize: const Size.fromHeight(AppSizing.minTouchTarget),
          textStyle: AppTextStyles.labelMd,
        ),
        onPressed: action.onPressed,
        child: label,
      );
    }
    final (background, foreground, height) = switch (action.style) {
      AppDialogActionStyle.primary => (
        cs.primary,
        cs.onPrimary,
        AppDialogTokens.primaryHeight,
      ),
      AppDialogActionStyle.destructive => (
        semantic.ember,
        cs.surfaceContainerLowest,
        AppDialogTokens.primaryHeight,
      ),
      _ => (semantic.surface2, cs.onSurface, AppDialogTokens.secondaryHeight),
    };
    return FilledButton(
      key: action.key,
      style: FilledButton.styleFrom(
        backgroundColor: background,
        foregroundColor: foreground,
        minimumSize: Size.fromHeight(height),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.heroPadding,
          vertical: AppSpacing.compact,
        ),
        shape: const StadiumBorder(),
        textStyle: AppTextStyles.labelMd,
      ),
      onPressed: action.onPressed,
      child: label,
    );
  }
}

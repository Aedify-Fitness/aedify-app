import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/settings/application/byok_setup_controller.dart';
import 'package:aedify/features/settings/application/settings_summary_providers.dart';
import 'package:aedify/features/settings/domain/byok_config_view_data.dart';
import 'package:aedify/features/settings/domain/byok_edit_draft.dart';
import 'package:aedify/features/settings/domain/byok_model_option.dart';
import 'package:aedify/features/settings/domain/byok_provider_option.dart';
import 'package:aedify/shared/components/app_page_parts.dart';
import 'package:aedify/shared/components/app_sheet_panel.dart';
import 'package:aedify/shared/components/app_text_field.dart';
import 'package:aedify/shared/constants/app_error_strings.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/domain/ai_provider_name.dart';
import 'package:aedify/shared/domain/provider_validation_status.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

/// "Bring your own AI key" (design: Byok): saved providers, then the form.
class ByokSettingsScreen extends ConsumerWidget {
  const ByokSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stateAsync = ref.watch(AppProviders.byokSetupControllerProvider);
    void reload() =>
        ref.read(AppProviders.byokSetupControllerProvider.notifier).reload();

    return Scaffold(
      backgroundColor: context.colorScheme.surface,
      body: SafeArea(
        child: stateAsync.when(
          loading: () =>
              const _Shell(child: Center(child: CircularProgressIndicator())),
          error: (_, _) => _Shell(
            child: _ErrorView(
              message: AppErrorStrings.byokLoadFailedMessage,
              onRetry: reload,
            ),
          ),
          data: (state) {
            if (state.hasError && state.providerOptions.isEmpty) {
              return _Shell(
                child: _ErrorView(
                  message:
                      state.errorMessage ??
                      AppErrorStrings.byokLoadFailedMessage,
                  onRetry: reload,
                ),
              );
            }
            return _ByokContent(state: state);
          },
        ),
      ),
    );
  }
}

class _Shell extends StatelessWidget {
  const _Shell({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: AppAccountTokens.pagePadding,
      vertical: AppAccountTokens.pageTop,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AppPageHeader(title: AppStrings.byokSetup),
        Expanded(child: child),
      ],
    ),
  );
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset(
              OutlinedSvgAssets.exclamationCircle,
              width: AppSpacing.xxl,
              height: AppSpacing.xxl,
              colorFilter: ColorFilter.mode(
                context.colorScheme.error,
                BlendMode.srcIn,
              ),
            ),
            AppWhiteSpace.hMd,
            Text(
              message,
              style: AppTextStyles.bodyMd.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            AppWhiteSpace.hLg,
            FilledButton(
              onPressed: onRetry,
              child: const Text(AppStrings.retry),
            ),
          ],
        ),
      ),
    );
  }
}

class _ByokContent extends ConsumerWidget {
  const _ByokContent({required this.state});

  final ByokSetupState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = context.colorScheme;
    final controller = ref.read(
      AppProviders.byokSetupControllerProvider.notifier,
    );
    final draft = state.editDraft ?? const ByokEditDraft();
    final selectedProvider = state.providerOptions
        .where((option) => option.providerName == draft.providerName)
        .firstOrNull;
    final selectedModel = selectedProvider?.models
        .where((model) => model.id == draft.selectedModel)
        .firstOrNull;
    final busy = state.isSaving || state.isTesting;

    void openCapabilities(AiProviderName provider, String model) =>
        context.pushNamed(
          AppRoutes.providerCapabilities().name,
          pathParameters: {'provider': provider.dbValue, 'model': model},
        );

    Future<void> chooseModel() async {
      final option = selectedProvider;
      if (option == null) return;
      final picked = await AppSheetPanel.show<String>(
        context,
        _ModelPickerSheet(provider: option, selectedId: draft.selectedModel),
      );
      if (picked != null) {
        controller.updateDraft(draft.copyWith(selectedModel: picked));
      }
    }

    Future<void> confirmDelete(String configId) async {
      final confirmed = await showDialog<bool>(
        context: context,
        barrierColor: scheme.scrim,
        builder: (_) => const _DeleteKeyDialog(),
      );
      if (confirmed == true) await controller.deleteConfig(configId);
    }

    return ListView(
      padding: const EdgeInsets.symmetric(
        horizontal: AppAccountTokens.pagePadding,
        vertical: AppAccountTokens.pageTop,
      ),
      children: [
        const AppPageHeader(title: AppStrings.byokSetup),
        const SizedBox(height: AppAccountTokens.formGap),
        Text(
          AppStrings.byokIntro,
          style: AppTextStyles.bodyMd.copyWith(color: scheme.onSurfaceVariant),
        ),
        if (state.configs.isNotEmpty) ...[
          const SizedBox(height: AppAccountTokens.formGap),
          AppGroupCard(
            title: AppStrings.savedProviders,
            children: [
              for (final config in state.configs)
                _ConfigRow(
                  config: config,
                  modelName: _modelName(state.providerOptions, config),
                  onSetActive: () => controller.setActiveConfig(config.id),
                  onEdit: () => controller.updateDraft(
                    ByokEditDraft(
                      configId: config.id,
                      providerName: config.providerName,
                      selectedModel: config.selectedModel,
                      makeActive: config.isActive,
                    ),
                  ),
                  onCapabilities: config.selectedModel == null
                      ? null
                      : () => openCapabilities(
                          config.providerName,
                          config.selectedModel!,
                        ),
                  onDelete: () => confirmDelete(config.id),
                ),
            ],
          ),
        ],
        const SizedBox(height: AppAccountTokens.formGap),
        const _FieldLabel(AppStrings.provider),
        const SizedBox(height: AppAccountTokens.providerGap),
        if (state.providerOptions.isEmpty)
          const _InlineStatus(
            message: AppStrings.providerSetupRequired,
            isError: true,
          )
        else
          _ProviderGrid(
            options: state.providerOptions,
            selected: draft.providerName,
            onSelected: (option) => controller.updateDraft(
              draft.copyWith(
                providerName: option.providerName,
                selectedModel: option.models.firstOrNull?.id,
                clearSelectedModel: option.models.isEmpty,
                clearConfigId: draft.providerName != option.providerName,
                clearApiKey: draft.providerName != option.providerName,
              ),
            ),
          ),
        const SizedBox(height: AppAccountTokens.formGap),
        const _FieldLabel(AppStrings.model),
        const SizedBox(height: AppAccountTokens.fieldGap),
        if (selectedProvider != null && selectedProvider.models.isEmpty)
          const _InlineStatus(
            message: AppStrings.providerCapabilityUnavailable,
            isError: true,
          )
        else
          _ModelButton(
            model: selectedModel,
            onPressed: selectedProvider == null ? null : chooseModel,
          ),
        const SizedBox(height: AppAccountTokens.formGap),
        const _FieldLabel(AppStrings.apiKey),
        const SizedBox(height: AppAccountTokens.fieldGap),
        _ApiKeyField(
          value: draft.apiKey ?? '',
          onChanged: (value) =>
              controller.updateDraft(draft.copyWith(apiKey: value)),
        ),
        const SizedBox(height: AppAccountTokens.fieldGap),
        Text(
          AppStrings.byokKeyHelper,
          style: AppTextStyles.labelSm.copyWith(
            fontWeight: FontWeight.w400,
            color: scheme.onSurfaceVariant,
          ),
        ),
        if (state.validationMessage != null) ...[
          AppWhiteSpace.hMd,
          _InlineStatus(message: state.validationMessage!, isError: true),
        ],
        if (state.errorMessage != null) ...[
          AppWhiteSpace.hMd,
          _InlineStatus(message: state.errorMessage!, isError: true),
        ],
        if (state.isTesting) ...[
          AppWhiteSpace.hMd,
          const _InlineStatus(message: AppStrings.byokTestingKey),
        ],
        if (selectedProvider != null && selectedModel != null) ...[
          const SizedBox(height: AppAccountTokens.formGap),
          _CapabilitiesLink(
            onTap: () => openCapabilities(
              selectedProvider.providerName,
              selectedModel.id,
            ),
          ),
        ],
        AppWhiteSpace.hLg,
        FilledButton(
          style: AppPillButtons.primary(context).copyWith(
            minimumSize: const WidgetStatePropertyAll(
              Size.fromHeight(AppAccountTokens.primaryButtonHeight),
            ),
          ),
          onPressed: busy
              ? null
              : () async {
                  await controller.save();
                  ref.invalidate(
                    SettingsSummaryProviders.activeKeyLabelProvider,
                  );
                },
          child: busy
              ? const SizedBox(
                  width: AppSizing.iconSm,
                  height: AppSizing.iconSm,
                  child: CircularProgressIndicator(
                    strokeWidth: AppSizing.strokeWidth,
                  ),
                )
              : const Text(AppStrings.saveKey),
        ),
        AppWhiteSpace.hSm,
        TextButton(
          style: TextButton.styleFrom(
            foregroundColor: scheme.onSurfaceVariant,
            minimumSize: const Size.fromHeight(
              AppAccountTokens.textButtonHeight,
            ),
            textStyle: AppTextStyles.labelMd,
          ),
          onPressed: () => AppPageHeader.goBack(context),
          child: const Text(AppStrings.skipAiForNow),
        ),
        AppWhiteSpace.hMd,
      ],
    );
  }

  static String? _modelName(
    List<ByokProviderOption> options,
    ByokConfigViewData config,
  ) {
    final id = config.selectedModel;
    if (id == null) return null;
    return options
            .where((o) => o.providerName == config.providerName)
            .expand((o) => o.models)
            .where((m) => m.id == id)
            .firstOrNull
            ?.displayName ??
        id;
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      label,
      style: AppTextStyles.bodySm.copyWith(
        fontWeight: FontWeight.w600,
        color: context.colorScheme.onSurface,
      ),
    ),
  );
}

/// One saved provider: name, model, key status and its actions.
class _ConfigRow extends StatelessWidget {
  const _ConfigRow({
    required this.config,
    required this.modelName,
    required this.onSetActive,
    required this.onEdit,
    required this.onCapabilities,
    required this.onDelete,
  });

  final ByokConfigViewData config;
  final String? modelName;
  final VoidCallback onSetActive;
  final VoidCallback onEdit;
  final VoidCallback? onCapabilities;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final semantic = context.semanticColors;
    final name = (config.displayName?.trim().isNotEmpty ?? false)
        ? config.displayName!
        : SettingsSummaryProviders.providerLabel(config.providerName);
    final (status, ok) = _status(config);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppAccountTokens.rowHorizontal,
        vertical: AppAccountTokens.rowVertical,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: AppTextStyles.bodyMd.copyWith(
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurface,
                      ),
                    ),
                    if (modelName != null) ...[
                      AppWhiteSpace.hXxs,
                      Text(
                        modelName!,
                        style: AppTextStyles.bodySm.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    AppWhiteSpace.hXxs,
                    Text(
                      status,
                      style: AppTextStyles.labelXs.copyWith(
                        color: ok ? semantic.blueText : scheme.error,
                      ),
                    ),
                  ],
                ),
              ),
              if (config.isActive) ...[
                AppWhiteSpace.wMd,
                const AppValueBadge(
                  label: AppStrings.active,
                  tone: AppRowValueTone.on,
                ),
              ],
            ],
          ),
          AppWhiteSpace.hSm,
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              if (!config.isActive)
                _RowAction(
                  key: ValueKey('byok-activate-${config.id}'),
                  label: AppStrings.makeActive,
                  onPressed: onSetActive,
                ),
              _RowAction(
                key: ValueKey('byok-edit-${config.id}'),
                label: AppStrings.editProvider,
                onPressed: onEdit,
              ),
              if (onCapabilities != null)
                _RowAction(
                  key: ValueKey('byok-capabilities-${config.id}'),
                  label: AppStrings.providerCapabilityTitle,
                  onPressed: onCapabilities!,
                ),
              _RowAction(
                key: ValueKey('byok-delete-${config.id}'),
                label: AppStrings.deleteKey,
                danger: true,
                onPressed: onDelete,
              ),
            ],
          ),
        ],
      ),
    );
  }

  static (String, bool) _status(ByokConfigViewData config) {
    if (!config.hasKey) return (AppStrings.providerKeyRequired, false);
    return switch (config.lastValidationStatus) {
      ProviderValidationStatus.invalid => (
        AppErrorStrings.byokKeyValidationFailed,
        false,
      ),
      ProviderValidationStatus.rateLimited => (
        AppErrorStrings.rateLimitedMessage,
        false,
      ),
      ProviderValidationStatus.unknown => (
        AppStrings.providerCapabilityUnavailable,
        false,
      ),
      ProviderValidationStatus.valid || null => (AppStrings.keySaved, true),
    };
  }
}

/// Small pill action on a saved provider row.
class _RowAction extends StatelessWidget {
  const _RowAction({
    super.key,
    required this.label,
    required this.onPressed,
    this.danger = false,
  });

  final String label;
  final VoidCallback onPressed;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    return FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: danger ? semantic.emberSoft : semantic.surface2,
        foregroundColor: danger
            ? semantic.ember
            : context.colorScheme.onSurface,
        minimumSize: const Size(
          AppSizing.minTouchTarget,
          AppAccountTokens.textButtonHeight,
        ),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.roomy),
        shape: const StadiumBorder(),
        textStyle: AppTextStyles.labelSm.copyWith(fontWeight: FontWeight.w600),
      ),
      onPressed: onPressed,
      child: Text(label),
    );
  }
}

/// 2-column provider cards; the selected one has a 2 px blue border.
class _ProviderGrid extends StatelessWidget {
  const _ProviderGrid({
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final List<ByokProviderOption> options;
  final AiProviderName? selected;
  final ValueChanged<ByokProviderOption> onSelected;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - AppAccountTokens.providerGap) / 2;
        return Wrap(
          spacing: AppAccountTokens.providerGap,
          runSpacing: AppAccountTokens.providerGap,
          children: [
            for (final option in options)
              SizedBox(
                width: width,
                child: _ProviderCard(
                  option: option,
                  selected: option.providerName == selected,
                  onTap: () => onSelected(option),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ProviderCard extends StatelessWidget {
  const _ProviderCard({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final ByokProviderOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final semantic = context.semanticColors;
    const radius = BorderRadius.all(
      Radius.circular(AppAccountTokens.fieldRadius),
    );
    final card = Semantics(
      key: ValueKey('byok-provider-${option.id}'),
      button: true,
      inMutuallyExclusiveGroup: true,
      selected: selected,
      checked: selected,
      label: option.displayName,
      excludeSemantics: true,
      child: Material(
        color: scheme.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: selected
              ? BorderSide(
                  color: semantic.blueText,
                  width: AppAccountTokens.appearanceSelectedBorder,
                )
              : BorderSide(color: semantic.line),
        ),
        child: InkWell(
          onTap: onTap,
          customBorder: const RoundedRectangleBorder(borderRadius: radius),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppAccountTokens.fieldHeight,
            ),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.sm,
                ),
                child: Text(
                  option.displayName,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.labelMd.copyWith(
                    color: scheme.onSurface,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    if (!selected) return card;
    return KeyedSubtree(
      key: ValueKey('byok-provider-${option.id}-selected'),
      child: card,
    );
  }
}

/// Dropdown-style button that opens the model picker sheet.
class _ModelButton extends StatelessWidget {
  const _ModelButton({required this.model, required this.onPressed});

  final ByokModelOption? model;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final enabled = onPressed != null;
    final label = Text(
      model?.displayName ?? AppStrings.chooseModel,
      key: model == null ? null : ValueKey('byok-model-${model!.id}-selected'),
      style: AppTextStyles.bodyMd.copyWith(
        color: enabled ? scheme.onSurface : scheme.onSurfaceVariant,
      ),
    );
    return Semantics(
      button: true,
      enabled: enabled,
      label:
          '${AppStrings.model}, ${model?.displayName ?? AppStrings.chooseModel}',
      excludeSemantics: true,
      child: Material(
        key: const ValueKey('byok-model-picker'),
        color: scheme.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppAccountTokens.fieldRadius),
          side: BorderSide(color: context.semanticColors.line),
        ),
        child: InkWell(
          onTap: onPressed,
          customBorder: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppAccountTokens.fieldRadius),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppAccountTokens.fieldHeight,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppAccountTokens.fieldPadding,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Expanded(child: label),
                  AppWhiteSpace.wSm,
                  SvgPicture.asset(
                    OutlinedSvgAssets.chevronDown,
                    width: AppSizing.iconSm,
                    height: AppSizing.iconSm,
                    colorFilter: ColorFilter.mode(
                      enabled ? scheme.onSurface : scheme.onSurfaceVariant,
                      BlendMode.srcIn,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Choose a model" sheet (design: ShModelPicker).
class _ModelPickerSheet extends StatefulWidget {
  const _ModelPickerSheet({required this.provider, required this.selectedId});

  final ByokProviderOption provider;
  final String? selectedId;

  @override
  State<_ModelPickerSheet> createState() => _ModelPickerSheetState();
}

class _ModelPickerSheetState extends State<_ModelPickerSheet> {
  late String? _selected = widget.selectedId;

  /// Cost tier 1-3 by rank of total price within this provider.
  late final Map<String, int> _tiers = () {
    final sorted = [
      ...widget.provider.models,
    ]..sort((a, b) => a.totalCostPer1kTokens.compareTo(b.totalCostPer1kTokens));
    return {
      for (final (i, model) in sorted.indexed)
        model.id: 1 + (i * 3) ~/ sorted.length,
    };
  }();

  @override
  Widget build(BuildContext context) {
    return AppSheetPanel(
      title: AppStrings.chooseModel,
      subtitle: widget.provider.displayName,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, model) in widget.provider.models.indexed) ...[
              if (i > 0) AppWhiteSpace.hSm,
              _ModelOptionCard(
                model: model,
                tier: _tiers[model.id] ?? 1,
                selected: model.id == _selected,
                onTap: () => setState(() => _selected = model.id),
              ),
            ],
          ],
        ),
        FilledButton(
          key: const ValueKey('byok-use-model'),
          style: AppPillButtons.primary(context),
          onPressed: _selected == null ? null : () => context.pop(_selected),
          child: const Text(AppStrings.useThisModel),
        ),
      ],
    );
  }
}

class _ModelOptionCard extends StatelessWidget {
  const _ModelOptionCard({
    required this.model,
    required this.tier,
    required this.selected,
    required this.onTap,
  });

  final ByokModelOption model;
  final int tier;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final semantic = context.semanticColors;
    const radius = BorderRadius.all(
      Radius.circular(AppAccountTokens.modelRadius),
    );
    final cost = AppStrings.modelCostPerWorkout(model.estimatedCostPerWorkout);
    return Semantics(
      key: ValueKey('byok-model-${model.id}'),
      button: true,
      inMutuallyExclusiveGroup: true,
      selected: selected,
      checked: selected,
      label:
          '${model.displayName}, $cost, ${AppStrings.modelCostTierLabel(tier)}',
      excludeSemantics: true,
      child: Material(
        color: scheme.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: selected
              ? BorderSide(
                  color: semantic.blueText,
                  width: AppAccountTokens.appearanceSelectedBorder,
                )
              : BorderSide(color: semantic.line),
        ),
        child: InkWell(
          onTap: onTap,
          customBorder: const RoundedRectangleBorder(borderRadius: radius),
          child: Padding(
            padding: const EdgeInsets.all(AppAccountTokens.modelPadding),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        model.displayName,
                        style: AppTextStyles.labelMd.copyWith(
                          color: scheme.onSurface,
                        ),
                      ),
                      AppWhiteSpace.hXxs,
                      Text(
                        cost,
                        style: AppTextStyles.labelSm.copyWith(
                          fontWeight: FontWeight.w400,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                AppWhiteSpace.wMd,
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppAccountTokens.badgeHorizontal,
                    vertical: AppAccountTokens.badgeVertical,
                  ),
                  decoration: BoxDecoration(
                    color: semantic.surface2,
                    borderRadius: BorderRadius.circular(
                      AppAccountTokens.badgeRadius,
                    ),
                  ),
                  child: Text(
                    r'$' * tier,
                    style: AppTextStyles.labelXs.copyWith(
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Iris card linking to the model's capabilities.
class _CapabilitiesLink extends StatelessWidget {
  const _CapabilitiesLink({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    const radius = BorderRadius.all(
      Radius.circular(AppAccountTokens.linkRadius),
    );
    return Material(
      key: const ValueKey('byok-capabilities-link'),
      color: semantic.irisSoft,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppAccountTokens.rowHorizontal,
            vertical: AppAccountTokens.linkVertical,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: AppStrings.byokCapabilitiesLinkTitle,
                        style: AppTextStyles.bodySm.copyWith(
                          fontWeight: FontWeight.w600,
                          color: semantic.iris,
                        ),
                      ),
                      const TextSpan(text: AppStrings.byokCapabilitiesLinkBody),
                    ],
                  ),
                  style: AppTextStyles.bodySm.copyWith(
                    color: context.colorScheme.onSurface,
                  ),
                ),
              ),
              AppWhiteSpace.wMd,
              SvgPicture.asset(
                OutlinedSvgAssets.chevronRight,
                width: AppSizing.iconSm,
                height: AppSizing.iconSm,
                colorFilter: ColorFilter.mode(semantic.iris, BlendMode.srcIn),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Delete key?" (design: DlgDeleteKey). Pops `true` to delete.
class _DeleteKeyDialog extends StatelessWidget {
  const _DeleteKeyDialog();

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final semantic = context.semanticColors;
    return Dialog(
      backgroundColor: scheme.surfaceContainerLowest,
      insetPadding: const EdgeInsets.all(AppStatsTokens.dialogInset),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppStatsTokens.dialogRadius),
        side: BorderSide(color: semantic.line),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppStatsTokens.dialogPadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                width: AppStatsTokens.dialogIconSize,
                height: AppStatsTokens.dialogIconSize,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: semantic.emberSoft,
                  borderRadius: BorderRadius.circular(
                    AppStatsTokens.dialogIconRadius,
                  ),
                ),
                child: SvgPicture.asset(
                  OutlinedSvgAssets.key,
                  width: AppSizing.iconMd,
                  height: AppSizing.iconMd,
                  colorFilter: ColorFilter.mode(
                    semantic.ember,
                    BlendMode.srcIn,
                  ),
                ),
              ),
            ),
            AppWhiteSpace.hMd,
            Semantics(
              header: true,
              child: Text(
                AppStrings.deleteKeyTitle,
                style: AppTextStyles.headlineMd.copyWith(
                  color: scheme.onSurface,
                ),
              ),
            ),
            AppWhiteSpace.hSm,
            Text(
              AppStrings.deleteKeyConfirmation,
              style: AppTextStyles.bodyMd.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            AppWhiteSpace.hLg,
            FilledButton(
              key: const ValueKey('byok-delete-confirm'),
              style: AppPillButtons.primary(context).copyWith(
                backgroundColor: WidgetStatePropertyAll(semantic.ember),
                foregroundColor: WidgetStatePropertyAll(
                  scheme.surfaceContainerLowest,
                ),
              ),
              onPressed: () => context.pop(true),
              child: const Text(AppStrings.deleteKey),
            ),
            AppWhiteSpace.hSm,
            FilledButton(
              key: const ValueKey('byok-delete-cancel'),
              style: AppPillButtons.secondary(context).copyWith(
                minimumSize: const WidgetStatePropertyAll(
                  Size.fromHeight(AppStatsTokens.secondaryButtonHeight),
                ),
              ),
              onPressed: () => context.pop(false),
              child: const Text(AppStrings.cancel),
            ),
          ],
        ),
      ),
    );
  }
}

class _InlineStatus extends StatelessWidget {
  const _InlineStatus({required this.message, this.isError = false});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final semantic = context.semanticColors;
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          horizontal: AppAccountTokens.rowHorizontal,
          vertical: AppSpacing.compact,
        ),
        decoration: BoxDecoration(
          color: isError ? semantic.emberSoft : semantic.surface2,
          borderRadius: BorderRadius.circular(AppAccountTokens.fieldRadius),
        ),
        child: Text(
          message,
          style: AppTextStyles.bodySm.copyWith(
            color: isError ? semantic.ember : scheme.onSurface,
          ),
        ),
      ),
    );
  }
}

class _ApiKeyField extends StatefulWidget {
  const _ApiKeyField({required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  @override
  State<_ApiKeyField> createState() => _ApiKeyFieldState();
}

class _ApiKeyFieldState extends State<_ApiKeyField> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.value,
  );

  @override
  void didUpdateWidget(_ApiKeyField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value && widget.value != _controller.text) {
      _controller.text = widget.value;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppTextField(
      key: const ValueKey('byok-api-key-field'),
      controller: _controller,
      hintText: AppStrings.byokKeyHint,
      obscureText: true,
      enableObscureToggle: true,
      fillColor: context.colorScheme.surfaceContainerLowest,
      borderRadius: AppAccountTokens.fieldRadius,
      borderColor: context.semanticColors.line,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppAccountTokens.fieldPadding,
        vertical: AppSpacing.roomy,
      ),
      onChanged: widget.onChanged,
    );
  }
}

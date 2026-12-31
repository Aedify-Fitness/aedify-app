import 'package:aedify/app/bootstrap/app_bootstrap.dart';
import 'package:aedify/app/app_restart.dart';
import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/settings/application/app_data_controller.dart';
import 'package:aedify/features/settings/data_settings_strings.dart';
import 'package:aedify/shared/components/app_dialog.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/constants/svg_assets_solid.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:aedify/app/bootstrap/controllers/bootstrap_controller.dart';
import 'package:aedify/shared/constants/app_strings.dart';

class BootstrapScreen extends ConsumerStatefulWidget {
  const BootstrapScreen({super.key});

  @override
  ConsumerState<BootstrapScreen> createState() => _BootstrapScreenState();
}

class _BootstrapScreenState extends ConsumerState<BootstrapScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(AppBootstrap.controllerProvider.notifier).start();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(AppBootstrap.controllerProvider);

    return Scaffold(
      backgroundColor: context.colorScheme.surface,
      body: state.phase == StartupPhase.initializing
          ? _LoadingContent(isOffline: state.isOffline)
          : _centred(state),
    );
  }

  Future<void> _startOver() async {
    final messenger = ScaffoldMessenger.of(context);
    final controller = ref.read(AppDataController.provider.notifier);
    final confirmed = await AppDialog.confirm(
      context,
      icon: OutlinedSvgAssets.trash,
      tone: AppDialogTone.ember,
      title: DataSettingsStrings.startOverTitle,
      message: DataSettingsStrings.startOverMessage,
      confirmLabel: DataSettingsStrings.startOver,
      confirmKey: const ValueKey('bootstrap-start-over-confirm'),
      destructive: true,
    );
    if (!confirmed) return;
    final deleted = await controller.deleteUnreadable();
    if (!mounted) return;
    if (deleted) {
      AppRestart.restart(context);
    } else {
      messenger.showSnackBar(
        const SnackBar(content: Text(DataSettingsStrings.deleteFailed)),
      );
    }
  }

  Widget _centred(BootstrapState state) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.xxl,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (state.phase == StartupPhase.failure)
              _FailureContent(
                failure: state.failure!,
                onRetry: () => state.failure!.retryNeedsRestart
                    ? AppRestart.restart(context)
                    : ref
                          .read(AppBootstrap.controllerProvider.notifier)
                          .retry(),
                onStartOver: state.failure!.databaseUnreadable
                    ? _startOver
                    : null,
              ),
            if (state.phase == StartupPhase.success)
              const Text(AppStrings.startupComplete),
          ],
        ),
      ),
    );
  }
}

/// The logo sits in the exact centre of the screen, where the native launch
/// screens (and Android 12+'s system splash) draw it, so the hand-over
/// doesn't move it. The name, progress bar and status text sit below.
class _LoadingContent extends StatelessWidget {
  final bool isOffline;

  const _LoadingContent({required this.isOffline});

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Column(
        children: [
          const Spacer(),
          SvgPicture.asset(
            SolidSvgAssets.aedifyMark,
            width: AppOnboardingTokens.splashLogo,
            height: AppOnboardingTokens.splashLogoHeight,
            theme: SvgTheme(currentColor: scheme.onSurface),
            excludeFromSemantics: true,
          ),
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: SingleChildScrollView(
                physics: const NeverScrollableScrollPhysics(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: AppOnboardingTokens.splashGap),
                    Text(
                      AppStrings.appTitle,
                      style: AppTextStyles.pageTitle.copyWith(
                        fontFamily: AppTextStyles.interTight,
                        fontWeight: FontWeight.w700,
                        letterSpacing: AppOnboardingTokens.brandTracking,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: AppOnboardingTokens.splashGap),
                    SizedBox(
                      width: AppOnboardingTokens.splashBarWidth,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(
                          AppOnboardingTokens.segmentRadius,
                        ),
                        child: LinearProgressIndicator(
                          minHeight: AppOnboardingTokens.splashBarHeight,
                          backgroundColor: context.semanticColors.surface2,
                          color: scheme.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppOnboardingTokens.splashGap),
                    const _StartupStatus(),
                    if (isOffline) ...[
                      AppWhiteSpace.hMd,
                      Text(
                        AppStrings.offlineModeInfo,
                        style: AppTextStyles.labelSm.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "Starting…", or the exercise library's share on the first launch.
class _StartupStatus extends ConsumerWidget {
  const _StartupStatus();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final percent = ref.watch(
      AppProviders.exerciseDatasetSyncControllerProvider.select(
        (sync) => sync.asData?.value.downloadPercent,
      ),
    );
    return Text(
      percent == null
          ? AppStrings.startingApp
          : AppStrings.loadingExerciseLibrary(percent),
      style: AppTextStyles.bodySm.copyWith(
        color: context.colorScheme.onSurfaceVariant,
      ),
      textAlign: TextAlign.center,
    );
  }
}

class _FailureContent extends StatelessWidget {
  final BootstrapFailure failure;
  final VoidCallback onRetry;
  final VoidCallback? onStartOver;

  const _FailureContent({
    required this.failure,
    required this.onRetry,
    this.onStartOver,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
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
          AppStrings.startupFailed,
          style: AppTextStyles.headlineMd.copyWith(
            color: context.colorScheme.onSurface,
          ),
          textAlign: TextAlign.center,
        ),
        AppWhiteSpace.hSm,
        Text(
          failure.message,
          style: AppTextStyles.bodyMd.copyWith(
            color: context.colorScheme.onSurfaceVariant,
          ),
          textAlign: TextAlign.center,
        ),
        if (failure.retryable) ...[
          AppWhiteSpace.hLg,
          FilledButton(onPressed: onRetry, child: const Text(AppStrings.retry)),
        ],
        if (onStartOver != null) ...[
          AppWhiteSpace.hSm,
          TextButton(
            key: const ValueKey('bootstrap-start-over'),
            onPressed: onStartOver,
            child: const Text(DataSettingsStrings.startOver),
          ),
        ],
      ],
    );
  }
}

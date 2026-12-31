import 'package:flutter/material.dart';

abstract final class AppProgressGalleryTokens {
  static const double comparisonMinWidth = 280;
}

abstract final class AppProgressVideoTokens {
  static const double previewHeight = 320;
}

abstract final class AppProgressPhotoTokens {
  static const double maxWidth = 640;
  static const double twoColumnsMinWidth = 360;
  static const double singleColumnTextScale = 1.4;
  static const double previewAspectRatio = 4 / 3;
  static const double recoveryPreviewHeight = 200;
  static const double controlSize = 48;
}

/// New check-in page and photo source sheet (designs `ProgCapture`,
/// `ShPhotoSource`).
abstract final class AppCaptureTokens {
  static const double gap = AppSpacing.md;
  static const double tileGap = 10;
  static const double tileRadius = 18;
  static const double tileBorder = 2;
  static const double tileAspectRatio = 3 / 4;
  static const double tileIcon = 28;
  static const double cardRadius = 20;
  static const double fieldHeight = 44;
  static const double fieldRadius = 12;
  static const double fieldLabelGap = AppSpacing.xs;
  static const double rowPadding = 14;
  static const double tipRadius = 16;
  static const double tipPadding = 14;
  static const double saveHeight = 56;
}

/// Recovered video sheet preview (design `ShVideoRecovered`).
abstract final class AppRecoveredVideoTokens {
  static const double aspectRatio = 16 / 9;
}

/// Compare's before/after photo (design `ProgCompare`).
abstract final class AppBeforeAfterTokens {
  static const double aspectRatio = 3 / 4;
  static const double radius = 20;
  static const double initialSplit = 0.5;
  static const double minSplit = 0;
  static const double maxSplit = 1;
  static const double step = 0.1;
  static const double line = 2;
  static const double handle = 36;

  /// Each date label takes at most this share of the photo's width.
  static const double chipMaxWidth = 0.42;
}

/// Compare's change table: label column and number columns.
abstract final class AppCompareTableTokens {
  static const int labelFlex = 5;
  static const int numberFlex = 3;
}

abstract final class AppWorkoutHistoryTokens {
  static const double controlSize = 48;
  static const double iconTileSize = 40;
  static const double heroIconSize = 72;
  static const double metricMinWidth = 80;
  static const double maxWidth = 640;
  static const double formPairMinWidth = 320;
  static const double largeTextScale = 1.4;
  static const double tintOpacity = 0.10;
  static const double sheetHeightFactor = 0.92;
  static const double borderOpacity = 0.45;
  // v2 detail (HistoryDetail.dc.html).
  static const double setIndexWidth = 32;
  static const double setRowVertical = AppSpacing.xxs;
  static const double effortTopOffset = AppSpacing.xxs;
  static const double cardRadius = AppSpacing.heroPadding;
  static const double cardPadding = AppSpacing.md;
  static const double cardGap = AppSpacing.sm;
  static const double supersetRadius = 22;
  static const double tileRadius = 18;
  static const double tilePadding = AppSpacing.controlGap;
  static const double tileGap = 10;
  static const double subtitleIndent = 56;
  static const double actionHeight = 52;
  static const double badgeRadius = AppRadius.snug;
  static const double badgeHorizontal = AppSpacing.sm;
  static const double badgeVertical = 3;
  static const double disabledOpacity = 0.6;
}

class AppSpacing {
  AppSpacing._();

  static const double zero = 0;
  static const double baseUnit = 4;
  static const double xxxs = 1;
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;
  static const double xxxl = 64;
  static const double buttonVertical = 12;
  static const double inputHorizontal = 6;
  static const double inputVertical = 14;
  static const double inputContentHorizontal = 14;
  static const double reviewActionVertical = 20;
  static const double controlGap = 12;
  static const double snug = 6;
  static const double compact = 10;
  static const double roomy = 14;
  static const double heroPadding = 20;
  static const double formFieldVertical = 20;
  static const double formChipHorizontal = 20;
  static const double formChipVertical = 10;
  static const double formSectionGap = 40;

  // DESIGN.md semantic layout tokens
  static const double gutter = 24;

  /// Design system v2 screen margin.
  static const double marginMobile = 20;
  static const double marginDesktop = 48;
  static const double containerMax = 1280;
  static const double stackSm = 8;
  static const double stackMd = 16;
  static const double stackLg = 32;
}

abstract final class AppBottomNavigationTokens {
  /// Docked bar height above the safe area: 8 px top padding, the 32 px
  /// pill, a 4 px gap, the 16 px label, and 8 px bottom padding.
  static const double height = 68;
  static const double labelGap = AppSpacing.xs;
  static const double borderWidth = AppSizing.divider;

  /// Space between the last item of a scrolling tab and the docked bar.
  static const double contentBreathingSpace = AppSpacing.md;

  /// The bar is docked, so tab bodies end above it: only breathing space is
  /// needed below content.
  static const double baseContentClearance = contentBreathingSpace;
}

abstract final class AppProgrammeBuilderTokens {
  static const double mobileContentMaxWidth = 390;
  static const double assignmentSheetHeightFactor = 0.85;
  static const double supersetSheetHeightFactor = 0.85;
  static const double actionShadowOpacity = 0.12;
  static const double actionShadowBlur = 20;
  static const double actionIconOpacity = 0.2;
  static const double actionDisabledOpacity = 0.3;
  static const double managementBorderOpacity = 0.6;
  static const double managementDividerOpacity = 0.5;
  static const double managementButtonBorderOpacity = 0.8;
  static const double assignmentExerciseIconSize = 56;
  static const double saveDraftWidth = 88;
  static const double headerMinHeight = 64;
  static const double backSwipeEdge = 24;
  static const double backSwipeDistance = 64;
  static const double backSwipeVelocity = 500;
  static const double sectionIconSize = 40;
  static const double sectionGap = 24;
  static const double dayGap = 4;
  static const double borderOpacity = 0.3;
  static const double highlightOpacity = 0.1;
  static const List<int> durationWeeks = [1, 4, 8, 12];
}

/// v2 programme builder (designs `ProgBuild*`, `ProgrammeBuilder`).
abstract final class AppProgrammeV2Tokens {
  static const double pagePadding = AppSpacing.heroPadding;
  static const double gap = AppSpacing.md;
  static const double stepGap = AppSpacing.xs;
  static const double stepBar = AppSpacing.xs;
  static const double stepBarRadius = AppSpacing.xxs;
  static const double stepLabelGap = AppSpacing.snug;
  static const double introGap = AppSpacing.xs;
  static const double footerHeight = 56;
  static const double footerBackHorizontal = 22;
  static const double footerGap = 10;

  /// Text scale above which the footer and card headers stack.
  static const double footerStackScale = 1.3;
  static const int footerLabelLines = 2;
  static const int headerTitleLines = 2;
  static const double fieldHeight = 52;
  static const double fieldRadius = 14;
  static const double labelGap = AppSpacing.snug;
  static const double goalHeight = 48;
  static const double goalRadius = 14;
  static const double cardRadius = 20;
  static const double openRadius = 22;
  static const double openBorder = AppSpacing.xxs;
  static const double cardPadding = AppSpacing.md;
  static const double cardVertical = AppSpacing.roomy;
  static const double stepperButton = 40;
  static const double stepperSmall = 36;
  static const double stepperValue = 64;
  static const double chipHeight = 34;
  static const double chipHorizontal = AppSpacing.controlGap;
  static const double blockBar = 32;
  static const double blockBarGap = 3;
  static const double blockBarRadius = AppSpacing.sm;
  static const double blockInnerRadius = AppSpacing.xs;
  static const double blockLengthWidth = 128;
  static const double smallFieldHeight = 44;
  static const double smallFieldRadius = AppSpacing.controlGap;
  static const double dayCell = 36;
  static const double dayCellRadius = 10;
  static const double blockSwatchWidth = 10;
  static const double blockSwatchHeight = 36;
  static const double blockSwatchRadius = AppSpacing.xs;
  static const double rowRadius = 18;
  static const double dashedRadius = AppSpacing.md;
  static const double addHeight = 48;
  static const double dash = AppSpacing.xs;
  static const double headerPillMax = 96;
}

/// v2 programme review (design `ProgBuildReview`).
abstract final class AppReviewV2Tokens {
  static const double heroPadding = 18;
  static const double heroRadius = 24;
  static const double muted = 0.8;
  static const double tile = 0.18;
  static const double barMax = 64;
  static const double barMin = AppSpacing.xs;
  static const double barFoot = 3;
}

abstract final class AppProgrammeReviewTokens {
  static const double heroMinHeight = 128;
  static const double badgeOpacity = 0.2;
  static const double borderOpacity = 0.2;
  static const double inverseDividerOpacity = 0.1;
  static const double workloadTrackHeight = 8;
}

/// Finish early sheet (ExitSheet.dc.html).
abstract final class AppFinishWorkoutTokens {
  static const double tileGap = AppSpacing.sm;
  static const double tileRadius = 14;
  static const double tilePadding = AppSpacing.sm + AppSpacing.xs;
  static const double primaryHeight = 56;
  static const double secondaryHeight = 48;
  static const double textHeight = AppSizing.minTouchTarget;
  static const double largeTextScale = 1.3;
}

/// Log a workout page (Launch.dc.html).
abstract final class AppLogWorkoutTokens {
  static const double pagePadding = 20;
  static const double gap = AppSpacing.md;
  static const double heroRadius = 24;
  static const double heroPadding = 18;
  static const double heroGap = 14;
  static const double heroMuted = 0.8;
  static const double heroTracking = 0.06;
  static const double heroButtonHeight = AppSizing.minTouchTarget;
  static const double heroButtonPadding = 18;
  static const double optionRadius = 20;
  static const double optionPadding = AppSpacing.md;
  static const double optionGap = 14;
  static const double optionIcon = AppSizing.minTouchTarget;
  static const double optionIconRadius = 14;
  static const double optionGlyph = 22;
  static const double chevron = 18;
  static const double recentGap = AppSpacing.sm;
  static const double recentRadius = 18;
  static const double recentPaddingV = AppSpacing.sm + AppSpacing.xs;
  static const double recentPaddingH = 14;
  static const double repeatHeight = 36;
  static const double repeatPadding = AppSpacing.sm + AppSpacing.xs;
  static const double sectionTop = 6;
  static const double disabledOpacity = 0.55;
}

/// Programme calendar (ProgrammeCal.dc.html).
abstract final class AppProgrammeCalendarTokens {
  static const double maxContentWidth = 640;
  static const double pagePadding = 20;
  static const double gap = AppSpacing.md;
  static const double kpiGap = 10;
  static const double kpiRadius = 18;
  static const double kpiPadding = AppSpacing.sm + AppSpacing.xs;
  static const double gridRadius = 22;
  static const double gridPadding = AppSpacing.md;
  static const double gridRowGap = AppSpacing.sm;
  static const double labelColumn = 40;
  static const double cellGap = 5;
  static const double cellHeight = 30;
  static const double cellRadius = AppSpacing.sm;
  static const double todayBorder = 2;
  static const double legendSwatch = AppSpacing.sm + AppSpacing.xs;
  static const double legendRadius = AppSpacing.xs;
  static const double legendGap = AppSpacing.sm + AppSpacing.xs;
  static const double todayRadius = 20;
  static const double todayPadding = AppSpacing.md;
  static const double todayMuted = 0.8;
  static const double openHeight = 40;
  static const double openPadding = AppSpacing.md;
  static const double dash = AppSpacing.xs;
}

abstract final class AppExerciseConfigTokens {
  static const double tableWidth = 440;
  static const double fieldHeight = 36;
  static const double labelTracking = 0.5;
}

/// Session-complete screen (Complete.dc.html).
/// Plan tab (v2): active programme card, week strip and day list.
abstract final class AppPlanTokens {
  static const double headerControlSize = AppSizing.minTouchTarget;
  static const double segmentHeight = 40;
  static const double segmentPadding = AppSpacing.xs;
  static const double sectionGap = AppSpacing.md;
  static const double listGap = AppSpacing.compact;
  static const double cardRadius = AppSpacing.lg;
  static const double cardPadding = 18;
  static const double ringSize = 56;
  static const double ringStroke = 6;
  static const double weekChipHeight = 36;
  static const double weekChipMinWidth = 52;
  static const double weekChipGap = AppSpacing.snug;
  static const double weekChipHorizontal = AppSpacing.compact;
  static const double dayRadius = AppRadius.card;
  static const double dayPadding = AppSpacing.roomy;
  static const double dayGap = AppSpacing.roomy;
  static const double dayDateWidth = AppSizing.minTouchTarget;
  static const double todayBorderWidth = AppSpacing.xxs;
  static const double statusHorizontal = AppSpacing.sm;
  static const double statusVertical = AppSpacing.xs;
  static const double badgeHorizontal = AppSpacing.sm;
  static const double badgeVertical = 3;
  static const double badgeRadius = AppRadius.snug;
  static const double largeTextScale = 1.3;

  // Saved workouts (design `SavedWorkouts`).
  static const double savedCardRadius = 20;
  static const double savedCardPadding = AppSpacing.md;
  static const double savedCardGap = 10;
  static const double savedTitleTop = AppSpacing.compact;
  static const double filterGap = AppSpacing.sm;
}

/// Stats tab v2 (design `Stats`).
/// v2 Progress check-ins timeline and filter sheet.
abstract final class AppCheckinTokens {
  static const double headerButton = 44;
  static const double headerIcon = 20;
  static const double compareRadius = 24;
  static const double comparePadding = 14;
  static const double photoRadius = AppSpacing.md;
  static const double photoAspect = 3 / 4;
  static const double deltaRadius = 14;
  static const double deltaPadding = 10;
  static const double deltaMinWidth = 76;
  static const double bannerRadius = 20;
  static const double bannerIcon = 22;
  static const double rowRadius = 18;
  static const double rowPadding = 12;
  static const double thumbWidth = 22;
  static const double thumbHeight = 28;
  static const double thumbGap = 3;
  static const double thumbRadius = 5;
  static const double chipHeight = 36;
  static const double chipIcon = 14;
  static const double newButtonHeight = 56;
  static const double optionHeight = 44;
  static const double optionRadius = 12;
  static const double presetHeight = 32;
  static const double dateFieldHeight = 48;
  static const double gap = AppSpacing.sm;
  static const double sectionGap = AppSpacing.md;
  static const double chipLabelOpacity = 0.75;
  static const double largeTextScale = 1.3;
}

/// Onboarding v2 sizes (design: Onboarding page group).
/// v2 account pages: Profile, Settings, AI key, capabilities, AI tab and
/// "not on yet" pages (design: Account, settings & AI page group).
abstract final class AppAccountTokens {
  static const double pagePadding = AppSpacing.heroPadding;
  static const double pageTop = AppSpacing.sm;
  static const double sectionGap = AppSpacing.md;
  static const double headerButton = 44;
  static const double headerIcon = 20;
  static const double groupRadius = AppRadius.card;
  static const double groupTitleTop = 14;
  static const double groupTitleBottom = AppSpacing.snug;
  static const double groupTitleTracking = 0.78;
  static const double rowVertical = 14;
  static const double rowHorizontal = AppSpacing.md;
  static const double rowChevron = AppSpacing.md;
  static const double badgeRadius = AppRadius.snug;
  static const double badgeVertical = 3;
  static const double badgeHorizontal = AppSpacing.sm;
  static const double heroTile = 72;
  static const double heroTileRadius = 24;
  static const double heroGlyph = 32;
  static const double chipVertical = AppSpacing.snug;
  static const double chipHorizontal = AppSpacing.compact;
  static const double chipRadius = AppSpacing.sm;
  static const double secondaryButtonHeight = 52;
  static const double primaryButtonHeight = 56;
  static const double comingSoonPadding = 28;
  static const double comingSoonRadius = AppRadius.xl;
  static const double badgeLargeVertical = AppSpacing.xs;
  static const double badgeLargeHorizontal = AppSpacing.compact;
  static const double promptRadius = 18;
  static const double promptTailRadius = AppSpacing.snug;
  static const double promptOpacity = 0.85;
  static const double largeTextScale = 1.3;

  /// Widest a row value may grow before it wraps, as a share of the row.
  static const double rowValueMaxFraction = 0.45;
  static const double fieldHeight = 52;
  static const double fieldRadius = AppSpacing.roomy;
  static const double fieldPadding = AppSpacing.roomy;
  static const double fieldGap = AppSpacing.snug;
  static const double formGap = 18;
  static const double providerGap = AppSpacing.sm;
  static const double linkRadius = 18;
  static const double linkVertical = AppSpacing.roomy;
  static const double modelRadius = AppSpacing.md;
  static const double modelPadding = AppSpacing.roomy;
  static const double capIcon = 28;
  static const double capGlyph = AppSpacing.roomy;
  static const double cardPadding = AppSpacing.md;
  static const double textButtonHeight = 44;
  static const double appearancePadding = AppSpacing.md;
  static const double appearanceGap = AppSpacing.controlGap;
  static const double appearanceOptionGap = AppSpacing.sm;
  static const double appearanceOptionRadius = AppSpacing.roomy;
  static const double appearanceOptionVertical = AppSpacing.compact;
  static const double appearanceOptionHorizontal = AppSpacing.sm;
  static const double appearanceSwatchHeight = 44;
  static const double appearanceSwatchRadius = AppSpacing.sm;
  static const double appearanceSelectedBorder = 2;
  static const double heroCardRadius = AppSpacing.lg;
  static const double heroCardPadding = 18;
  static const double heroCardGap = AppSpacing.roomy;
  static const double heroAvatar = 60;
  static const double heroSubtitleOpacity = 0.8;
  static const double heroEditHeight = 40;
  static const double heroEditHorizontal = AppSpacing.roomy;
  static const double maxTileRadius = 18;
  static const double maxTilePadding = AppSpacing.controlGap;
  static const double maxTileGap = AppSpacing.compact;
}

abstract final class AppOnboardingTokens {
  static const double pagePadding = AppSpacing.heroPadding;
  static const double welcomePadding = AppSpacing.lg;
  static const double topGap = AppSpacing.sm;
  static const double sectionGap = 22;
  static const double headingGap = AppSpacing.sm;
  static const double backButton = 44;
  static const double backIcon = 20;
  static const double segmentHeight = 4;
  static const double segmentRadius = 2;
  static const double segmentGap = AppSpacing.xs;
  static const double primaryHeight = 56;
  static const double secondaryHeight = 48;
  static const double textButtonHeight = 44;
  static const double footerGap = AppSpacing.sm;
  static const double fieldHeight = 52;
  static const double fieldRadius = 14;
  static const double fieldGap = AppSpacing.md;
  static const double labelGap = AppSpacing.snug;
  static const double segmentedPadding = AppSpacing.xs;
  static const double segmentedRadius = AppSpacing.compact;
  static const double cardRadius = 20;
  static const double cardPadding = AppSpacing.md;
  static const double panelRadius = 24;
  static const double panelPadding = 18;
  static const double listGap = AppSpacing.compact;
  static const double optionIcon = 44;
  static const double optionIconRadius = 14;
  static const double optionGlyph = 22;
  static const double checkSize = 24;
  static const double checkGlyph = 14;
  static const double radioSize = 22;
  static const double radioSelectedBorder = 7;
  static const double radioBorder = 2;
  static const double selectedBorder = 2;
  static const double dayHeight = 48;
  static const double dayGap = AppSpacing.snug;
  static const double customFieldWidth = 90;
  static const double customFieldHeight = 44;
  static const double customFieldRadius = AppSpacing.controlGap;
  static const double presetRadius = 18;
  static const double presetPadding = AppSpacing.controlGap;
  static const double gearTileHeight = 92;
  static const double gearIcon = 40;
  static const double gearIconRadius = AppSpacing.controlGap;
  static const double gearBadge = 20;
  static const double gearBadgeGlyph = AppSpacing.controlGap;
  static const double gearBadgeInset = AppSpacing.sm;
  static const double noteRadius = AppSpacing.md;
  static const double noteIcon = 20;
  static const double areaHeight = 44;
  static const double areaRadius = AppSpacing.controlGap;
  static const double chipHeight = 36;
  static const double chipIcon = AppSpacing.md;
  static const double liftFieldWidth = 84;
  static const double liftFieldHeight = 48;
  static const double benefitIcon = 40;
  static const double benefitIconRadius = AppSpacing.controlGap;
  static const double benefitGlyph = 20;
  static const double reviewEditHeight = 32;
  static const double splashLogo = 120;
  static const double splashLogoHeight = 101;
  static const double splashGap = 22;
  static const double splashBarWidth = 120;
  static const double splashBarHeight = 4;
  static const double welcomeLogo = 40;
  static const double welcomeLogoHeight = 34;
  static const double welcomeGap = 28;
  static const double welcomeCheck = 22;
  static const double welcomeCheckGlyph = AppSpacing.controlGap;
  static const double welcomeHeroSize = 44;
  static const double welcomeHeroHeight = 46 / 44;
  static const double welcomeHeroTracking = -1.54;
  static const double brandWelcomeSize = 22;
  static const double brandTracking = -0.66;
  static const int notesMaxLength = 1000;
  static const int notesLines = 3;
  static const int visibleExerciseChips = 8;
  static const double largeTextScale = 1.3;
}

/// Stats History tab (LiftLog.dc.html): month card and workout cards.
abstract final class AppStatsHistoryTokens {
  static const double dayGap = 5;
  static const double dayRadius = AppSpacing.sm;
  static const double monthGap = 10;
  static const double workoutRadius = AppSpacing.heroPadding;
  static const double workoutPadding = AppSpacing.md;
  static const double workoutGap = 10;
  static const double metaGap = AppSpacing.md;
  static const double titleTopGap = AppSpacing.xs;
  static const double disabledOpacity = 0.38;
}

/// v2 confirmation dialogs (design: Dlg*).
abstract final class AppDialogTokens {
  static const double inset = AppSpacing.lg;
  static const double radius = 28;
  static const double padding = AppSpacing.lg;
  static const double sectionGap = AppSpacing.md;
  static const double titleGap = AppSpacing.snug;
  static const double actionsTopGap = AppSpacing.xs;
  static const double actionGap = AppSpacing.sm;
  static const double iconSize = 48;
  static const double iconRadius = AppSpacing.md;
  static const double primaryHeight = 52;
  static const double secondaryHeight = 48;
  static const double maxWidth = 420;
  static const double optionRadius = AppSpacing.roomy;
}

abstract final class AppStatsTokens {
  static const double sectionGap = 18;
  static const double segmentHeight = 36;
  static const double segmentPadding = AppSpacing.xs;
  static const double segmentHorizontal = AppSpacing.roomy;
  static const double rangeHeight = 38;
  static const double rangeRadius = AppSpacing.roomy;
  static const double rangeItemRadius = AppSpacing.compact;
  static const double kpiGap = AppSpacing.sm;
  static const double kpiRadius = 18;
  static const double kpiPadding = AppSpacing.controlGap;
  static const double cardRadius = 22;
  static const double cardPadding = AppSpacing.md;
  static const double cardGap = AppSpacing.controlGap;
  static const double listRadius = AppSpacing.heroPadding;
  static const double statTileRadius = AppSpacing.roomy;
  static const double statTileVertical = AppSpacing.compact;
  static const double statTileHorizontal = AppSpacing.controlGap;
  static const double barChartHeight = 108;
  static const double muscleFigureHeight = 192;
  static const double barGap = 5;
  static const double barTopRadius = 5;
  static const double barBottomRadius = AppSpacing.xxs;
  static const double barMinHeight = AppSpacing.xxs;
  static const int maxBars = 26;
  static const double pillRadius = AppRadius.snug;
  static const double pillHorizontal = AppSpacing.sm;
  static const double pillVertical = 3;
  static const double plateauIconSize = 18;
  static const double plateauGap = AppSpacing.compact;
  static const double buttonHeight = 40;
  static const double linkHeight = 32;
  static const double recordCardWidth = 150;
  static const double recordCardPadding = AppSpacing.roomy;
  static const double recordCardGap = AppSpacing.snug;
  static const double rowGap = AppSpacing.sm;
  static const double rowRadius = 18;
  static const double rowHorizontal = AppSpacing.roomy;
  static const double rowVertical = AppSpacing.controlGap;
  static const double sparkWidth = 64;
  static const double sparkHeight = 28;
  static const double sparkStroke = AppSpacing.xxs;
  static const double valueColumnWidth = 72;
  static const double baselineBarHeight = AppSpacing.sm;
  static const double baselineBarRadius = AppSpacing.xs;
  static const double baselineScale = 1.2;
  static const double baselineStartOpacity = 0.35;
  static const double measurementSparkWidth = 160;
  static const double measurementSparkHeight = 56;
  static const double measurementSparkStroke = 2.5;
  static const double measurementDotRadius = AppSpacing.xs;
  static const double measurementTileRadius = AppSpacing.controlGap;
  static const double measurementTilePadding = AppSpacing.sm;
  static const double measurementTileGap = AppSpacing.snug;
  static const double recordButtonHeight = 36;
  static const double ringSize = 76;
  static const double ringStroke = AppSpacing.sm;
  static const double ringGap = AppSpacing.md;
  static const double stripCellHeight = AppSpacing.compact;
  static const double stripCellRadius = 3;
  static const double stripGap = AppSpacing.xs;
  static const int maxStripCells = 24;
  static const double workoutDateWidth = 40;
  static const double exportRadius = AppSpacing.heroPadding;
  static const double exportIconTile = 40;
  static const double exportIconRadius = AppSpacing.controlGap;
  static const double exportHorizontal = AppSpacing.md;
  static const double exportVertical = AppSpacing.roomy;
  static const double exportChevronSize = 18;
  static const double dashLength = AppSpacing.xs;
  static const double dashGap = 3;
  static const double largeTextScale = 1.3;
  static const double legendDotSize = AppSpacing.sm;

  // Sheets (plateau, export, lift picker).
  static const double sheetTop = AppSpacing.compact;
  static const double sheetHorizontal = AppSpacing.marginMobile;
  static const double sheetBottom = 34;
  static const double sheetGap = AppSpacing.md;
  static const double closeSize = 36;
  static const double closeIconSize = AppSpacing.md;
  static const double evidenceHeight = 96;
  static const double evidencePadding = AppSpacing.controlGap;
  static const double evidenceRadius = AppSpacing.md;
  static const double evidenceBarGap = AppSpacing.snug;
  static const double evidenceBarRadius = AppSpacing.xs;
  static const double evidenceBarFloor = 0.35;
  static const double primaryButtonHeight = 52;
  static const double secondaryButtonHeight = 48;
  static const double boxPadding = AppSpacing.roomy;
  static const double boxRadius = AppSpacing.md;
  static const double fileIconSize = 40;
  static const double fileIconRadius = AppSpacing.compact;

  // Measurement dialog.
  static const double dialogRadius = AppRadius.sheet;
  static const double dialogPadding = AppSpacing.lg;
  static const double dialogInset = AppSpacing.lg;
  static const double dialogIconSize = 48;
  static const double dialogIconRadius = AppSpacing.md;
  static const double measurementChipHeight = 34;
  static const double measurementChipGap = AppSpacing.snug;
  static const double inputHeight = 56;
  static const double inputRadius = AppSpacing.roomy;
  static const double inputBorder = AppSpacing.xxs;
}

abstract final class AppSessionCompleteTokens {
  static const double topPadding = 72;
  static const double checkCircleSize = 88;
  static const double checkIconSize = 44;
  static const double sectionGap = AppSpacing.heroPadding;
  static const double heroGap = AppSpacing.roomy;
  static const double chipHeight = 30;
  static const double chipIconSize = AppSizing.iconXs;
  static const double overlineLetterSpacing = 1.04;
  static const double tileRadius = 18;
  static const double tilePaddingVertical = AppSpacing.roomy;
  static const double tilePaddingHorizontal = AppSpacing.controlGap;
  static const double cardRadius = AppSpacing.lg;
  static const double cardPadding = 18;
  static const double recordRowRadius = AppSpacing.md;
  static const double doneHeight = AppSizing.homePrimaryActionHeight;
  static const double shareHeight = AppSpacing.xxl;
  static const double feelGap = AppSpacing.sm;
  static const double feelHeight = AppSizing.minTouchTarget;
  static const double feelRowGap = 10;
}

/// The programme calendar's Select day sheet.
abstract final class AppSelectDayTokens {
  static const double rowGap = 6;
  static const double rowRadius = 14;
  static const double rowHorizontal = 14;
  static const double dayColumn = 40;
}

/// Radio choice cards ([AppRadioCard]).
abstract final class AppRadioCardTokens {
  static const double padding = 14;
  static const double radius = 16;
  static const double borderSelected = 2;
  static const double border = 1;
  static const double dot = 22;
  static const double dotSelected = 7;
  static const double dotBorder = 2;
  static const double gap = 8;
}

/// Workout-screen sheets: exercise options, rest timer, weight suggestion.
abstract final class AppWorkoutSheetTokens {
  static const double optionIconTile = 40;
  static const double optionIconRadius = AppRadius.md;
  static const double optionIcon = 20;
  static const double optionVertical = AppSpacing.controlGap;
  static const double optionHorizontal = AppSpacing.xs;
  static const double optionGap = AppSpacing.roomy;
  static const double restColumns = 3;
  static const double restTileHeight = 48;
  static const double restTileRadius = AppSpacing.roomy;
  static const double buttonHeight = 52;
  static const double weightFontSize = 44;
  static const double weightLineHeight = 48 / 44;
  static const double weightUnitFontSize = 20;
  static const double basisRadius = 18;
  static const double reorderRowHeight = 56;
  static const double similarMaxHeightFactor = 0.5;
}

abstract final class AppWorkoutRunnerTokens {
  // v2 runner layout (Runner.dc.html).
  static const double headerControlSize = AppSizing.minTouchTarget;
  static const double headerTopGap = AppSpacing.sm;
  static const double headerFinishPadding = AppSpacing.md;
  static const double progressSegmentHeight = AppSpacing.xs;
  static const double progressSegmentGap = AppSpacing.xs;
  static const double cardRadius = AppSpacing.lg;
  static const double cardVerticalPadding = 18;
  static const double cardSectionGap = AppSpacing.roomy;
  static const double restRingSize = AppSpacing.xxxl;
  static const double restRingStroke = AppSpacing.snug;
  static const double restRingTrackOpacity = 0.2;
  static const double restCardLeadingPadding = AppSpacing.heroPadding;
  static const double restLabelOpacity = 0.8;
  static const double restTimeFontSize = 30;
  static const double restTimeLineHeight = 34 / 30;
  static const double restPillPadding = AppSpacing.controlGap;
  static const double restInlineMinWidth = 300;
  static const double gridSetWidth = 28;
  static const double gridWeightWidth = 64;
  static const double gridRepsWidth = 52;
  static const double gridDurationWidth = 64;
  static const double gridDistanceWidth = 60;
  static const double gridRpeWidth = 48;
  static const double gridCheckWidth = AppSizing.minTouchTarget;
  static const double gridCellHeight = AppSizing.minTouchTarget;
  static const double gridCellRadius = AppRadius.md;
  static const double gridRowRadius = AppSpacing.roomy;
  static const double gridGap = AppSpacing.snug;
  static const double gridRowVerticalPadding = AppSpacing.xs;
  static const double gridRowHorizontalPadding = AppSpacing.xxs;
  static const double gridMinTargetWidth = 40;
  static const double activeCellBorderWidth = AppSizing.strokeWidth;
  static const double suggestionRadius = AppSpacing.md;
  static const double suggestionUseHeight = 36;
  static const double upNextRadius = 18;
  static const double upNextTagSize = 36;
  static const double upNextTagRadius = AppSpacing.compact;
  static const double checkIconSize = AppSizing.iconSm;

  static const double controlSize = 48;
  static const double progressTrackHeight = 6;
  static const double tableSetWidth = 80;
  static const double tableTargetWidth = 96;
  static const double tableDurationWidth = 96;
  static const double tableDistanceWidth = 96;
  static const double tableEffortWidth = 56;
  static const double tableWeightWidth = 56;
  static const double tableRepsWidth = 48;
  static const double tableBreakpoint = 300;
  static const double compactViewportHeight = 640;
  static const double restMaxHeightFactor = 0.5;
  static const double resumeMaxContentWidth = 600;
  static const double resumeSubtleOpacity = 0.5;
  static const double resumeBorderOpacity = 160 / 255;
  static const double maxContentWidth = 512;
  static const double horizontalPadding = 20;
  static const double innerMaxContentWidth =
      maxContentWidth - (horizontalPadding * 2);
  static const double headerExtent = 116;
  static const double supersetHeaderExtent = 96;
  static const double stackedHeaderBreakpoint = 360;
  static const double largeTextBreakpoint = 1.3;
  static const double sectionGap = AppSpacing.lg;
  static const double contentBreathingSpace = AppSpacing.lg;
  static const double actionBarVerticalPadding = AppSpacing.lg;
  static const double actionBarButtonHeight = 60;
  static const double actionBarGap = AppSpacing.md;
  static const double actionBarExtent =
      actionBarButtonHeight + (actionBarVerticalPadding * 2);
  static const double mediaAspectRatio = 16 / 9;
  static const double mediaControlSize = AppSpacing.xxl;
  static const double mediaControlVisualSize = 40;
  static const double timerMinWidth = 104;
  static const double timerHeight = AppSpacing.xxl;
  static const double restTimerRingSize = 128;
  static const double restTimerRingBorderWidth = AppSpacing.xs;
  static const double restTimerLabelGap = AppSpacing.sm;
  static const double restTimerLabelLineHeight = AppSpacing.md;
  static const double restTimerLabelLetterSpacing = 1.2;
  static const double restPanelVerticalPadding = AppSpacing.lg;
  static const double restPanelSectionGap = AppSpacing.lg;
  static const double restAdjustButtonVerticalPadding =
      AppSpacing.buttonVertical;
  static const double restAdjustButtonLineHeight = 20;
  static const double restSkipButtonVerticalPadding = AppSpacing.md;
  static const double restSkipButtonLineHeight = AppSpacing.lg;
  static const double restPanelExtent =
      (restPanelVerticalPadding * 2) +
      restTimerRingSize +
      restTimerLabelGap +
      restTimerLabelLineHeight +
      (restPanelSectionGap * 2) +
      (restAdjustButtonVerticalPadding * 2) +
      restAdjustButtonLineHeight +
      (restSkipButtonVerticalPadding * 2) +
      restSkipButtonLineHeight;
  static const double trainingLogHeaderVerticalPadding = AppSpacing.md;
  static const double setRowHorizontalPadding = AppSpacing.lg;
  static const double standardSetRowVerticalPadding = AppSpacing.lg;
  static const double activeSetRowVerticalPadding = AppSpacing.xl;
  static const double setGridGap = AppSpacing.sm;
  static const double setActionSize = 40;
  static const double activeSetActionSize = AppSpacing.xxl;
  static const double activeRailWidth = AppSpacing.xs;
  static const double activeRailInset = 12;
  static const double supersetPreviewImageSize = AppSpacing.xxxl;
  static const double supersetConnectorLeft = 38;
  static const double supersetConnectorTop = 40;
  static const double supersetConnectorBottom = 40;
  static const double supersetConnectorWidth = 2;
  static const double supersetConnectorOpacity = 0.2;
  static const double supersetUpcomingRoundOpacity = 0.5;
  static const double supersetSetRowVerticalPadding = AppSpacing.md;
  static const double setInputHeight = 44;
  static const double setInputMaxWidth = AppSizing.fieldWidthLg;
  static const double insightIconSize = 40;
  static const double nextExerciseIconSize = AppSpacing.xxl;
  static const double nextExerciseMinHeight = 112;
  static const double nextExerciseElevation = 1;
  static const double glassBlurSigma = 12;
  static const double headerSurfaceOpacity = 0.8;
  static const double actionSurfaceOpacity = 0.9;
  static const double mediaGlassSurfaceOpacity = 0.2;
  static const double mediaGlassBorderOpacity = 0.3;
  static const double mediaScrimOpacity = 0.48;
  static const double activeRowSurfaceOpacity = 0.05;
  static const double upcomingRowOpacity = 0.4;
  static const double subtleBorderOpacity = 0.6;
  static const double shadowOpacity = 0.08;
  static const double shadowBlurRadius = 20;
  static const double shadowOffsetY = AppSpacing.xs;
  static const double eyebrowLetterSpacing = 1.2;
  static const double edgeSwipeWidth = 30;
  static const double edgeSwipeMinimumVelocity = 200;

  static double headerExtentFor(BuildContext context) {
    final scaledTitle = MediaQuery.textScalerOf(context).scale(AppFontSizes.lg);
    final extraHeight = (scaledTitle - AppFontSizes.lg).clamp(0, AppSpacing.xl);
    return headerExtent + extraHeight;
  }
}

abstract final class AppLibraryTokens {
  static const double maxContentWidth = 640;
  static const double controlSize = 48;
  static const double largeTextBreakpoint = 1.3;

  // v2 layout.
  static const double searchHeight = 48;
  static const double searchRadius = 14;
  static const double chipHeight = 36;
  static const double chipHorizontal = AppSpacing.roomy;
  static const double shortcutRadius = AppRadius.card;
  static const double shortcutPadding = AppSpacing.md;
  static const double shortcutGap = AppSpacing.compact;
  static const double shortcutIconGap = 18;
  static const double rowVertical = AppSpacing.controlGap;
  static const double rowTileSize = 56;
  static const double rowTileRadius = 14;
  static const double rowTileIconSize = 26;
  static const double favoriteIconSize = AppSizing.iconSm;
  static const double rowTextGap = 3;

  // Filter button beside search, and the no-results state.
  static const double filterButtonSize = 48;
  static const double filterBadgeSize = 18;
  static const double emptyIconTile = 72;
  static const double emptyIconRadius = 24;
  static const double emptyIconSize = 32;
  static const double emptyTop = 48;
  static const double emptyPrimaryHeight = 52;
  static const double emptySecondaryHeight = 48;

  // Add-exercise picker rows.
  static const double pickerTileSize = 44;
  static const double pickerTileRadius = 12;
  static const double pickerTileIconSize = 22;
  static const double pickerCheckSize = 26;
  static const double pickerCheckRadius = 8;
  static const double pickerCheckIconSize = 14;
  static const double pickerRowVertical = AppSpacing.controlGap;
  static const double pickerHeightFactor = 0.9;
}

/// "Browse by muscle" page (design `Bodymap` / `BodymapBack`).
abstract final class AppBodymapTokens {
  static const double figureWidth = 190;
  static const double figureHeight = 360;
  static const double cardRadius = 24;
  static const double cardTop = AppSpacing.md;
  static const double cardBottom = AppSpacing.controlGap;
  static const double flipInset = AppSpacing.controlGap;
  static const double flipHeight = 36;
  static const double flipIcon = 16;
  static const double legendSwatch = 12;
  static const double legendSwatchRadius = 4;
  static const double legendGap = AppSpacing.md;
  static const double showHeight = 56;
}

abstract final class AppExerciseLibraryTokens {
  static const double controlSize = AppLibraryTokens.controlSize;
  static const double maxContentWidth = AppLibraryTokens.maxContentWidth;
  static const double largeTextBreakpoint =
      AppLibraryTokens.largeTextBreakpoint;
}

/// Shared v2 pill segmented control.
abstract final class AppSegmentedTabsTokens {
  static const double height = 40;
  static const double compactHeight = 36;
  static const double padding = AppSpacing.xs;
  static const double largeTextScale = 1.3;
}

/// Exercise history page (ExerciseHistory design).
abstract final class AppExerciseHistoryTokens {
  static const double cardRadius = 22;
  static const double tileRadius = 18;
  static const double rowRadius = 18;
  static const double cardPadding = AppSpacing.md;
  static const double tilePadding = AppSpacing.roomy;
  static const double gap = AppSpacing.compact;
  static const double chartHeight = 170;
  static const double lineWidth = 2.5;
  static const int dashLength = 6;
  static const int dashGap = 4;
  static const double profileDotRadius = 5;
  static const double profileDotStroke = 2;
  static const double legendLineWidth = 14;
  static const double legendLineHeight = 3;
  static const double legendDot = 8;
  static const double gridLines = 3;
  static const double chartHeadroom = 1.08;
  static const double chartFloor = 0.85;
}

abstract final class AppExerciseDetailTokens {
  static const double cardRadius = AppRadius.card;
  static const double tagRadius = AppRadius.tag;
  static const double tagHorizontal = AppSpacing.compact;
  static const double tagVertical = AppSpacing.snug;
  static const double stepBadge = 28;
  static const double stepTextTop = 3;
  static const double stepLineHeight = 22 / 15;
  static const double audioPillHeight = 36;
  static const double audioIcon = 14;
  static const double actionHeight = AppSizing.minTouchTarget;
  static const double sectionGap = AppSpacing.md;
  static const double innerGap = AppSpacing.compact;
  static const double substituteThumb = 40;
  static const double controlSize = 48;
  static const double maxContentWidth = 398;
  static const double maxScreenWidth = maxContentWidth + (AppSpacing.md * 2);
  static const double mediaAspectRatio = 16 / 9;
  static const double videoCardWidth = 288;
  static const double videoCardGap = AppSpacing.md;
  static const double videoScrimOpacity = 0.2;
  static const double videoOverlaySurfaceOpacity = 0.9;
  static const double videoBadgeVerticalPadding = 6;
  static const double bodymapStageHeight = 192;
  static const double compactContentBreakpoint = 300;
  static const double largeTextBreakpoint = 1.3;
  static const double mutedBodymapOpacity = 0.8;
  static const double notesMinHeight = 150;
  static const double bottomActionHeight = 56;
  static const double bottomActionMaxWidth = 384;
  static const double bottomActionInset = AppSpacing.lg;
  static const double bottomActionBorderOpacity = 0.2;
  static const double stepDividerOpacity = 0.1;
  static const double contentBottomClearance =
      bottomActionHeight + (bottomActionInset * 2);
}

abstract final class AppWorkoutDetailTokens {
  static const double maxContentWidth = 640;
  static const double controlSize = 48;
  static const double exerciseNumberSize = 36;

  // v2 (design `WorkoutDetail`).
  static const double headerButton = AppSizing.minTouchTarget;
  static const double editHorizontal = 14;
  static const double chipHorizontal = 10;
  static const double chipVertical = AppSpacing.snug;
  static const double chipRadius = AppSpacing.sm;
  static const double rowGap = AppSpacing.sm;
  static const double rowRadius = 18;
  static const double rowHorizontal = 14;
  static const double rowVertical = AppSpacing.controlGap;
  static const double barWidth = AppSpacing.xs;
  static const double barRadius = AppSpacing.xxs;
  static const double tagSize = 32;
  static const double tagRadius = 10;
  static const double footerButton = 56;
  static const int titleMaxLines = 3;
}

/// v2 workout builder and Make superset page (designs `WorkoutBuilder`,
/// `SupersetSelect`).
abstract final class AppBuilderTokens {
  static const double pagePadding = AppSpacing.heroPadding;
  static const double sectionGap = AppSpacing.md;
  static const double saveHorizontal = AppSpacing.md;
  static const double fieldHeight = 52;
  static const double fieldRadius = 14;
  static const double labelGap = AppSpacing.snug;
  static const double openRadius = 22;
  static const double openBorder = AppSpacing.xxs;
  static const double cardPadding = AppSpacing.md;
  static const double cardGap = AppSpacing.controlGap;
  static const double rowRadius = 18;
  static const double rowVertical = AppSpacing.roomy;
  static const double rowHorizontal = AppSpacing.md;
  static const double iconGap = AppSpacing.compact;
  static const double handleSize = 18;
  static const double setColumn = 34;
  static const double gridGap = AppSpacing.snug;
  static const double gridField = 40;
  static const double gridRadius = 10;
  static const double gridButtonRadius = AppSpacing.controlGap;
  static const double groupRadius = 20;
  static const double groupPadding = 10;
  static const double groupGap = AppSpacing.snug;
  static const double memberRadius = 14;
  static const double tagSize = 30;
  static const double tagRadius = 9;
  static const double footerHeight = 52;
  static const double footerGap = 10;
  static const double stepperButton = 36;
  static const double stepperValue = 24;
  static const double settingsRadius = 20;
  static const double checkSize = 26;
  static const double checkRadius = AppSpacing.sm;
  static const double checkIcon = 14;
  static const double selectBorder = AppSpacing.xxs;
  static const double stickyHeight = 56;
  static const double dash = AppSpacing.xs;
}

abstract final class AppCustomExerciseEditorTokens {
  static const double maxContentWidth = 640;
  static const double controlSize = 48;
  static const double ordinalSize = 32;
  static const double largeTextBreakpoint = 1.3;

  // v2 layout (design CustomExercise).
  static const double pageTop = 12;
  static const double pageHorizontal = 20;
  static const double pageBottom = 32;
  static const double sectionGap = 22;
  static const double innerGap = 10;
  static const double saveButtonHeight = 44;
  static const double demoAspectRatio = 16 / 9;
  static const double demoRadius = 22;
  static const double demoBadgeHeight = 32;
  static const double demoBadgeInset = 12;
  static const double demoBadgeIcon = 14;
  static const double demoPlayIcon = 28;
  static const double nameHeight = 60;
  static const double nameRadius = 16;
  static const double nameBorder = 2;
  static const double segmentHeight = 40;
  static const double segmentRadius = 14;
  static const double segmentInnerRadius = 10;
  static const double segmentPadding = 4;
  static const double cardRadius = 20;
  static const double tileRadius = 16;
  static const double figureWidth = 96;
  static const double figureHeight = 180;
  static const double muscleChipHeight = 30;
  static const double muscleChipRadius = 8;
  static const double equipmentTileWidth = 76;
  static const double equipmentTileHeight = 80;
  static const double equipmentIcon = 22;
  static const double selectedBorder = 2;
  static const double stepBadge = 26;
  static const double addStepHeight = 48;
  static const double previewThumb = 52;
  static const double previewThumbRadius = 14;
  static const double previewRadius = 18;
  static const double tagRadius = 6;
  static const double sheetFigureHeight = 220;
}

class AppWhiteSpace {
  AppWhiteSpace._();

  static const wXxs = SizedBox(width: AppSpacing.xxs);
  static const wXs = SizedBox(width: AppSpacing.xs);
  static const wSm = SizedBox(width: AppSpacing.sm);
  static const wControlGap = SizedBox(width: AppSpacing.controlGap);
  static const wSnug = SizedBox(width: AppSpacing.snug);
  static const wCompact = SizedBox(width: AppSpacing.compact);
  static const wRoomy = SizedBox(width: AppSpacing.roomy);
  static const wMd = SizedBox(width: AppSpacing.md);
  static const wLg = SizedBox(width: AppSpacing.lg);
  static const wXl = SizedBox(width: AppSpacing.xl);
  static const wXxl = SizedBox(width: AppSpacing.xxl);
  static const wXxxl = SizedBox(width: AppSpacing.xxxl);

  static const hXxs = SizedBox(height: AppSpacing.xxs);
  static const hXs = SizedBox(height: AppSpacing.xs);
  static const hSm = SizedBox(height: AppSpacing.sm);
  static const hControlGap = SizedBox(height: AppSpacing.controlGap);
  static const hSnug = SizedBox(height: AppSpacing.snug);
  static const hCompact = SizedBox(height: AppSpacing.compact);
  static const hRoomy = SizedBox(height: AppSpacing.roomy);
  static const hMd = SizedBox(height: AppSpacing.md);
  static const hLg = SizedBox(height: AppSpacing.lg);
  static const hXl = SizedBox(height: AppSpacing.xl);
  static const hXxl = SizedBox(height: AppSpacing.xxl);
  static const hXxxl = SizedBox(height: AppSpacing.xxxl);
  static const hFormSectionGap = SizedBox(height: AppSpacing.formSectionGap);

  static SizedBox both(double value) => SizedBox(width: value, height: value);
  static SizedBox custom({double? width, double? height}) =>
      SizedBox(width: width, height: height);
}

/// Design system v2 radii: 8 tags · 12 inputs · 20 cards · 28 sheets ·
/// full pills.
class AppRadius {
  AppRadius._();

  static const double sm = 4;
  static const double xxs = 2;
  static const double md = 12;
  static const double lg = 20;
  static const double xl = 28;
  static const double xxl = 32;
  static const double full = 9999;
  static const double defaultRadius = 8;

  /// Small overhanging badges ("Soon").
  static const double snug = 6;

  /// Tags and status labels ("New PR", "Deload week").
  static const double tag = defaultRadius;

  /// Text inputs, segmented controls, and icon tiles.
  static const double input = md;

  /// Cards and grouped lists.
  static const double card = lg;

  /// Bottom sheets, dialogs, and hero cards.
  static const double sheet = xl;
}

class AppSizing {
  static const double analyticsChartHeight = 184;
  static const double analyticsMaxWidth = 680;
  static const double analyticsDataRowMinWidth = 240;
  AppSizing._();

  static const double iconXs = 14;
  static const double iconS = 18;
  static const double iconSm = 20;
  static const double iconMd = 24;
  static const double iconLg = 28;
  static const double iconXxl = 48;

  /// Margin kept when shrinking text so its widest word fits one line.
  static const double wordFitSafety = 0.98;
  static const double divider = 1;

  /// Minimum height of primary and secondary filled actions.
  static const double actionHeight = 52;

  /// Minimum touch target for compact controls.
  static const double minTouchTarget = 44;

  /// Checkbox and radio outline stroke.
  static const double controlStroke = 1.5;
  static const double iconXxs = 16;
  static const double strokeWidth = 2;
  static const double handleWidth = 40;
  static const double handleHeight = 5;
  static const double fieldWidth = 120;
  static const double progressBarHeight = 6;
  static const double cardBadge = 44;
  static const double optionCardMinHeight = 104;
  static const double metricTileMinWidth = 88;
  static const double metricTileHeight = 72;
  static const double fieldWidthXs = 56;
  static const double fieldWidthSm = 64;
  static const double fieldWidthMd = 72;
  static const double fieldWidthLg = 80;
  static const double fieldWidthXl = 96;
  static const double reviewCardIcon = 36;
  static const double bodymapSvgWidth = 240;
  static const double bodymapSvgHeight = 480;
  static const double videoCardHeight = 220;
  static const double videoPreviewHeight = 200;
  static const double emptyStateHeight = 300;
  static const double restTimerSize = 200;
  static const double weekTypeDropdownWidth = 130;
  static const double dataFieldWidthSm = 60;
  static const double dataFieldWidthMd = 100;
  static const double timerStrokeWidth = 8;
  static const double hairlineStrokeWidth = 1;
  static const double inputFieldHeight = 36;
  static const double activeIndicatorHeight = 4;
  static const double navBarHeight = AppBottomNavigationTokens.height;
  static const double deloadLineStrokeWidth = 10;
  static const double deloadLineSpacing = 40;
  static const double exerciseNumberCircle = 56;
  static const double setNumberColumnWidth = 32;
  static const double decorativeIcon = 128;
  static const double onboardingByokFieldHeight = 56;
  static const double onboardingByokProviderCardMinHeight = 112;
  static const double reviewStatusDot = 8;
  static const double reviewDayIndicatorWidth = 24;
  static const double reviewDayIndicatorHeight = 4;
  static const double reviewMetricIcon = 96;
  static const double reviewDecorativeIcon = 200;
  static const double reviewStatusLetterSpacing = 1.2;
  static const double homeContentTopOffset = 56;
  static const double homePrimaryActionHeight = 56;
  static const double homeAvatarSize = minTouchTarget;
  static const double homeHeroButtonPadding = 18;
  static const double homeFirstRunHeroPadding = 22;
  static const double homeHeroTrackOpacity = 0.2;
  static const double homeLogoWidth = 26;
  static const double homeLogoHeight = 22;
  static const double homeStreakSegmentHeight = 6;

  /// Ember outline on a rest-day segment, so rest reads apart from missed.
  static const double homeStreakRestBorder = 1;
  static const double homeWeekDaySize = 38;
  static const double homeWeekDayGap = 6;
  static const double homeAlertIconTile = 36;
  static const double homeAlertActionSize = 32;
  static const double homeQuickActionIconTile = 40;
  static const double homeQuickActionRadius = 18;
  static const double homeSoonBadgeOffset = 8;
  static const double homeHeroSecondaryHeight = 48;
  static const double homeChecklistMarkSize = 26;
  static const double homeChecklistMarkBorder = 2;
  static const double homeEyebrowLetterSpacing = 0.78;
  static const double homeHeroMutedOpacity = 0.8;
  static const double homeDashLength = 4;
  static const double homeDashGap = 3;
  static const double customExerciseEditorMaxWidth = 768;
  static const double customExerciseLoggingThreeColumnMinWidth = 600;
  static const double customExerciseLoggingCardHeight = 164;
  static const double customExerciseInputFocusBlur = 20;
  static const double customExerciseActionElevation = 6;
  static const double workoutDetailInlineMetadataMinWidth = 200;
}

class AppFontSizes {
  AppFontSizes._();

  static const double xxs = 10;

  /// Tags, badges and chart axis labels (11).
  static const double tag = 11;
  static const double xs = 12;
  static const double label = 13;
  static const double sm = 14;
  static const double body = 15;
  static const double md = 16;
  static const double headline = 17;
  static const double lg = 18;
  static const double xl = 20;
  static const double titleSm = 22;
  static const double xxl = 24;
  static const double headlineSm = 26;

  /// Tab-root page titles (Plan, Library, Stats).
  static const double pageTitle = 30;
  static const double xxxl = 28;
  static const double displaySm = 32;
  static const double statValue = 36;
  static const double displayMd = 40;
  static const double displayLg = 56;
}

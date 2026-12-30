import 'package:aedify/ai/operations/ai_consent_type.dart';
import 'package:aedify/shared/constants/app_strings.dart';

/// The words a user agrees to. The same text is stored with the consent.
class AiConsentCopy {
  AiConsentCopy._();

  static String summary(AiConsentType type) => switch (type) {
    AiConsentType.byokTerms => AppStrings.aiConsentByokTerms,
    AiConsentType.externalImport => AppStrings.aiConsentExternalImport,
    AiConsentType.imageImport => AppStrings.aiConsentImageImport,
    AiConsentType.progressMedia => AppStrings.aiConsentProgressMedia,
    AiConsentType.repairRetryCost => AppStrings.aiConsentRepairCost,
  };
}

/// Consents that gate AI work. Codes are stored; do not rename them.
enum AiConsentType {
  byokTerms('byok_terms_acknowledgement', isPerOperation: false),
  externalImport('external_import_ai_processing', isPerOperation: true),
  imageImport('image_import_ai_processing', isPerOperation: true),
  progressMedia('progress_media_ai_analysis', isPerOperation: true),
  repairRetryCost('repair_retry_cost_acknowledgement', isPerOperation: true);

  const AiConsentType(this.code, {required this.isPerOperation});

  final String code;

  /// True when each run needs its own consent; it is never reused later.
  final bool isPerOperation;
}

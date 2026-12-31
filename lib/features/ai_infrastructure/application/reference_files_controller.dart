import 'dart:convert';

import 'package:aedify/ai/reference/reference_file.dart';
import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/core/storage/preference_key.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Reference files the user switched off for AI requests (FR-9.3).
class ReferenceFilesController extends AsyncNotifier<Set<ReferenceFile>> {
  static final provider =
      AsyncNotifierProvider<ReferenceFilesController, Set<ReferenceFile>>(
        ReferenceFilesController.new,
      );

  @override
  Future<Set<ReferenceFile>> build() async {
    final text = await ref
        .read(AppProviders.preferencesServiceProvider)
        .getString(PreferenceKey.excludedReferenceFiles);
    return decode(text);
  }

  static Set<ReferenceFile> decode(String? text) {
    if (text == null) return const {};
    try {
      final names = jsonDecode(text);
      return names is! List
          ? const {}
          : {
              for (final file in ReferenceFile.values)
                if (names.contains(file.fileName)) file,
            };
    } on FormatException {
      return const {};
    }
  }

  Future<void> setIncluded(ReferenceFile file, {required bool included}) async {
    final excluded = {...await future};
    if (included ? !excluded.remove(file) : !excluded.add(file)) return;
    state = AsyncData(excluded);
    await ref
        .read(AppProviders.preferencesServiceProvider)
        .setString(
          PreferenceKey.excludedReferenceFiles,
          jsonEncode([for (final item in excluded) item.fileName]),
        );
  }
}

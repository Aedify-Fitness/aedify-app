import 'dart:io';

import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/exercise_library/domain/custom_exercise_demo_media.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Resolves demo media to a file on the device for display.
abstract final class CustomExerciseMediaProviders {
  /// The file for [CustomExerciseDemoMedia], or null when it is missing.
  static final file = FutureProvider.autoDispose
      .family<File?, CustomExerciseDemoMedia>((ref, media) async {
        final pending = media.pendingSourcePath;
        if (pending != null) return File(pending);
        final saved = media.savedPath;
        if (saved == null) return null;
        try {
          return await ref
              .read(AppProviders.localFileStoreProvider)
              .managedFile(saved);
        } on Object {
          return null;
        }
      });
}

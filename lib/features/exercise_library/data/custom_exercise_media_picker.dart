import 'package:aedify/features/exercise_library/data/custom_exercise_media_store.dart';
import 'package:aedify/features/exercise_library/domain/custom_exercise_demo_media.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

/// Where a demo photo or video comes from.
enum DemoMediaSource { camera, gallery }

/// Why picking demo media failed.
enum DemoMediaPickFailure implements Exception { denied, unavailable, tooLarge }

/// Platform picker boundary for custom exercise demo media.
abstract interface class CustomExerciseMediaPicker {
  /// Returns the picked media as pending, or null when the user cancels.
  Future<CustomExerciseDemoMedia?> pick({
    required DemoMediaType type,
    required DemoMediaSource source,
  });
}

/// Uses image_picker without requesting full photo metadata (no location).
class ImagePickerCustomExerciseMediaPicker
    implements CustomExerciseMediaPicker {
  ImagePickerCustomExerciseMediaPicker({ImagePicker? picker})
    : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<CustomExerciseDemoMedia?> pick({
    required DemoMediaType type,
    required DemoMediaSource source,
  }) async {
    final imageSource = source == DemoMediaSource.camera
        ? ImageSource.camera
        : ImageSource.gallery;
    try {
      final file = type == DemoMediaType.photo
          ? await _picker.pickImage(
              source: imageSource,
              requestFullMetadata: false,
            )
          : await _picker.pickVideo(
              source: imageSource,
              maxDuration: CustomExerciseMediaLimits.maxVideoDuration,
            );
      if (file == null) return null;
      if (await file.length() > CustomExerciseMediaLimits.maxBytes(type)) {
        throw DemoMediaPickFailure.tooLarge;
      }
      return CustomExerciseDemoMedia.pending(
        type: type,
        pendingSourcePath: file.path,
      );
    } on PlatformException catch (error) {
      throw error.code.contains('access_denied') ||
              error.code.contains('denied')
          ? DemoMediaPickFailure.denied
          : DemoMediaPickFailure.unavailable;
    } on MissingPluginException {
      throw DemoMediaPickFailure.unavailable;
    }
  }
}

import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/bodymap/domain/bodymap_body.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The body outline for diagrams that have no toggle of their own.
abstract final class BodymapBodyProvider {
  static final body = Provider<BodymapBody>(
    (ref) => BodymapBody.fromSex(
      ref
          .watch(AppProviders.profileControllerProvider)
          .asData
          ?.value
          .profile
          ?.sex,
    ),
  );
}

import 'package:aedify/shared/domain/sex.dart';

/// Which body outline the muscle diagrams use.
enum BodymapBody {
  male,
  female;

  /// The profile's body; male when the sex is unset or not shared.
  static BodymapBody fromSex(Sex? sex) =>
      sex == Sex.female ? BodymapBody.female : BodymapBody.male;
}

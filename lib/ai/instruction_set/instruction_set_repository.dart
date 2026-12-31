import 'package:aedify/ai/instruction_set/instruction_set.dart';
import 'package:aedify/ai/instruction_set/instruction_set_version.dart';
import 'package:flutter/services.dart';

/// Loads and caches the bundled, versioned instruction set.
class InstructionSetRepository {
  InstructionSetRepository({AssetBundle? bundle})
    : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;
  InstructionSet? _cached;

  Future<InstructionSet> load() async => _cached ??= InstructionSet.parse(
    await _bundle.loadString(InstructionSetVersion.assetPath, cache: false),
  );
}

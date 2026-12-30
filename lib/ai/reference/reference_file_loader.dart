import 'package:aedify/ai/reference/reference_file.dart';
import 'package:flutter/services.dart';

/// Loads bundled reference files on first use and keeps them in memory.
class ReferenceFileLoader {
  ReferenceFileLoader({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;
  final Map<ReferenceFile, String> _cache = {};

  Future<String> load(ReferenceFile file) async => _cache[file] ??=
      (await _bundle.loadString(file.assetPath, cache: false)).trim();
}

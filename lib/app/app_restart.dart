import 'package:aedify/app/app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

/// Hosts the app's providers, so "delete all data" can start again with no
/// deleted information left in memory.
class AppRestart extends StatefulWidget {
  const AppRestart({
    super.key,
    this.child = const AedifyApp(),
    this.overrides = const [],
  });

  final Widget child;

  /// Replacements for tests; they apply again after every restart.
  final List<Override> overrides;

  /// Drops every provider and route, then opens the app from its first screen.
  static void restart(BuildContext context) =>
      context.findAncestorStateOfType<_AppRestartState>()?._restart();

  @override
  State<AppRestart> createState() => _AppRestartState();
}

class _AppRestartState extends State<AppRestart> {
  Key _key = UniqueKey();

  void _restart() => setState(() => _key = UniqueKey());

  @override
  Widget build(BuildContext context) => ProviderScope(
    key: _key,
    overrides: widget.overrides,
    child: widget.child,
  );
}

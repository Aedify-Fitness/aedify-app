import 'dart:async';

/// Lets the user stop one AI run. A cancelled token stays cancelled.
class AiCancellation {
  final _completer = Completer<void>();

  bool get isCancelled => _completer.isCompleted;

  Future<void> get whenCancelled => _completer.future;

  void cancel() {
    if (!_completer.isCompleted) _completer.complete();
  }
}

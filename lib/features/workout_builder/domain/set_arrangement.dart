/// A change to the order or number of an exercise's sets.
enum SetArrangement { duplicate, insertBelow, moveUp, moveDown }

/// Applies a [SetArrangement] to any set model. The caller renumbers the
/// result, because set indexes live on the model.
abstract final class SetArranger {
  static List<T> apply<T>(
    List<T> sets,
    int index,
    SetArrangement arrangement, {
    required T Function(T source) copy,
    required T Function() blank,
  }) {
    if (index < 0 || index >= sets.length) return sets;
    final next = [...sets];
    switch (arrangement) {
      case SetArrangement.duplicate:
        next.insert(index + 1, copy(sets[index]));
      case SetArrangement.insertBelow:
        next.insert(index + 1, blank());
      case SetArrangement.moveUp:
        if (index == 0) return sets;
        next.insert(index - 1, next.removeAt(index));
      case SetArrangement.moveDown:
        if (index == sets.length - 1) return sets;
        next.insert(index + 1, next.removeAt(index));
    }
    return next;
  }
}

/// Queues check-off rows so each one turns green immediately and collapses in order.
class CheckoffCue {
  static const Duration hold = Duration(milliseconds: 160);
  static const Duration collapse = Duration(milliseconds: 240);

  final List<String> _order = [];
  final Set<String> _tinted = {};

  String? collapsingId;
  double collapseScale = 1;
  int _elapsedMs = 0;

  bool get isIdle => _order.isEmpty;
  bool isTinted(String id) => _tinted.contains(id);

  double heightFactor(String id) => collapsingId == id ? collapseScale : 1;

  List<String> queue(Iterable<String> ids) {
    final added = <String>[];
    for (final id in ids) {
      if (id.isEmpty || _tinted.contains(id)) continue;
      _tinted.add(id);
      _order.add(id);
      added.add(id);
    }
    return added;
  }

  /// Moves the cue forward. Ids returned here have finished collapsing.
  List<String> advance(Duration step) {
    final committed = <String>[];
    var left = step.inMilliseconds;
    if (left < 0) left = 0;

    while (left > 0 && _order.isNotEmpty) {
      collapsingId = _order.first;
      final total = hold.inMilliseconds + collapse.inMilliseconds;
      final room = total - _elapsedMs;
      if (left < room) {
        _elapsedMs += left;
        left = 0;
        _syncScale();
      } else {
        left -= room;
        committed.add(collapsingId!);
        _tinted.remove(collapsingId);
        _order.removeAt(0);
        collapsingId = _order.isEmpty ? null : _order.first;
        _elapsedMs = 0;
        _syncScale();
      }
    }

    if (_order.isEmpty) {
      collapsingId = null;
      collapseScale = 1;
      _elapsedMs = 0;
    }
    return committed;
  }

  /// Drops ids that have not finished. Finished ids are left for the caller to undo.
  List<String> cancel(Iterable<String> ids) {
    final cancelled = <String>[];
    for (final id in ids) {
      if (!_order.contains(id)) continue;
      cancelled.add(id);
      _tinted.remove(id);
      final wasCurrent = collapsingId == id;
      _order.remove(id);
      if (wasCurrent) {
        _elapsedMs = 0;
        collapsingId = _order.isEmpty ? null : _order.first;
        _syncScale();
      }
    }
    return cancelled;
  }

  void _syncScale() {
    if (collapsingId == null) {
      collapseScale = 1;
      return;
    }
    final holdMs = hold.inMilliseconds;
    if (_elapsedMs <= holdMs) {
      collapseScale = 1;
      return;
    }
    final t = ((_elapsedMs - holdMs) / collapse.inMilliseconds).clamp(0.0, 1.0);
    final eased = t * t * (3 - 2 * t);
    collapseScale = 1 - eased;
  }
}

import '../models/list_item.dart';

/// How an item change moves a list's active count and its total count.
class ListCountChange {
  final int active;
  final int total;

  const ListCountChange({this.active = 0, this.total = 0});

  static const none = ListCountChange();

  ListCountChange operator +(ListCountChange other) {
    return ListCountChange(active: active + other.active, total: total + other.total);
  }

  /// A brand-new item joins the list.
  static const created = ListCountChange(active: 1, total: 1);

  /// Checking an item off leaves it on the list.
  static const checkedOff = ListCountChange(active: -1);

  /// Opening a checked item again leaves the total alone.
  static const reopened = ListCountChange(active: 1);

  /// A not-yet-deleted item leaves the list. [wasActive] is true when it was on the open list.
  static ListCountChange deleted({required bool wasActive, required bool wasDeleted}) {
    if (wasDeleted) return none;
    return ListCountChange(active: wasActive ? -1 : 0, total: -1);
  }

  /// An item comes back onto the list. [wasInactive] means it was checked or deleted.
  static ListCountChange broughtBack({required bool wasDeleted, required bool wasInactive}) {
    if (!wasInactive && !wasDeleted) return none;
    return ListCountChange(active: wasInactive ? 1 : 0, total: wasDeleted ? 1 : 0);
  }

  /// A copy of an item lands on a list. A deleted source adds nothing.
  static ListCountChange copied({required bool wasDeleted, required bool wasCompleted}) {
    if (wasDeleted) return none;
    return ListCountChange(active: wasCompleted ? 0 : 1, total: 1);
  }
}

/// Counts stored on a list, taken from its items.
class ListInventory {
  final int active;
  final int total;

  const ListInventory({required this.active, required this.total});

  static ListInventory fromItems(Iterable<ListItem> items) {
    var active = 0;
    var total = 0;
    for (final item in items) {
      if (item.isDeleted) continue;
      total++;
      if (!item.isCompleted) active++;
    }
    return ListInventory(active: active, total: total);
  }
}

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// "3 / 12" on a Lists card. A count that has not been stored yet is left off.
String listCardRatio({required int active, required int total}) {
  if (active < 0 || total < 0) return '';
  return '$active / $total';
}

/// "3 active · 12 total", leaving out a count that has not been stored yet.
String listCardCounts({required int active, required int total}) {
  final parts = <String>[];
  if (active >= 0) parts.add('$active active');
  if (total >= 0) parts.add('$total total');
  return parts.join(' · ');
}

/// "Updated Dec 9", or with the year when it is not [now]'s year.
String listUpdatedLabel(DateTime updated, DateTime now) {
  final local = updated.toLocal();
  final today = now.toLocal();
  final date = '${_months[local.month - 1]} ${local.day}';
  final shown = local.year == today.year ? date : '$date, ${local.year}';
  return 'Updated $shown';
}

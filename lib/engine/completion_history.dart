import '../models/completion_event.dart';
import '../models/list_item.dart';

/// A completed-screen row. [item] is the card to paint. [event] is the check-off.
class CheckedHistoryEntry {
  final CompletionEvent event;
  final ListItem item;

  const CheckedHistoryEntry({required this.event, required this.item});
}

/// Checked items that predate the log get one line from [ListItem.completedAt].
List<ListItem> itemsWithBackfilledLog(List<ListItem> items) {
  return items.map((item) {
    if (item.isDeleted || !item.isCompleted || item.completedAt == null) return item;
    final event = completionFromItem(item, item.completedAt!);
    if (item.completionLog.any((existing) => existing.id == event.id)) return item;
    return item.copyWith(completionLog: [...item.completionLog, event]);
  }).toList();
}

List<ListItem> completionLogsChanged(List<ListItem> before, List<ListItem> after) {
  final previous = {for (final item in before) item.id: item};
  final changed = <ListItem>[];
  for (final item in after) {
    final prior = previous[item.id];
    if (prior == null) continue;
    if (prior.completionLog.length == item.completionLog.length) continue;
    changed.add(item);
  }
  return changed;
}

/// An item on the open list is not recent. Its check-off log is cleared.
List<ListItem> withoutRecentWhileListed(List<ListItem> items) {
  return items.map((item) {
    if (item.isDeleted || item.isCompleted || item.completionLog.isEmpty) return item;
    return item.copyWith(completionLog: const []);
  }).toList();
}

CompletionEvent? latestCompletion(ListItem item) {
  CompletionEvent? latest;
  for (final event in item.completionLog) {
    if (latest == null || event.completedAt.isAfter(latest.completedAt)) latest = event;
  }
  if (latest != null) return latest;
  if (!item.isCompleted || item.completedAt == null) return null;
  return completionFromItem(item, item.completedAt!);
}

/// The newest check-off for one completed item, or null when it is not recent.
CheckedHistoryEntry? latestCheckedEntry(ListItem item) {
  if (item.isDeleted || !item.isCompleted) return null;
  final event = latestCompletion(item);
  if (event == null) return null;
  return CheckedHistoryEntry(event: event, item: _displayItem(item, event));
}

/// Headers and one row per recent item, newest check-off first.
/// Items on the open list are left out.
List<dynamic> buildCheckedHistory({
  required List<ListItem> items,
  required DateTime now,
}) {
  final events = <_DatedEvent>[];
  for (final item in items) {
    if (item.isDeleted || !item.isCompleted) continue;
    final event = latestCompletion(item);
    if (event == null) continue;
    events.add(_DatedEvent(item, event));
  }
  events.sort((a, b) => b.event.completedAt.compareTo(a.event.completedAt));

  final display = <dynamic>[];
  String? currentHeader;
  for (final entry in events) {
    final header = completionHeader(entry.event.completedAt, now);
    if (header != currentHeader) {
      display.add(header);
      currentHeader = header;
    }
    display.add(CheckedHistoryEntry(
      event: entry.event,
      item: _displayItem(entry.item, entry.event),
    ));
  }
  return display;
}

bool isLatestCompletion(CompletionEvent event, List<CompletionEvent> log) {
  for (final other in log) {
    if (other.id == event.id) continue;
    if (other.completedAt.isAfter(event.completedAt)) return false;
  }
  return true;
}

CompletionEvent completionFromItem(ListItem item, DateTime completedAt) {
  return CompletionEvent(
    id: completionEventId(item.id, completedAt),
    itemId: item.id,
    title: item.title,
    category: item.category,
    type: item.type,
    attributeRows: List<String>.from(item.attributeRows),
    unit: item.unit,
    quantity: item.quantity,
    completedAt: completedAt,
  );
}

String completionHeader(DateTime completedAt, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  final itemDate = DateTime(completedAt.year, completedAt.month, completedAt.day);
  if (itemDate == today) return 'Today';
  if (itemDate == today.subtract(const Duration(days: 1))) return 'Yesterday';
  final thisWeekStart = today.subtract(const Duration(days: 7));
  if (!itemDate.isBefore(thisWeekStart)) return 'This Week';
  final thisMonthStart = DateTime(now.year, now.month, 1);
  if (!itemDate.isBefore(thisMonthStart)) return 'This Month';
  final thisYearStart = DateTime(now.year, 1, 1);
  if (!itemDate.isBefore(thisYearStart)) return 'This Year';
  return 'A Long Time Ago';
}

ListItem _displayItem(ListItem source, CompletionEvent event) {
  return ListItem(
    id: source.id,
    title: event.title,
    attributeRows: event.attributeRows,
    category: event.category,
    type: event.type,
    unit: event.unit,
    quantity: event.quantity,
    nWrap: source.nWrap,
    nTagRows: source.nTagRows,
    isCompleted: true,
    completedAt: event.completedAt,
    completionLog: source.completionLog,
  );
}

class _DatedEvent {
  final ListItem item;
  final CompletionEvent event;

  const _DatedEvent(this.item, this.event);
}

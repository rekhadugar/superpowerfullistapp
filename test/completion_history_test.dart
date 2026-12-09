import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/engine/completion_history.dart';
import 'package:listicle_v2/models/completion_event.dart';
import 'package:listicle_v2/models/list_item.dart';

void main() {
  test('a checked item with no log gets one line from its completed time', () {
    final checkedAt = DateTime(2026, 12, 8, 9);
    final items = itemsWithBackfilledLog([
      ListItem(id: 'milk', title: 'Milk', isCompleted: true, completedAt: checkedAt),
      ListItem(id: 'open', title: 'Eggs'),
    ]);

    expect(items.first.completionLog, hasLength(1));
    expect(items.first.completionLog.first.id, completionEventId('milk', checkedAt));
    expect(items.last.completionLog, isEmpty);
    expect(completionLogsChanged([
      ListItem(id: 'milk', title: 'Milk', isCompleted: true, completedAt: checkedAt),
      ListItem(id: 'open', title: 'Eggs'),
    ], items).map((item) => item.id), ['milk']);
  });

  test('a completed item appears once, from its latest check-off', () {
    final now = DateTime(2026, 12, 8, 15);
    final item = ListItem(
      id: 'milk',
      title: 'Milk',
      isCompleted: true,
      completedAt: DateTime(2026, 12, 8, 11),
      completionLog: [
        completionFromItem(
          ListItem(id: 'milk', title: 'Milk'),
          DateTime(2026, 12, 5, 8),
        ),
        completionFromItem(
          ListItem(id: 'milk', title: 'Milk'),
          DateTime(2026, 12, 8, 11),
        ),
      ],
    );

    final display = buildCheckedHistory(items: [item], now: now);

    expect(display.whereType<String>(), ['Today']);
    final rows = display.whereType<CheckedHistoryEntry>().toList();
    expect(rows, hasLength(1));
    expect(rows.first.event.completedAt, DateTime(2026, 12, 8, 11));
    expect(isLatestCompletion(rows.first.event, item.completionLog), isTrue);
  });

  test('an item on the list is left out of recent and its log is cleared', () {
    final checkedAt = DateTime(2026, 12, 8, 11);
    final listed = ListItem(
      id: 'milk',
      title: 'Milk',
      isCompleted: false,
      completionLog: [
        completionFromItem(ListItem(id: 'milk', title: 'Milk'), checkedAt),
      ],
    );

    final cleared = withoutRecentWhileListed([listed]);
    expect(cleared.first.completionLog, isEmpty);
    final display = buildCheckedHistory(items: cleared, now: DateTime(2026, 12, 8, 15));
    expect(display.whereType<CheckedHistoryEntry>(), isEmpty);
  });
}

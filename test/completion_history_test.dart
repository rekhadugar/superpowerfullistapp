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

  test('two check-offs of the same item both stay on the completed screen', () {
    final now = DateTime(2026, 12, 8, 15);
    final item = ListItem(
      id: 'milk',
      title: 'Milk',
      isCompleted: false,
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

    expect(display.whereType<String>(), ['Today', 'This Week']);
    final rows = display.whereType<CheckedHistoryEntry>().toList();
    expect(rows, hasLength(2));
    expect(rows.first.event.completedAt, DateTime(2026, 12, 8, 11));
    expect(isLatestCompletion(rows.first.event, item.completionLog), isTrue);
    expect(isLatestCompletion(rows.last.event, item.completionLog), isFalse);
  });

  test('putting the item back on the list keeps the history line', () {
    final checkedAt = DateTime(2026, 12, 8, 11);
    final logged = ListItem(
      id: 'milk',
      title: 'Milk',
      isCompleted: true,
      completedAt: checkedAt,
      completionLog: [
        completionFromItem(ListItem(id: 'milk', title: 'Milk'), checkedAt),
      ],
    );
    final reopened = logged.copyWith(isCompleted: false, clearCompletedAt: true);

    expect(reopened.completedAt, isNull);
    expect(reopened.completionLog, hasLength(1));
    final display = buildCheckedHistory(items: [reopened], now: DateTime(2026, 12, 8, 15));
    expect(display.whereType<CheckedHistoryEntry>(), hasLength(1));
  });
}

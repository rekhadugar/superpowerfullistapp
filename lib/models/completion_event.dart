/// One check-off of an item. Several events can belong to the same item.
class CompletionEvent {
  final String id;
  final String itemId;
  final String title;
  final String category;
  final String type;
  final List<String> attributeRows;
  final String unit;
  final double quantity;
  final DateTime completedAt;

  const CompletionEvent({
    required this.id,
    required this.itemId,
    required this.title,
    required this.category,
    required this.type,
    required this.attributeRows,
    required this.unit,
    required this.quantity,
    required this.completedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'at': completedAt.toIso8601String(),
      'title': title,
      'category': category,
      'type': type,
      'attributeRows': attributeRows,
      'unit': unit,
      'quantity': quantity,
    };
  }

  static CompletionEvent? fromMap(String itemId, Map<String, dynamic> map) {
    final completedAt = DateTime.tryParse(map['at']?.toString() ?? '');
    if (completedAt == null || itemId.isEmpty) return null;
    return CompletionEvent(
      id: completionEventId(itemId, completedAt),
      itemId: itemId,
      title: map['title']?.toString() ?? '',
      category: map['category']?.toString() ?? 'Everything Else',
      type: map['type']?.toString() ?? 'Any',
      attributeRows: List<String>.from(map['attributeRows'] ?? const []),
      unit: map['unit']?.toString() ?? 'pcs',
      quantity: (map['quantity'] as num?)?.toDouble() ?? 0,
      completedAt: completedAt,
    );
  }
}

/// Result of removing one history line, so undo can put that line back.
class HistoryLineRemoval {
  final CompletionEvent event;
  final bool itemRemoved;

  const HistoryLineRemoval(this.event, this.itemRemoved);
}

String completionEventId(String itemId, DateTime completedAt) {
  return '${itemId}_${completedAt.microsecondsSinceEpoch}';
}

List<CompletionEvent> readCompletionLog(String itemId, dynamic raw) {
  if (itemId.isEmpty || raw is! List) return const [];
  final events = <CompletionEvent>[];
  for (final entry in raw) {
    if (entry is! Map) continue;
    final event = CompletionEvent.fromMap(itemId, Map<String, dynamic>.from(entry));
    if (event != null) events.add(event);
  }
  return events;
}

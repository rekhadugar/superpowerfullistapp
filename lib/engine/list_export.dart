import 'package:csv/csv.dart';

import '../models/list_item.dart';
import 'quantity_format.dart';

/// One shopping list and the items that should appear in a copy of it.
class ExportList {
  final String name;
  final List<ListItem> items;

  const ExportList({required this.name, required this.items});
}

/// Items still on the list. Checked-off and deleted rows stay out of the copy.
List<ListItem> exportableItems(Iterable<ListItem> items) {
  return items.where((item) => !item.isDeleted && !item.isCompleted).toList();
}

/// Readable copy of one list, grouped by category.
String listAsText(String name, Iterable<ListItem> items) {
  final active = exportableItems(items);
  final buffer = StringBuffer(name.trim().isEmpty ? 'List' : name.trim());
  if (active.isEmpty) {
    buffer.write('\n\nNo items.');
    return buffer.toString();
  }

  final byCategory = <String, List<ListItem>>{};
  for (final item in active) {
    final category = item.category.trim().isEmpty ? 'Everything Else' : item.category.trim();
    byCategory.putIfAbsent(category, () => []).add(item);
  }
  final categories = byCategory.keys.toList()..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  for (final category in categories) {
    final rows = byCategory[category]!
      ..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    buffer
      ..write('\n\n')
      ..write(category);
    for (final item in rows) {
      buffer
        ..write('\n- ')
        ..write(exportLine(item));
    }
  }
  return buffer.toString();
}

/// Readable copy of every list, one section after another.
String listsAsText(List<ExportList> lists) {
  if (lists.isEmpty) return 'No lists.';
  return lists.map((list) => listAsText(list.name, list.items)).join('\n\n');
}

/// One CSV for every list passed in. The first row is the header.
String listsAsCsv(List<ExportList> lists) {
  final rows = <List<String>>[
    ['List', 'Item', 'Quantity', 'Unit', 'Store', 'Category', 'Tags'],
  ];
  for (final list in lists) {
    final active = exportableItems(list.items)
      ..sort((a, b) {
        final category = a.category.toLowerCase().compareTo(b.category.toLowerCase());
        if (category != 0) return category;
        return a.title.toLowerCase().compareTo(b.title.toLowerCase());
      });
    for (final item in active) {
      rows.add([
        list.name,
        item.title,
        item.quantity > 0 ? formatQuantity(item.quantity) : '',
        item.quantity > 0 ? item.unit.trim() : '',
        _storeLabel(item),
        item.category,
        item.attributeRows.where((tag) => tag.trim().isNotEmpty).join('; '),
      ]);
    }
  }
  return csv.encode(rows);
}

String exportLine(ListItem item) {
  final parts = <String>[item.title];
  if (item.quantity > 0) {
    final unit = item.unit.trim();
    final count = formatQuantity(item.quantity);
    parts[0] = unit.isEmpty ? '${item.title} - $count' : '${item.title} - $count $unit';
  }
  final store = _storeLabel(item);
  if (store.isNotEmpty) parts.add(store);
  final tags = item.attributeRows.where((tag) => tag.trim().isNotEmpty).join(', ');
  if (tags.isNotEmpty) parts.add(tags);
  return parts.join(' · ');
}

/// A file name that can be saved from a share sheet.
String exportFileName(String name, String extension) {
  final cleaned = name
      .trim()
      .replaceAll(RegExp(r'[\\/:*?"<>|]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  final base = cleaned.isEmpty ? 'Listicle' : cleaned;
  return '$base.$extension';
}

String _storeLabel(ListItem item) {
  final store = item.type.trim();
  if (store.isEmpty || store == 'Any') return '';
  return store;
}

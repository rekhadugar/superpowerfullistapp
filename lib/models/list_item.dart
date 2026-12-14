import 'completion_event.dart';

const Object _keepSource = Object();

String? _readSource(dynamic value) {
  final text = value?.toString().trim() ?? '';
  if (text.isEmpty || text == 'null') return null;
  return text;
}

class ListItem {
  final String id;
  final String title;
  final List<String> attributeRows;

  // --- Store-Routing & Grouping Schema ---
  final String category;
  final String type;
  final List<String> locations;
  final List<String> excludedLocations; // NEW: The Banish List

  // --- State flags ---
  final bool isCompleted;
  final bool isDeleted;
  final DateTime? completedAt;
  final List<CompletionEvent> completionLog;

  // --- Item Quantity ---
  final double quantity;
  final String unit;
  final String? categorizationSource;

  // --- Layout Geometry ---
  final int nWrap;
  final int nTagRows;

  // --- Fractional Multi-Indexing ---
  final double typeOrder;
  final double categoryOrder;
  final double globalCustomOrder;

  ListItem({
    required this.id,
    required this.title,
    this.attributeRows = const [],
    this.category = "Everything Else",
    this.type = "Any",
    this.locations = const [],
    this.excludedLocations = const [], // NEW
    this.isCompleted = false,
    this.isDeleted = false,
    this.completedAt,
    this.completionLog = const [],
    this.quantity = 0.0,
    this.unit = 'pcs',
    this.categorizationSource,
    this.nWrap = 0,
    this.nTagRows = 0,
    this.typeOrder = 0.0,
    this.categoryOrder = 0.0,
    this.globalCustomOrder = 0.0,
  });

  ListItem copyWith({
    String? id, // FIXED: Added id parameter for copying items
    String? title,
    List<String>? attributeRows,
    String? category,
    String? type,
    List<String>? locations,
    List<String>? excludedLocations,
    bool? isCompleted,
    bool? isDeleted,
    DateTime? completedAt,
    bool clearCompletedAt = false,
    List<CompletionEvent>? completionLog,
    double? quantity,
    String? unit,
    Object? categorizationSource = _keepSource,
    int? nWrap,
    int? nTagRows,
    double? typeOrder,
    double? categoryOrder,
    double? globalCustomOrder,
  }) {
    return ListItem(
      id: id ?? this.id, // FIXED: Uses the new id if provided, otherwise falls back to current
      title: title ?? this.title,
      attributeRows: attributeRows ?? this.attributeRows,
      category: category ?? this.category,
      type: type ?? this.type,
      locations: locations ?? this.locations,
      excludedLocations: excludedLocations ?? this.excludedLocations,
      isCompleted: isCompleted ?? this.isCompleted,
      isDeleted: isDeleted ?? this.isDeleted,
      completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
      completionLog: completionLog ?? this.completionLog,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      categorizationSource: identical(categorizationSource, _keepSource)
          ? this.categorizationSource
          : categorizationSource as String?,
      nWrap: nWrap ?? this.nWrap,
      nTagRows: nTagRows ?? this.nTagRows,
      typeOrder: typeOrder ?? this.typeOrder,
      categoryOrder: categoryOrder ?? this.categoryOrder,
      globalCustomOrder: globalCustomOrder ?? this.globalCustomOrder,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'attributeRows': attributeRows,
      'category': category,
      'type': type,
      'locations': locations,
      'excludedLocations': excludedLocations, // NEW
      'isCompleted': isCompleted,
      'isDeleted': isDeleted,
      'completedAt': completedAt?.toIso8601String(),
      'completionLog': completionLog.map((event) => event.toMap()).toList(),
      'quantity': quantity,
      'unit': unit,
      'categorizationSource': categorizationSource,
      'nWrap': nWrap,
      'nTagRows': nTagRows,
      'typeOrder': typeOrder,
      'categoryOrder': categoryOrder,
      'globalCustomOrder': globalCustomOrder,
    };
  }

  factory ListItem.fromMap(Map<String, dynamic> map) {
    return ListItem(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      attributeRows: List<String>.from(map['attributeRows'] ?? []),
      category: map['category'] ?? 'Everything Else',
      type: map['type'] ?? 'Any',
      locations: List<String>.from(map['locations'] ?? []),
      excludedLocations: List<String>.from(map['excludedLocations'] ?? []), // NEW
      isCompleted: map['isCompleted'] ?? false,
      isDeleted: map['isDeleted'] ?? false,
      completedAt: map['completedAt'] != null ? DateTime.tryParse(map['completedAt']) : null,
      completionLog: readCompletionLog(map['id']?.toString() ?? '', map['completionLog']),
      quantity: (map['quantity'] as num?)?.toDouble() ?? 0,
      unit: map['unit'] ?? 'pcs',
      categorizationSource: _readSource(map['categorizationSource']),
      nWrap: map['nWrap']?.toInt() ?? 0,
      nTagRows: map['nTagRows']?.toInt() ?? 0,
      typeOrder: (map['typeOrder'] ?? 0.0).toDouble(),
      categoryOrder: (map['categoryOrder'] ?? 0.0).toDouble(),
      globalCustomOrder: (map['globalCustomOrder'] ?? 0.0).toDouble(),
    );
  }
}
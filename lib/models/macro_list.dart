class MacroList {
  final String id;
  final String name;
  final String typeId;
  final double displayOrder;
  final DateTime createdAt;
  final List<String> editors;
  final String ownerId;
  final int activeItemCount;
  final Map<String, String> editorProfiles; // NEW: Denormalized profile cache {uid: displayName}

  MacroList({
    required this.id,
    required this.name,
    required this.typeId,
    this.displayOrder = 100.0,
    required this.createdAt,
    required this.editors,
    required this.ownerId,
    this.activeItemCount = -1,
    required this.editorProfiles, // NEW
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'typeId': typeId,
      'displayOrder': displayOrder,
      'createdAt': createdAt.toIso8601String(),
      'editors': editors,
      'ownerId': ownerId,
      'activeItemCount': activeItemCount,
      'editorProfiles': editorProfiles, // NEW
    };
  }

  factory MacroList.fromMap(Map<String, dynamic> map) {
    return MacroList(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      typeId: map['typeId'] ?? 'sys_shopping',
      displayOrder: (map['displayOrder'] ?? 100).toDouble(),
      createdAt: map['createdAt'] != null
          ? DateTime.parse(map['createdAt'])
          : DateTime.now(),
      editors: List<String>.from(map['editors'] ?? []),
      ownerId: map['ownerId'] ?? '',
      activeItemCount: map['activeItemCount'] ?? -1,
      // NEW: Safely parse the map from Firestore
      editorProfiles: Map<String, String>.from(map['editorProfiles'] ?? {}),
    );
  }

  MacroList copyWith({
    String? name,
    String? typeId,
    double? displayOrder,
    List<String>? editors,
    String? ownerId,
    int? activeItemCount,
    Map<String, String>? editorProfiles,
  }) {
    return MacroList(
      id: id,
      name: name ?? this.name,
      typeId: typeId ?? this.typeId,
      displayOrder: displayOrder ?? this.displayOrder,
      createdAt: createdAt,
      editors: editors ?? this.editors,
      ownerId: ownerId ?? this.ownerId,
      activeItemCount: activeItemCount ?? this.activeItemCount,
      editorProfiles: editorProfiles ?? this.editorProfiles, // NEW
    );
  }
}
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../engine/aisle_path.dart';
import '../engine/canonical_aisles.dart';
import '../engine/default_sort.dart';
import '../engine/quick_add_defaults.dart';
import '../engine/sort_mode_engine.dart';
import '../models/settings_models.dart';
import '../models/app_list_type.dart';

class SettingsProvider extends ChangeNotifier {
  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;

  // --- DYNAMIC TAXONOMY STATE ---
  List<AppListType> _customTypes = [];

  // Data Maps keyed by AppListType.id
  Map<String, List<GroupConfig>> _axis1Groups = {};
  Map<String, List<GroupConfig>> _axis2Groups = {};

  Map<String, bool> _anchorAxis1ToTop = {};
  Map<String, bool> _anchorAxis2ToTop = {};

  /// typeId -> store key -> category names in walk order.
  Map<String, Map<String, List<String>>> _storeAislePaths = {};

  /// typeId -> sort key. Missing means the original grouping.
  Map<String, String> _typeDefaultSort = {};

  /// listId -> sort key. Missing means the list has not chosen its own sort.
  Map<String, String> _listSort = {};

  /// typeId -> unit used when a typed item does not name one.
  Map<String, String> _quickAddUnit = {};

  /// typeId -> listId used when a typed item does not name a list.
  Map<String, String> _quickAddList = {};

  String _fallbackAisle = fallbackAisleName;
  String get fallbackAisle => _fallbackAisle;

  List<AppListType> get allTypes => [...AppListType.systemDefaults, ..._customTypes];

  SettingsProvider() {
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();

    // 1. Load Custom Types
    final customTypesJson = prefs.getString('custom_list_types');
    if (customTypesJson != null) {
      final List<dynamic> decoded = jsonDecode(customTypesJson);
      _customTypes = decoded.map((m) => AppListType.fromMap(m)).toList();
    }

    // 2. Load Maps (Now passes through the Auto-Sanitizer)
    _axis1Groups = _loadGroupMap(prefs, 'map_axis1_groups');
    _axis2Groups = _loadGroupMap(prefs, 'map_axis2_groups');

    // 3. Load Anchors
    _anchorAxis1ToTop = _loadAnchorMap(prefs, 'map_anchor_axis1');
    _anchorAxis2ToTop = _loadAnchorMap(prefs, 'map_anchor_axis2');
    _storeAislePaths = _loadAislePaths(prefs);
    _typeDefaultSort = _loadStringMap(prefs, 'default_sort_by_type');
    _listSort = _loadStringMap(prefs, 'list_sort_by_id');
    _quickAddUnit = _loadStringMap(prefs, 'quick_add_unit_by_type');
    _quickAddList = _loadStringMap(prefs, 'quick_add_list_by_type');
    _fallbackAisle = prefs.getString('fallback_aisle_sys_shopping') ?? fallbackAisleName;

    // 4. Factory Initialization
    _ensureSystemDefaultsExist();

    for (var type in allTypes) {
      _enforceAnchorLogic(type.id, isAxis1: true);
      _enforceAnchorLogic(type.id, isAxis1: false);
    }

    _isInitialized = true;
    notifyListeners();
  }

  // FIXED: Added an Auto-Sanitizer to repair corrupted duplicate IDs from previous crashes
  Map<String, List<GroupConfig>> _loadGroupMap(SharedPreferences prefs, String key) {
    final jsonStr = prefs.getString(key);
    if (jsonStr == null) return {};
    final Map<String, dynamic> decoded = jsonDecode(jsonStr);

    return decoded.map((k, v) {
      final list = (v as List).map((item) => GroupConfig.fromMap(item)).toList();

      // SANITIZER: Detects and fixes duplicate IDs on load
      final Set<String> seenIds = {};
      for (int i = 0; i < list.length; i++) {
        if (seenIds.contains(list[i].id)) {
          // If duplicate found, append a safe unique string
          list[i] = list[i].copyWith(id: '${list[i].id}_repaired_$i');
        }
        seenIds.add(list[i].id);
      }

      return MapEntry(k, list);
    });
  }

  Map<String, bool> _loadAnchorMap(SharedPreferences prefs, String key) {
    final jsonStr = prefs.getString(key);
    if (jsonStr == null) return {};
    final Map<String, dynamic> decoded = jsonDecode(jsonStr);
    return decoded.map((k, v) => MapEntry(k, v as bool));
  }

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('custom_list_types', jsonEncode(_customTypes.map((t) => t.toMap()).toList()));

    final axis1Enc = _axis1Groups.map((k, v) => MapEntry(k, v.map((g) => g.toMap()).toList()));
    final axis2Enc = _axis2Groups.map((k, v) => MapEntry(k, v.map((g) => g.toMap()).toList()));

    await prefs.setString('map_axis1_groups', jsonEncode(axis1Enc));
    await prefs.setString('map_axis2_groups', jsonEncode(axis2Enc));
    await prefs.setString('map_anchor_axis1', jsonEncode(_anchorAxis1ToTop));
    await prefs.setString('map_anchor_axis2', jsonEncode(_anchorAxis2ToTop));
    await prefs.setString('map_store_aisle_paths', jsonEncode(_storeAislePaths));
    await prefs.setString('default_sort_by_type', jsonEncode(_typeDefaultSort));
    await prefs.setString('list_sort_by_id', jsonEncode(_listSort));
    await prefs.setString('quick_add_unit_by_type', jsonEncode(_quickAddUnit));
    await prefs.setString('quick_add_list_by_type', jsonEncode(_quickAddList));
    await prefs.setString('fallback_aisle_sys_shopping', _fallbackAisle);
  }

  void setFallbackAisle(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty || trimmed == _fallbackAisle) return;
    _fallbackAisle = trimmed;
    _saveSettings();
    notifyListeners();
  }

  Map<String, String> _loadStringMap(SharedPreferences prefs, String key) {
    final jsonStr = prefs.getString(key);
    if (jsonStr == null) return {};
    final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
    return decoded.map((id, value) => MapEntry(id, value.toString()));
  }

  SortMode defaultSortFor(String typeId) => sortModeFromKey(_typeDefaultSort[typeId]);

  SortMode sortForOpenList(String listId) => openListSort(savedListKey: _listSort[listId]);

  String? savedListSortKey(String listId) => _listSort[listId];

  void setDefaultSort(String typeId, SortMode mode) {
    final key = sortModeKey(mode);
    if (_typeDefaultSort[typeId] == key) return;
    _typeDefaultSort[typeId] = key;
    notifyListeners();
    _saveSettings();
  }

  void setListSort(String listId, SortMode mode) {
    final key = sortModeKey(mode);
    if (_listSort[listId] == key) return;
    _listSort[listId] = key;
    notifyListeners();
    _saveSettings();
  }

  String defaultUnitFor(String typeId) {
    final saved = _quickAddUnit[typeId]?.trim();
    if (saved == null || saved.isEmpty) return unsaidUnit;
    return saved;
  }

  String? preferredAddList(String typeId) => _quickAddList[typeId];

  void setDefaultUnit(String typeId, String unit) {
    final chosen = unit.trim();
    if (chosen.isEmpty || _quickAddUnit[typeId] == chosen) return;
    _quickAddUnit[typeId] = chosen;
    notifyListeners();
    _saveSettings();
  }

  void setPreferredAddList(String typeId, String? listId) {
    if (listId == null) {
      if (_quickAddList.remove(typeId) == null) return;
    } else {
      if (_quickAddList[typeId] == listId) return;
      _quickAddList[typeId] = listId;
    }
    notifyListeners();
    _saveSettings();
  }

  Map<String, Map<String, List<String>>> _loadAislePaths(SharedPreferences prefs) {
    final jsonStr = prefs.getString('map_store_aisle_paths');
    if (jsonStr == null) return {};
    final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
    return decoded.map((typeId, stores) {
      final storeMap = (stores as Map).map((store, categories) {
        return MapEntry(store.toString(), List<String>.from(categories as List));
      });
      return MapEntry(typeId, Map<String, List<String>>.from(storeMap));
    });
  }

  void _ensureSystemDefaultsExist() {
    if (!_axis1Groups.containsKey(AppListType.shopping.id)) {
      _axis1Groups[AppListType.shopping.id] = [
        GroupConfig(id: 'default_s1', name: 'Any', isLocked: true),
        GroupConfig(id: 's1', name: 'Costco'),
        GroupConfig(id: 's2', name: 'Target'),
        GroupConfig(id: 's3', name: 'Walmart'),
      ];
    }
    if (!_axis2Groups.containsKey(AppListType.shopping.id)) {
      _axis2Groups[AppListType.shopping.id] = canonicalShoppingAisles();
    } else {
      _axis2Groups[AppListType.shopping.id] = mergeMissingCanonicalAisles(
        _axis2Groups[AppListType.shopping.id]!,
      );
    }

    for (var type in AppListType.systemDefaults) {
      if (!_axis1Groups.containsKey(type.id)) {
        _axis1Groups[type.id] = [GroupConfig(id: '${type.id}_a1_def', name: 'Any', isLocked: true)];
      }
      if (!_axis2Groups.containsKey(type.id)) {
        _axis2Groups[type.id] = [GroupConfig(id: '${type.id}_a2_def', name: 'Everything Else', isLocked: true)];
      }
    }
  }

  // --- PUBLIC GETTERS ---
  List<GroupConfig> getAxis1Groups(String typeId) => _axis1Groups[typeId] ?? [];
  List<GroupConfig> getAxis2Groups(String typeId) => _axis2Groups[typeId] ?? [];

  bool getAnchorAxis1(String typeId) => _anchorAxis1ToTop[typeId] ?? false;
  bool getAnchorAxis2(String typeId) => _anchorAxis2ToTop[typeId] ?? false;

  AppListType getTypeById(String typeId) {
    return allTypes.firstWhere((t) => t.id == typeId, orElse: () => AppListType.shopping);
  }

  List<String> aislePathFor(String typeId, String storeName) {
    final defaults = getAxis2Groups(typeId).map((group) => group.name).toList();
    final saved = _storeAislePaths[typeId]?[aisleStoreKey(storeName)];
    return resolveAislePath(defaultOrder: defaults, savedOrder: saved);
  }

  bool hasCustomAislePath(String typeId, String storeName) {
    return _storeAislePaths[typeId]?.containsKey(aisleStoreKey(storeName)) ?? false;
  }

  void reorderAislePath(String typeId, String storeName, int oldIndex, int newIndex) {
    final current = List<String>.from(aislePathFor(typeId, storeName));
    if (oldIndex < 0 || oldIndex >= current.length) return;
    if (newIndex < 0 || newIndex >= current.length) return;
    if (oldIndex == newIndex) return;

    final moved = current.removeAt(oldIndex);
    current.insert(newIndex, moved);
    _storeAislePaths.putIfAbsent(typeId, () => {})[aisleStoreKey(storeName)] = current;
    _saveSettings();
    notifyListeners();
  }

  void clearAislePath(String typeId, String storeName) {
    final removed = _storeAislePaths[typeId]?.remove(aisleStoreKey(storeName));
    if (removed == null) return;
    _saveSettings();
    notifyListeners();
  }

  // --- CUSTOM TYPE MANAGEMENT ---
  void createCustomType(String name, String axis1Label, String axis2Label) {
    final newType = AppListType(
      id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
      name: name.trim(),
      axis1Label: axis1Label.trim(),
      axis2Label: axis2Label.trim(),
      iconCodePoint: Icons.folder_special_outlined.codePoint,
    );
    _customTypes.add(newType);

    _axis1Groups[newType.id] = [GroupConfig(id: '${newType.id}_a1_def', name: 'Any', isLocked: true)];
    _axis2Groups[newType.id] = [GroupConfig(id: '${newType.id}_a2_def', name: 'Everything Else', isLocked: true)];

    _saveSettings();
    notifyListeners();
  }

  // --- GROUP OPERATIONS ---
  void toggleAnchor(String typeId, {required bool isAxis1}) {
    if (isAxis1) {
      _anchorAxis1ToTop[typeId] = !(_anchorAxis1ToTop[typeId] ?? false);
    } else {
      _anchorAxis2ToTop[typeId] = !(_anchorAxis2ToTop[typeId] ?? false);
    }
    _enforceAnchorLogic(typeId, isAxis1: isAxis1);
    _saveSettings();
    notifyListeners();
  }

  void _enforceAnchorLogic(String typeId, {required bool isAxis1}) {
    final groups = isAxis1 ? _axis1Groups[typeId] : _axis2Groups[typeId];
    if (groups == null) return;

    final anchorToTop = isAxis1 ? getAnchorAxis1(typeId) : getAnchorAxis2(typeId);
    final lockedIndex = groups.indexWhere((g) => g.isLocked);

    if (lockedIndex != -1) {
      final locked = groups.removeAt(lockedIndex);
      anchorToTop ? groups.insert(0, locked) : groups.add(locked);
    }
  }

  void addGroup(String typeId, String name, String subtitle, {required bool isAxis1}) {
    final groups = isAxis1 ? _axis1Groups[typeId] : _axis2Groups[typeId];
    if (groups != null) {
      // FIXED: Uses Microseconds + Hashcode to guarantee unique IDs during fast loop seeding
      final safeId = '${DateTime.now().microsecondsSinceEpoch}_${name.hashCode}';

      groups.add(GroupConfig(
        id: safeId,
        name: name.trim(),
        subtitle: subtitle.trim(),
      ));
      _enforceAnchorLogic(typeId, isAxis1: isAxis1);
      _saveSettings();
      notifyListeners();
    }
  }

  void updateGroup(String typeId, String groupId, String newName, String newSubtitle, {required bool isAxis1}) {
    final groups = isAxis1 ? _axis1Groups[typeId] : _axis2Groups[typeId];
    if (groups != null) {
      final index = groups.indexWhere((g) => g.id == groupId);
      if (index != -1 && !groups[index].isLocked) {
        final oldName = groups[index].name;
        final renamed = newName.trim();
        groups[index] = groups[index].copyWith(name: renamed, subtitle: newSubtitle.trim());
        final paths = _storeAislePaths[typeId];
        if (paths != null && oldName != renamed) {
          _storeAislePaths[typeId] = isAxis1
              ? renameAisleStore(paths, oldName, renamed)
              : renameAisleCategory(paths, oldName, renamed);
        }
        _saveSettings();
        notifyListeners();
      }
    }
  }

  void deleteGroup(String typeId, String groupId, {required bool isAxis1}) {
    final groups = isAxis1 ? _axis1Groups[typeId] : _axis2Groups[typeId];
    if (groups != null) {
      final index = groups.indexWhere((g) => g.id == groupId && !g.isLocked);
      if (index == -1) return;
      final removed = groups.removeAt(index);
      final paths = _storeAislePaths[typeId];
      if (paths != null) {
        if (isAxis1) {
          paths.remove(aisleStoreKey(removed.name));
        } else {
          _storeAislePaths[typeId] = removeAisleCategory(paths, removed.name);
        }
      }
      _saveSettings();
      notifyListeners();
    }
  }

  void reorderGroups(String typeId, int oldIndex, int newIndex, {required bool isAxis1}) {
    final groups = isAxis1 ? _axis1Groups[typeId] : _axis2Groups[typeId];
    if (groups == null) return;

    if (oldIndex < 0 || oldIndex >= groups.length) return;
    if (newIndex < 0 || newIndex >= groups.length) return;
    if (oldIndex == newIndex || groups[oldIndex].isLocked) return;

    final item = groups.removeAt(oldIndex);
    groups.insert(newIndex, item);
    _enforceAnchorLogic(typeId, isAxis1: isAxis1);
    _saveSettings();
    notifyListeners();
  }

  // --- CASCADING DELETE PROTOCOL ---
  void deleteCustomType(String typeId) {
    // 1. Failsafe: Prevent deletion of core system types
    if (AppListType.systemDefaults.any((sys) => sys.id == typeId)) return;

    // 2. Remove the Type
    _customTypes.removeWhere((t) => t.id == typeId);

    // 3. Wipe the associated group dictionaries and anchors
    _axis1Groups.remove(typeId);
    _axis2Groups.remove(typeId);
    _anchorAxis1ToTop.remove(typeId);
    _anchorAxis2ToTop.remove(typeId);
    _storeAislePaths.remove(typeId);

    _saveSettings();
    notifyListeners();
  }
}
import 'sort_mode_engine.dart';

/// The choices an open list and the type default both offer.
const List<SortMode> listSortChoices = [
  SortMode.categories,
  SortMode.types,
  SortMode.az,
  SortMode.customFlat,
];

/// Lists created before a per-list sort was saved keep grouping by the second axis.
const SortMode unsortedListSort = SortMode.categories;

String sortModeKey(SortMode mode) {
  switch (mode) {
    case SortMode.types:
      return 'types';
    case SortMode.categories:
      return 'categories';
    case SortMode.az:
      return 'az';
    case SortMode.za:
      return 'za';
    case SortMode.customFlat:
      return 'custom';
  }
}

SortMode sortModeFromKey(String? raw) {
  switch (raw) {
    case 'types':
      return SortMode.types;
    case 'az':
      return SortMode.az;
    case 'za':
      return SortMode.za;
    case 'custom':
      return SortMode.customFlat;
    default:
      return SortMode.categories;
  }
}

String sortModeLabel(SortMode mode, {required String axis1Label, required String axis2Label}) {
  switch (mode) {
    case SortMode.types:
      return axis1Label;
    case SortMode.categories:
      return axis2Label;
    case SortMode.az:
      return 'A-Z';
    case SortMode.za:
      return 'Z-A';
    case SortMode.customFlat:
      return 'Custom Layout';
  }
}

/// A list keeps the sort saved on it. A list with nothing saved stays on the
/// original grouping, even when that type's default later changes.
SortMode openListSort({String? savedListKey}) {
  if (savedListKey == null) return unsortedListSort;
  return sortModeFromKey(savedListKey);
}

/// A new list copies the type default at the moment it is created.
SortMode sortForNewList(SortMode typeDefault) => typeDefault;

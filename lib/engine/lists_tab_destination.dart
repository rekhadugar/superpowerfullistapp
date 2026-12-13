import 'dart:ui';

/// Where the Lists tab goes after it is tapped.
class ListsTabDestination {
  final bool pickerOpen;

  const ListsTabDestination({required this.pickerOpen});

  /// On the Lists tab, the tap flips between the open list and the selection page.
  /// From another tab, the tap opens the last list.
  static ListsTabDestination afterListsTap({
    required bool onListsTab,
    required bool pickerOpen,
  }) {
    if (!onListsTab) {
      return const ListsTabDestination(pickerOpen: false);
    }
    return ListsTabDestination(pickerOpen: !pickerOpen);
  }
}

/// Side slide between the open list and the selection page.
/// `t` is 0 on the open list and 1 when the selection page covers it.
/// Other Lists motions live in `list_picker_transition.dart`.
class ListPickerSlide {
  static Offset listOffset(double t) => Offset(t.clamp(0.0, 1.0), 0);

  static Offset selectionOffset(double t) => Offset(t.clamp(0.0, 1.0) - 1, 0);
}

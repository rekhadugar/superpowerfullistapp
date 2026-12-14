import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../engine/canonical_aisles.dart';
import '../engine/combined_list.dart';
import '../engine/list_card_facts.dart';
import '../engine/list_picker_transition.dart';
import '../engine/list_selection.dart';
import '../models/app_list_type.dart';
import '../models/macro_list.dart';
import '../providers/macro_list_provider.dart';
import '../theme/app_constants.dart';
import '../theme/app_theme.dart';
import '../widgets/list_picker_flight.dart';
import '../widgets/list_selection_card.dart';
import '../widgets/page_title_bar.dart';
import '../widgets/slide_page_route.dart';
import '../widgets/section_header.dart';
import '../widgets/share_list_sheet.dart';
import '../widgets/shared_avatars.dart';
import 'create_list_screen.dart';
import 'profile_screen.dart';

/// The page the Lists tab opens over the current list.
class ListSelectionScreen extends StatelessWidget {
  final ValueChanged<String> onOpenList;
  final ValueChanged<String> onOpenCombined;
  final String currentUserId;

  const ListSelectionScreen({
    super.key,
    required this.onOpenList,
    required this.onOpenCombined,
    this.currentUserId = '',
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lists = context.watch<MacroListProvider>();
    final activeId = lists.activeListId;
    final currentUserId = this.currentUserId;
    final bottomInset = MediaQuery.of(context).padding.bottom + AppConstants.listBottomClearance;
    final shopping = shoppingListsForSelection(lists.lists);
    final shoppingType = AppListType.shopping;

    final groups = <Widget>[];
    if (shopping.isNotEmpty) {
      groups.add(SectionHeader(title: shoppingType.name, backgroundColor: Colors.transparent));
      if (showsCombinedList(shopping.length)) {
        final counts = combinedCounts(shopping);
        final updated = latestListUpdate(shopping);
        final countLabel = listCardCounts(active: counts.active, total: counts.total);
        final combinedId = listPickerCardId(combinedTypeId: shoppingTypeId);
        groups.add(ListPickerCardHide(
          id: combinedId,
          child: ListSelectionCard(
            tileKey: ListPickerFlightScope.maybeOf(context)?.cardKey(combinedId),
            title: combinedListTitle(shoppingType.name),
            detail: countLabel.isEmpty ? null : countLabel,
            caption: updated == null ? null : listUpdatedLabel(updated, DateTime.now()),
            selected: lists.combinedTypeId == shoppingTypeId,
            onTap: () => onOpenCombined(shoppingTypeId),
            leading: ListMark(icon: shoppingType.icon),
          ),
        ));
      }
      for (final list in shopping) {
        groups.add(_listCard(
          context,
          list,
          lists.combinedTypeId == null && activeId == list.id,
          currentUserId,
          shoppingType.icon,
        ));
      }
    }

    return DecoratedBox(
      decoration: BoxDecoration(gradient: AppSurfaces.canvas(theme.brightness)),
      child: Column(
        children: [
          PageTitleBar(
            title: 'Lists',
            implyBack: false,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'New list',
                  onPressed: () {
                    Navigator.push(
                      context,
                      SlidePageRoute(builder: (_) => const CreateListScreen(), slide: PageSlide.fromRight),
                    );
                  },
                  icon: const Icon(Icons.add_circle_outline, color: AppColors.primaryAction),
                ),
                IconButton(
                  tooltip: 'Settings',
                  onPressed: () {
                    Navigator.push(
                      context,
                      SlidePageRoute(builder: (_) => const ProfileScreen(showBack: true), slide: PageSlide.fromRight),
                    );
                  },
                  icon: Icon(Icons.settings_outlined, color: theme.textTheme.titleMedium?.color),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.only(bottom: bottomInset),
              children: groups,
            ),
          ),
        ],
      ),
    );
  }

  Widget _listCard(BuildContext context, MacroList list, bool selected, String currentUserId, IconData icon) {
    final counts = listCardCounts(active: list.activeItemCount, total: list.totalItemCount);
    return ListPickerCardHide(
      id: list.id,
      child: ListSelectionCard(
      tileKey: ListPickerFlightScope.maybeOf(context)?.cardKey(list.id),
      title: list.name,
      detail: counts.isEmpty ? null : counts,
      caption: listUpdatedLabel(list.updatedAt ?? list.createdAt, DateTime.now()),
      selected: selected,
      onTap: () => onOpenList(list.id),
      leading: ListMark(icon: icon),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (list.editors.length > 1)
            SharedAvatars(
              profiles: list.editorProfiles,
              currentUserId: currentUserId,
            ),
          IconButton(
            tooltip: 'Share list',
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            onPressed: () => ShareListSheet.show(context, list),
            icon: const Icon(Icons.person_add_alt_1_rounded, color: AppColors.primaryAction),
          ),
        ],
      ),
    ),
    );
  }
}

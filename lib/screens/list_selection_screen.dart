import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../engine/canonical_aisles.dart';
import '../engine/combined_list.dart';
import '../engine/list_card_facts.dart';
import '../engine/list_picker_transition.dart';
import '../engine/list_selection.dart';
import '../models/macro_list.dart';
import '../providers/macro_list_provider.dart';
import '../theme/app_constants.dart';
import '../theme/app_theme.dart';
import '../widgets/list_card_menu.dart';
import '../widgets/list_picker_flight.dart';
import '../widgets/list_selection_card.dart';
import '../widgets/page_title_bar.dart';
import '../widgets/slide_page_route.dart';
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
    final bottomInset = MediaQuery.of(context).padding.bottom + AppConstants.listBottomClearance;
    final shopping = shoppingListsForSelection(lists.lists);
    final showAllItems = showsCombinedList(shopping.length);
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final geometry = FluidGeometry(textScale);

    return DecoratedBox(
      decoration: BoxDecoration(gradient: AppSurfaces.canvas(theme.brightness)),
      child: Column(
        children: [
          PageTitleBar(
            title: 'Lists',
            implyBack: false,
            trailing: IconButton(
              tooltip: 'Settings',
              onPressed: () {
                Navigator.push(
                  context,
                  SlidePageRoute(builder: (_) => const ProfileScreen(showBack: true), slide: PageSlide.fromRight),
                );
              },
              icon: Icon(Icons.settings_outlined, color: theme.textTheme.titleMedium?.color),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(top: AppConstants.listSelectionCardGap),
              children: [
                for (final list in shopping)
                  _listCard(
                    context,
                    list,
                    lists.combinedTypeId == null && activeId == list.id,
                  ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              geometry.horizontalPadding,
              AppConstants.listSelectionPillGap,
              geometry.horizontalPadding,
              bottomInset,
            ),
            child: Row(
              children: [
                Expanded(
                  child: ListSelectionPill(
                    label: '+ New List',
                    onPressed: () {
                      Navigator.push(
                        context,
                        SlidePageRoute(builder: (_) => const CreateListScreen(), slide: PageSlide.fromRight),
                      );
                    },
                  ),
                ),
                if (showAllItems) ...[
                  const SizedBox(width: AppConstants.listSelectionPillGap),
                  Expanded(
                    child: ListPickerCardHide(
                      id: listPickerCardId(combinedTypeId: shoppingTypeId),
                      child: ListSelectionPill(
                        buttonKey: ListPickerFlightScope.maybeOf(context)?.cardKey(
                          listPickerCardId(combinedTypeId: shoppingTypeId),
                        ),
                        label: 'All Items',
                        onPressed: () => onOpenCombined(shoppingTypeId),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _listCard(BuildContext context, MacroList list, bool selected) {
    final count = listCardRatio(active: list.activeItemCount, total: list.totalItemCount);
    return ListPickerCardHide(
      id: list.id,
      child: ListSelectionCard(
        tileKey: ListPickerFlightScope.maybeOf(context)?.cardKey(list.id),
        title: list.name,
        count: count.isEmpty ? null : count,
        selected: selected,
        onTap: () => onOpenList(list.id),
        onMenu: () => ListCardMenu.show(context, list, currentUserId),
      ),
    );
  }
}

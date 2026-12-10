import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../engine/combined_list.dart';
import '../engine/list_card_facts.dart';
import '../models/macro_list.dart';
import '../providers/macro_list_provider.dart';
import '../providers/settings_provider.dart';
import '../services/auth_service.dart';
import '../theme/app_constants.dart';
import '../theme/app_theme.dart';
import '../widgets/list_selection_card.dart';
import '../widgets/page_title_bar.dart';
import '../widgets/slide_page_route.dart';
import '../widgets/section_header.dart';
import '../widgets/share_list_sheet.dart';
import '../widgets/shared_avatars.dart';
import 'create_list_screen.dart';
import 'global_settings_screen.dart';

/// The page the Lists tab opens over the current list.
class ListSelectionScreen extends StatelessWidget {
  final ValueChanged<String> onOpenList;
  final ValueChanged<String> onOpenCombined;

  const ListSelectionScreen({
    super.key,
    required this.onOpenList,
    required this.onOpenCombined,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lists = context.watch<MacroListProvider>();
    final settings = context.watch<SettingsProvider>();
    final activeId = lists.activeListId;
    final currentUserId = AuthService.currentUserId ?? '';
    final bottomInset = MediaQuery.of(context).padding.bottom + AppConstants.listBottomClearance;

    final groups = <Widget>[];

    for (final type in settings.allTypes) {
      final typeLists = lists.lists.where((list) => list.typeId == type.id).toList()
        ..sort((a, b) => a.displayOrder.compareTo(b.displayOrder));
      if (typeLists.isEmpty) continue;

      groups.add(SectionHeader(title: type.name, backgroundColor: Colors.transparent));
      if (showsCombinedList(typeLists.length)) {
        final counts = combinedCounts(typeLists);
        final updated = latestListUpdate(typeLists);
        final countLabel = listCardCounts(active: counts.active, total: counts.total);
        groups.add(ListSelectionCard(
          title: combinedListTitle(type.name),
          detail: countLabel.isEmpty ? null : countLabel,
          caption: updated == null ? null : listUpdatedLabel(updated, DateTime.now()),
          selected: lists.combinedTypeId == type.id,
          onTap: () => onOpenCombined(type.id),
          leading: ListMark(icon: type.icon),
        ));
      }
      for (final list in typeLists) {
        groups.add(_listCard(
          context,
          list,
          lists.combinedTypeId == null && activeId == list.id,
          currentUserId,
          type.icon,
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
                      SlidePageRoute(builder: (_) => const GlobalSettingsScreen(), slide: PageSlide.fromRight),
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
    return ListSelectionCard(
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
    );
  }
}

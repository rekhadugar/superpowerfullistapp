import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../engine/quick_add_defaults.dart';
import '../models/app_list_type.dart';
import '../providers/combined_list_provider.dart';
import '../providers/macro_list_provider.dart';
import '../providers/settings_provider.dart';
import '../theme/app_constants.dart';
import '../widgets/list_selection_card.dart';
import '../widgets/page_title_bar.dart';
import '../widgets/section_header.dart';
import '../widgets/slide_page_route.dart';
import '../widgets/surface_choice_card.dart';

/// The unit and list used when a typed item does not say.
class QuickAddDefaultsScreen extends StatelessWidget {
  const QuickAddDefaultsScreen({super.key});

  String _detail(BuildContext context, AppListType type) {
    final settings = context.read<SettingsProvider>();
    final unit = settings.defaultUnitFor(type.id);
    final lists = context.read<MacroListProvider>().lists.where((list) => list.typeId == type.id).toList();
    final chosen = destinationWhenUnsaid(
      memberIds: lists.map((list) => list.id).toList(),
      preferredId: settings.preferredAddList(type.id),
      lastUsedId: context.read<CombinedListProvider>().lastAddedListId(type.id),
    );
    final name = lists.where((list) => list.id == chosen).firstOrNull?.name;
    if (name == null) return unit;
    return '$unit · $name';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final types = context.watch<SettingsProvider>().allTypes;
    context.watch<MacroListProvider>();
    context.watch<CombinedListProvider>();
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: const PageTitleBar(title: 'Quick add'),
      body: ListView.builder(
        padding: const EdgeInsets.only(top: AppConstants.interElementGap, bottom: 32),
        itemCount: types.length,
        itemBuilder: (context, index) {
          final type = types[index];
          return ListSelectionCard(
            title: type.name,
            detail: _detail(context, type),
            leading: ListMark(icon: type.icon),
            trailing: const Icon(Icons.chevron_right_rounded, color: Colors.grey),
            onTap: () => Navigator.push(
              context,
              SlidePageRoute(builder: (_) => QuickAddTypeScreen(type: type), slide: PageSlide.fromRight),
            ),
          );
        },
      ),
    );
  }
}

class QuickAddTypeScreen extends StatelessWidget {
  final AppListType type;

  const QuickAddTypeScreen({super.key, required this.type});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = context.watch<SettingsProvider>();
    final lists = context.watch<MacroListProvider>().lists.where((list) => list.typeId == type.id).toList();
    final unit = settings.defaultUnitFor(type.id);
    final preferred = settings.preferredAddList(type.id);
    final units = <String>[
      ...quickAddUnits,
      if (!quickAddUnits.contains(unit)) unit,
    ];
    final lastId = context.watch<CombinedListProvider>().lastAddedListId(type.id);
    final lastName = lists.where((list) => list.id == lastId).firstOrNull?.name;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: PageTitleBar(title: type.name),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppConstants.horizontalPadding,
          AppConstants.interElementGap,
          AppConstants.horizontalPadding,
          32,
        ),
        children: [
          const PageSectionLabel('Unit'),
          for (final choice in units)
            SurfaceChoiceCard(
              label: choice,
              selected: choice == unit,
              onTap: () => settings.setDefaultUnit(type.id, choice),
            ),
          const SizedBox(height: 12),
          const PageSectionLabel('List'),
          if (lists.isEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 8, top: 8),
              child: Text('No lists of this type yet.', style: theme.textTheme.bodyMedium),
            )
          else ...[
            SurfaceChoiceCard(
              label: lastName == null ? 'Last list' : 'Last list · $lastName',
              selected: preferred == null || !lists.any((list) => list.id == preferred),
              onTap: () => settings.setPreferredAddList(type.id, null),
            ),
            for (final list in lists)
              SurfaceChoiceCard(
                label: list.name,
                selected: preferred == list.id,
                onTap: () => settings.setPreferredAddList(type.id, list.id),
              ),
          ],
        ],
      ),
    );
  }
}

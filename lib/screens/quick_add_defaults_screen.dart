import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../engine/canonical_aisles.dart';
import '../engine/quick_add_defaults.dart';
import '../providers/combined_list_provider.dart';
import '../providers/macro_list_provider.dart';
import '../providers/settings_provider.dart';
import '../theme/app_constants.dart';
import '../widgets/page_title_bar.dart';
import '../widgets/section_header.dart';
import '../widgets/surface_choice_card.dart';

/// The shopping unit and list used when a typed item does not say.
class QuickAddDefaultsScreen extends StatelessWidget {
  const QuickAddDefaultsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = context.watch<SettingsProvider>();
    final lists = context.watch<MacroListProvider>().lists.where((list) => list.typeId == shoppingTypeId).toList();
    final unit = settings.defaultUnitFor(shoppingTypeId);
    final preferred = settings.preferredAddList(shoppingTypeId);
    final units = <String>[
      ...quickAddUnits,
      if (!quickAddUnits.contains(unit)) unit,
    ];
    final lastId = context.watch<CombinedListProvider>().lastAddedListId(shoppingTypeId);
    final lastName = lists.where((list) => list.id == lastId).firstOrNull?.name;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: const PageTitleBar(title: 'Quick add'),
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
              onTap: () => settings.setDefaultUnit(shoppingTypeId, choice),
            ),
          const SizedBox(height: 12),
          const PageSectionLabel('List'),
          if (lists.isEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 8, top: 8),
              child: Text('No shopping lists yet.', style: theme.textTheme.bodyMedium),
            )
          else ...[
            SurfaceChoiceCard(
              label: lastName == null ? 'Last list' : 'Last list · $lastName',
              selected: preferred == null || !lists.any((list) => list.id == preferred),
              onTap: () => settings.setPreferredAddList(shoppingTypeId, null),
            ),
            for (final list in lists)
              SurfaceChoiceCard(
                label: list.name,
                selected: preferred == list.id,
                onTap: () => settings.setPreferredAddList(shoppingTypeId, list.id),
              ),
          ],
        ],
      ),
    );
  }
}

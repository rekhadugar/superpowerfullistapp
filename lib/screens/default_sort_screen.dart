import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../engine/default_sort.dart';
import '../models/app_list_type.dart';
import '../providers/settings_provider.dart';
import '../theme/app_constants.dart';
import '../widgets/page_title_bar.dart';
import '../widgets/surface_choice_card.dart';

/// The starting sort for a new shopping list.
class DefaultSortScreen extends StatelessWidget {
  const DefaultSortScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final type = AppListType.shopping;
    final settings = context.watch<SettingsProvider>();
    final current = settings.defaultSortFor(type.id);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: const PageTitleBar(title: 'Default sort'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppConstants.horizontalPadding,
          AppConstants.interElementGap,
          AppConstants.horizontalPadding,
          32,
        ),
        children: [
          for (final mode in listSortChoices)
            SurfaceChoiceCard(
              label: sortModeLabel(mode, axis1Label: type.axis1Label, axis2Label: type.axis2Label),
              selected: mode == current,
              onTap: () => settings.setDefaultSort(type.id, mode),
            ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../engine/default_sort.dart';
import '../models/app_list_type.dart';
import '../providers/settings_provider.dart';
import '../theme/app_constants.dart';
import '../widgets/list_selection_card.dart';
import '../widgets/page_title_bar.dart';
import '../widgets/surface_choice_card.dart';

/// The starting sort for a new list of each type.
class DefaultSortScreen extends StatelessWidget {
  const DefaultSortScreen({super.key});

  void _pick(BuildContext context, AppListType type) {
    final settings = context.read<SettingsProvider>();
    final current = settings.defaultSortFor(type.id);
    showModalBottomSheet(
      context: context,
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppConstants.horizontalPadding,
              16,
              AppConstants.horizontalPadding,
              8,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 12, left: 8),
                  child: Text(type.name, style: Theme.of(ctx).textTheme.titleLarge),
                ),
                for (final mode in listSortChoices)
                  SurfaceChoiceCard(
                    label: sortModeLabel(mode, axis1Label: type.axis1Label, axis2Label: type.axis2Label),
                    selected: mode == current,
                    onTap: () {
                      settings.setDefaultSort(type.id, mode);
                      Navigator.pop(ctx);
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final types = context.watch<SettingsProvider>().allTypes;
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: const PageTitleBar(title: 'Default sort'),
      body: ListView.builder(
        padding: const EdgeInsets.only(top: AppConstants.interElementGap, bottom: 32),
        itemCount: types.length,
        itemBuilder: (context, index) {
          final type = types[index];
          final mode = context.read<SettingsProvider>().defaultSortFor(type.id);
          return ListSelectionCard(
            title: type.name,
            detail: sortModeLabel(mode, axis1Label: type.axis1Label, axis2Label: type.axis2Label),
            leading: ListMark(icon: type.icon),
            trailing: const Icon(Icons.chevron_right_rounded, color: Colors.grey),
            onTap: () => _pick(context, type),
          );
        },
      ),
    );
  }
}

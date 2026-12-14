import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../engine/canonical_aisles.dart';
import '../engine/default_sort.dart';
import '../providers/macro_list_provider.dart';
import '../providers/settings_provider.dart';
import '../theme/app_constants.dart';
import '../theme/app_theme.dart';
import '../widgets/app_back_button.dart';
import '../widgets/page_title_bar.dart';
import '../widgets/section_header.dart';

class CreateListScreen extends StatefulWidget {
  final bool isFirstLaunch;

  const CreateListScreen({super.key, this.isFirstLaunch = false});

  @override
  State<CreateListScreen> createState() => _CreateListScreenState();
}

class _CreateListScreenState extends State<CreateListScreen> {
  final _formKey = GlobalKey<FormState>();
  String _listName = '';

  void _saveList() async {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();
    final settings = context.read<SettingsProvider>();
    final id = await context.read<MacroListProvider>().addList(_listName, shoppingTypeId);
    if (id != null) {
      settings.setListSort(id, sortForNewList(settings.defaultSortFor(shoppingTypeId)));
    }

    if (!widget.isFirstLaunch) {
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: PageTitleBar(
        title: 'New List',
        implyBack: false,
        leading: widget.isFirstLaunch ? null : AppBackButton(onPressed: () => Navigator.pop(context)),
        trailing: TextButton(
          onPressed: _saveList,
          child: Text('Save', style: theme.textTheme.titleMedium?.copyWith(color: AppColors.primaryAction)),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppConstants.sectionHeaderHorizontalPadding,
          8,
          AppConstants.sectionHeaderHorizontalPadding,
          24,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const PageSectionLabel('List Name'),
              TextFormField(
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  hintText: 'e.g., Weekend Groceries',
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Please enter a list name'
                    : null,
                onSaved: (value) => _listName = value!,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../engine/canonical_aisles.dart';
import '../engine/list_export.dart';
import '../models/macro_list.dart';
import '../providers/macro_list_provider.dart';
import '../services/list_export_service.dart';
import '../theme/app_constants.dart';
import '../theme/app_theme.dart';
import 'appear_surface.dart';

enum ExportScope { oneList, allLists }

enum ExportFormat { text, csv }

/// Profile export. One list or every shopping list, as text or CSV.
class ExportSheet extends StatefulWidget {
  const ExportSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      sheetAnimationStyle: sheetMotion,
      builder: (context) => const ExportSheet(),
    );
  }

  @override
  State<ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends State<ExportSheet> {
  ExportScope _scope = ExportScope.allLists;
  ExportFormat _format = ExportFormat.text;
  String? _listId;
  bool _busy = false;

  List<MacroList> _shoppingLists(MacroListProvider lists) {
    return lists.lists.where((list) => list.typeId == shoppingTypeId).toList();
  }

  Future<void> _export() async {
    final lists = _shoppingLists(context.read<MacroListProvider>());
    if (lists.isEmpty) {
      _say('There is no list to export.');
      return;
    }
    final chosen = _scope == ExportScope.allLists
        ? lists
        : lists.where((list) => list.id == (_listId ?? lists.first.id)).toList();
    if (chosen.isEmpty) {
      _say('Choose a list to export.');
      return;
    }

    setState(() => _busy = true);
    try {
      final service = ListExportService();
      final exported = <ExportList>[];
      for (final list in chosen) {
        exported.add(ExportList(name: list.name, items: await service.readItems(list.id)));
      }
      final fileBase = chosen.length == 1 ? chosen.first.name : 'Listicle lists';
      if (_format == ExportFormat.csv) {
        await service.shareFile(
          fileName: exportFileName(fileBase, 'csv'),
          contents: listsAsCsv(exported),
          mimeType: 'text/csv',
        );
      } else if (_scope == ExportScope.allLists || chosen.length > 1) {
        await service.shareFile(
          fileName: exportFileName(fileBase, 'txt'),
          contents: listsAsText(exported),
          mimeType: 'text/plain',
        );
      } else {
        await service.shareFile(
          fileName: exportFileName(fileBase, 'txt'),
          contents: listAsText(chosen.first.name, exported.first.items),
          mimeType: 'text/plain',
        );
      }
      if (mounted) Navigator.pop(context);
    } catch (error) {
      _say('Export did not finish.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _say(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lists = _shoppingLists(context.watch<MacroListProvider>());
    final selectedId = lists.any((list) => list.id == _listId) ? _listId : (lists.isEmpty ? null : lists.first.id);

    return Container(
      decoration: AppSurfaces.sheet(theme.brightness),
      padding: EdgeInsets.only(
        left: AppConstants.horizontalPadding,
        right: AppConstants.horizontalPadding,
        top: AppConstants.horizontalPadding,
        bottom: MediaQuery.of(context).padding.bottom + AppConstants.horizontalPadding,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Export', style: theme.textTheme.titleLarge),
          const SizedBox(height: AppConstants.horizontalPadding),
          Text('Which lists', style: theme.textTheme.labelSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              _choice(theme, 'All lists', _scope == ExportScope.allLists, () {
                setState(() => _scope = ExportScope.allLists);
              }),
              _choice(theme, 'One list', _scope == ExportScope.oneList, () {
                setState(() {
                  _scope = ExportScope.oneList;
                  _listId ??= selectedId;
                });
              }),
            ],
          ),
          if (_scope == ExportScope.oneList) ...[
            const SizedBox(height: 12),
            Material(
              type: MaterialType.transparency,
              child: Column(
                children: [
                  for (final list in lists)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(list.name, style: theme.textTheme.titleMedium),
                      trailing: selectedId == list.id
                          ? const Icon(Icons.check_rounded, color: AppColors.primaryAction)
                          : null,
                      onTap: () => setState(() => _listId = list.id),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppConstants.horizontalPadding),
          Text('File', style: theme.textTheme.labelSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              _choice(theme, 'Text', _format == ExportFormat.text, () {
                setState(() => _format = ExportFormat.text);
              }),
              _choice(theme, 'CSV', _format == ExportFormat.csv, () {
                setState(() => _format = ExportFormat.csv);
              }),
            ],
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _busy ? null : _export,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              backgroundColor: AppColors.primaryAction,
              foregroundColor: Colors.white,
            ),
            child: Text(_busy ? 'Exporting' : 'Export', style: theme.textTheme.titleMedium?.copyWith(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _choice(ThemeData theme, String label, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryAction : theme.cardColor,
          borderRadius: BorderRadius.circular(AppConstants.editChipRadius),
          border: Border.all(
            color: selected ? AppColors.primaryAction : theme.dividerColor,
            width: AppConstants.borderWidth,
          ),
        ),
        child: Text(
          label,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: selected ? Colors.white : theme.textTheme.bodyMedium?.color,
          ),
        ),
      ),
    );
  }
}

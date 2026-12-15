import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../engine/list_card_actions.dart';
import '../models/macro_list.dart';
import '../providers/macro_list_provider.dart';
import '../services/list_export_service.dart';
import '../theme/app_theme.dart';
import 'appear_surface.dart';
import 'share_list_sheet.dart';

/// The actions for one list on the Lists page.
class ListCardMenu {
  static Future<void> show(BuildContext context, MacroList list, String currentUserId) {
    final isOwner = list.ownerId == currentUserId;
    final actions = listCardActions(isOwner: isOwner, editorCount: list.editors.length);
    return showModalBottomSheet<void>(
      context: context,
      sheetAnimationStyle: sheetMotion,
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final action in actions)
                ListTile(
                  title: Text(
                    listCardActionLabel(action),
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: action == ListCardAction.delete || action == ListCardAction.leave
                          ? AppColors.destructiveAction
                          : null,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _run(context, list, action);
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  static Future<void> _run(BuildContext context, MacroList list, ListCardAction action) async {
    final macros = context.read<MacroListProvider>();
    switch (action) {
      case ListCardAction.share:
        ShareListSheet.show(context, list);
      case ListCardAction.stopSharing:
        await macros.stopSharing(list.id);
      case ListCardAction.shareText:
        try {
          await ListExportService().shareListText(list.id, list.name);
        } catch (_) {
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('The list copy did not open.')),
          );
        }
      case ListCardAction.rename:
        await _rename(context, list);
      case ListCardAction.delete:
        await macros.deleteList(list.id);
      case ListCardAction.leave:
        await macros.leaveList(list.id);
    }
  }

  static Future<void> _rename(BuildContext context, MacroList list) async {
    final name = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      sheetAnimationStyle: sheetMotion,
      builder: (sheetContext) => _RenameListSheet(initialName: list.name),
    );
    if (name == null || name.isEmpty || !context.mounted) return;
    await context.read<MacroListProvider>().updateList(list.id, name);
  }
}

class _RenameListSheet extends StatefulWidget {
  final String initialName;

  const _RenameListSheet({required this.initialName});

  @override
  State<_RenameListSheet> createState() => _RenameListSheetState();
}

class _RenameListSheetState extends State<_RenameListSheet> {
  late final TextEditingController _name;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 24,
        bottom: 24 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Rename', style: theme.textTheme.titleLarge),
          const SizedBox(height: 16),
          TextField(
            controller: _name,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'List name', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () {
              final next = _name.text.trim();
              if (next.isEmpty) return;
              Navigator.pop(context, next);
            },
            style: FilledButton.styleFrom(backgroundColor: AppColors.primaryAction),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

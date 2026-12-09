import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/macro_list_provider.dart';
import '../providers/settings_provider.dart';
import '../theme/app_constants.dart';
import '../theme/app_theme.dart';
import '../widgets/list_selection_card.dart';
import 'type_detail_screen.dart';

// ==========================================
// LEVEL 1: THE HUB (List of all Types)
// ==========================================
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  void _showCreateCustomTypeSheet(BuildContext context) {
    final nameCtrl = TextEditingController();
    final axis1Ctrl = TextEditingController();
    final axis2Ctrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        return Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom, top: 24, left: 24, right: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('New Custom Type', style: theme.textTheme.titleLarge),
            const SizedBox(height: 16),
            TextField(controller: nameCtrl, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Type Name (e.g., Wine Collection)', border: OutlineInputBorder())),
            const SizedBox(height: 16),
            TextField(controller: axis1Ctrl, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Primary Group (e.g., Region)', border: OutlineInputBorder())),
            const SizedBox(height: 16),
            TextField(controller: axis2Ctrl, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Secondary Group (e.g., Varietal)', border: OutlineInputBorder())),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryAction, padding: const EdgeInsets.symmetric(vertical: 16)),
                onPressed: () {
                  if (nameCtrl.text.isNotEmpty && axis1Ctrl.text.isNotEmpty && axis2Ctrl.text.isNotEmpty) {
                    context.read<SettingsProvider>().createCustomType(nameCtrl.text, axis1Ctrl.text, axis2Ctrl.text);
                    Navigator.pop(ctx);
                  }
                },
                child: Text('Create Type', style: theme.textTheme.titleMedium?.copyWith(color: Colors.white)),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final macroProvider = context.watch<MacroListProvider>();
    final theme = Theme.of(context);

    // FIXED: Smart Visibility Engine
    // Hide system types if they are empty. Always show custom types so they can be deleted.
    final visibleTypes = settings.allTypes.where((type) {
      final hasActiveLists = macroProvider.lists.any((l) => l.typeId == type.id);
      return hasActiveLists || !type.isSystem;
    }).toList();

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: theme.textTheme.titleMedium?.color),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('Organize Lists', style: theme.textTheme.titleLarge),
      ),
      body: visibleTypes.isEmpty
          ? const Center(child: Text('You have no active lists.'))
          : ListView.builder(
        padding: const EdgeInsets.only(top: 8, bottom: 100),
        itemCount: visibleTypes.length,
        itemBuilder: (context, index) {
          final type = visibleTypes[index];
          return ListSelectionCard(
            title: type.name,
            detail: 'Manage ${type.axis1Label} & ${type.axis2Label}',
            leading: ListMark(icon: type.icon),
            trailing: type.isSystem
                ? const Icon(Icons.chevron_right_rounded, color: Colors.grey)
                : IconButton(
              icon: const Icon(Icons.delete_outline, color: AppColors.destructiveAction),
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text('Delete Custom Type?', style: Theme.of(ctx).textTheme.titleLarge),
                    content: Text('This will permanently delete the "${type.name}" taxonomy. ALL lists and items using this type will be wiped from your device. This cannot be undone.'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Cancel'),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.destructiveAction),
                        onPressed: () async {
                          Navigator.pop(ctx);
                          await context.read<MacroListProvider>().deleteAllListsOfType(type.id);
                          context.read<SettingsProvider>().deleteCustomType(type.id);
                        },
                        child: Text('Delete Everything', style: Theme.of(ctx).textTheme.titleMedium?.copyWith(color: Colors.white)),
                      ),
                    ],
                  ),
                );
              },
            ),
            onTap: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => TypeDetailScreen(listType: type)));
            },
          );
        },
      ),
      floatingActionButton: Material(
        color: Colors.transparent,
        elevation: 0,
        child: Ink(
          decoration: BoxDecoration(
            gradient: AppSurfaces.accent,
            borderRadius: BorderRadius.circular(AppConstants.surfaceRadius),
            boxShadow: AppSurfaces.accentLift,
          ),
          child: InkWell(
            onTap: () => _showCreateCustomTypeSheet(context),
            borderRadius: BorderRadius.circular(AppConstants.surfaceRadius),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.add, color: Colors.white),
                  const SizedBox(width: 8),
                  Text('Custom Type', style: theme.textTheme.titleMedium?.copyWith(color: Colors.white)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

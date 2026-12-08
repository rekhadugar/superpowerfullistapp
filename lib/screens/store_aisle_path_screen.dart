import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/settings_provider.dart';
import '../theme/app_theme.dart';

/// The walk order of [axis2Label] values for one [axis1Label] value.
/// Shopping uses this as the aisle route for a single store.
class StoreAislePathScreen extends StatelessWidget {
  final String typeId;
  final String storeName;
  final String axis1Label;
  final String axis2Label;

  const StoreAislePathScreen({
    super.key,
    required this.typeId,
    required this.storeName,
    required this.axis1Label,
    required this.axis2Label,
  });

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final theme = Theme.of(context);
    final path = settings.aislePathFor(typeId, storeName);
    final hasCustom = settings.hasCustomAislePath(typeId, storeName);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.cardColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: theme.textTheme.titleMedium?.color),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(storeName, style: theme.textTheme.titleMedium?.copyWith(fontSize: 20, fontWeight: FontWeight.w700)),
        actions: [
          if (hasCustom)
            TextButton(
              onPressed: () => settings.clearAislePath(typeId, storeName),
              child: const Text('Use default', style: TextStyle(color: AppColors.primaryAction, fontWeight: FontWeight.w700)),
            ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Text(
              'Drag to set the $axis2Label order for this $axis1Label. A shopping trip here follows this route.',
              style: theme.textTheme.bodyMedium,
            ),
          ),
          Expanded(
            child: ReorderableListView.builder(
              buildDefaultDragHandles: false,
              padding: const EdgeInsets.only(bottom: 24),
              itemCount: path.length,
              onReorderItem: (oldIndex, newIndex) {
                settings.reorderAislePath(typeId, storeName, oldIndex, newIndex);
              },
              itemBuilder: (context, index) {
                final name = path[index];
                return ListTile(
                  key: ValueKey('$storeName-$name'),
                  tileColor: theme.cardColor,
                  title: Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
                  trailing: ReorderableDragStartListener(
                    index: index,
                    child: const Icon(Icons.drag_handle_rounded, color: Colors.grey),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

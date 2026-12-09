import 'package:flutter/material.dart';

import '../engine/store_brands.dart';

/// Asks which store the trip is for.
class ShoppingStorePicker extends StatelessWidget {
  final List<String> shops;
  final ValueChanged<String> onStore;

  const ShoppingStorePicker({super.key, required this.shops, required this.onStore});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(title: Text('Shopping Mode', style: theme.textTheme.titleLarge), backgroundColor: theme.cardColor, elevation: 0),
      body: shops.isEmpty
          ? Center(child: Text('No active shopping items found.', style: theme.textTheme.bodyMedium))
          : ListView(
              padding: const EdgeInsets.all(24.0),
              children: [
                Text('Where are you shopping?', style: theme.textTheme.titleLarge),
                const SizedBox(height: 24),
                ...shops.map((shop) {
                      final brand = StoreBrands.match(shop);
                      final ink = brand?.primary ?? theme.textTheme.titleMedium?.color;
                      return Padding(
                      padding: const EdgeInsets.only(bottom: 12.0),
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: brand == null ? theme.cardColor : theme.dividerColor.withValues(alpha: 0.3),
                          foregroundColor: ink,
                          padding: const EdgeInsets.symmetric(vertical: 20),
                          elevation: 2,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        onPressed: () => onStore(shop),
                        child: Text(shop, style: theme.textTheme.titleMedium?.copyWith(color: ink)),
                      ),
                    );
                    }),
              ],
            ),
    );
  }
}

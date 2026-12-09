import 'package:flutter/material.dart';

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
      appBar: AppBar(title: const Text('Shopping Mode'), backgroundColor: theme.cardColor, elevation: 0),
      body: shops.isEmpty
          ? const Center(child: Text('No active shopping items found.'))
          : ListView(
              padding: const EdgeInsets.all(24.0),
              children: [
                const Text('Where are you shopping?', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                const SizedBox(height: 24),
                ...shops.map((shop) => Padding(
                      padding: const EdgeInsets.only(bottom: 12.0),
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: theme.cardColor,
                          foregroundColor: theme.textTheme.bodyMedium?.color,
                          padding: const EdgeInsets.symmetric(vertical: 20),
                          elevation: 2,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        onPressed: () => onStore(shop),
                        child: Text(shop, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      ),
                    )),
              ],
            ),
    );
  }
}

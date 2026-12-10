import 'package:flutter/material.dart';

import '../engine/store_brands.dart';
import '../theme/app_constants.dart';
import '../theme/app_theme.dart';
import 'page_title_bar.dart';
import 'surface_choice_card.dart';

/// Asks which store the trip is for.
class ShoppingStorePicker extends StatelessWidget {
  final List<String> shops;
  final ValueChanged<String> onStore;

  const ShoppingStorePicker({super.key, required this.shops, required this.onStore});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return DecoratedBox(
      decoration: BoxDecoration(gradient: AppSurfaces.canvas(theme.brightness)),
      child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: const PageTitleBar(title: 'Shopping Mode', implyBack: false),
      body: shops.isEmpty
          ? Center(child: Text('No active shopping items found.', style: theme.textTheme.bodyMedium))
          : ListView(
              padding: const EdgeInsets.fromLTRB(
                AppConstants.horizontalPadding,
                8,
                AppConstants.horizontalPadding,
                24,
              ),
              children: [
                Text('Where are you shopping?', style: theme.textTheme.titleMedium),
                const SizedBox(height: AppConstants.interElementGap),
                ...shops.map((shop) {
                  final brand = StoreBrands.match(shop);
                  final ink = brand?.primary ?? theme.textTheme.titleMedium?.color;
                  return SurfaceChoiceCard(
                    label: shop,
                    labelColor: ink,
                    onTap: () => onStore(shop),
                  );
                }),
              ],
            ),
    ),
    );
  }
}

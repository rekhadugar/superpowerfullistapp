import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../engine/combined_list.dart';
import '../engine/sort_mode_engine.dart';
import '../providers/combined_list_provider.dart';
import '../providers/macro_list_provider.dart';
import '../providers/settings_provider.dart';
import '../theme/app_constants.dart';
import '../widgets/app_back_button.dart';
import '../widgets/list_item_card.dart';
import '../widgets/page_title_bar.dart';
import '../widgets/section_header.dart';

/// Every active item from the lists of one type. A check-off saves on the item's own list.
class CombinedListScreen extends StatefulWidget {
  final VoidCallback? onBack;

  const CombinedListScreen({super.key, this.onBack});

  @override
  State<CombinedListScreen> createState() => _CombinedListScreenState();
}

class _CombinedListScreenState extends State<CombinedListScreen> {
  @override
  void deactivate() {
    context.read<CombinedListProvider>().watch(null, const []);
    super.deactivate();
  }

  @override
  Widget build(BuildContext context) {
    final macro = context.watch<MacroListProvider>();
    final settings = context.watch<SettingsProvider>();
    final theme = Theme.of(context);
    final typeId = macro.combinedTypeId;
    context.read<CombinedListProvider>().watch(typeId, macro.lists);
    final combined = context.watch<CombinedListProvider>();

    final type = typeId == null ? null : settings.getTypeById(typeId);
    final title = combinedListTitle(type?.name ?? '');
    final sections = combinedSections(
      combined.items,
      groupOrder: typeId == null ? const [] : settings.getAxis2Groups(typeId).map((group) => group.name).toList(),
    );

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: PageTitleBar(
        title: title,
        implyBack: false,
        leading: widget.onBack == null
            ? null
            : AppBackButton(onPressed: widget.onBack!),
      ),
      body: !combined.isReady
          ? const Center(child: CircularProgressIndicator())
          : sections.isEmpty
              ? Center(
                  child: Text(
                    'Nothing active on these lists.',
                    style: theme.textTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                )
              : ListView(
                  padding: EdgeInsets.only(
                    bottom: MediaQuery.of(context).padding.bottom + AppConstants.listBottomClearance,
                  ),
                  children: [
                    for (final section in sections) ...[
                      SectionHeader(title: section.title, backgroundColor: Colors.transparent),
                      for (final row in section.items) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppConstants.sectionHeaderHorizontalPadding,
                            0,
                            AppConstants.horizontalPadding,
                            2,
                          ),
                          child: Text(row.listName, style: theme.textTheme.bodySmall),
                        ),
                        ListItemCard(
                          title: row.item.title,
                          nWrap: row.item.nWrap,
                          nTagRows: row.item.nTagRows,
                          attributeRows: row.item.attributeRows,
                          type: row.item.type,
                          category: row.item.category,
                          sortMode: SortMode.categories,
                          quantity: row.item.quantity,
                          unit: row.item.unit,
                          onTap: () {},
                          onCheck: () => context.read<CombinedListProvider>().toggle(row),
                          onToggleSelection: () {},
                        ),
                      ],
                    ],
                  ],
                ),
    );
  }
}

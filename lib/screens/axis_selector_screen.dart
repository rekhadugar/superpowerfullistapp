import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../engine/edit_choice_engine.dart';
import '../engine/store_brands.dart';
import '../providers/settings_provider.dart';
import '../theme/app_constants.dart';
import '../theme/app_theme.dart';
import '../widgets/page_title_bar.dart';
import '../widgets/surface_choice_card.dart';

class AxisSelectorScreen extends StatefulWidget {
  final bool isAxis1;
  final String typeId;
  final String selected;
  final List<String> choices;

  const AxisSelectorScreen({
    super.key,
    required this.isAxis1,
    required this.typeId,
    required this.selected,
    required this.choices,
  });

  @override
  State<AxisSelectorScreen> createState() => _AxisSelectorScreenState();
}

class _AxisSelectorScreenState extends State<AxisSelectorScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _choose(String value) {
    final clean = value.trim();
    if (clean.isEmpty) return;
    FocusScope.of(context).unfocus();
    Navigator.pop(context, clean);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = context.watch<SettingsProvider>();
    final appType = settings.getTypeById(widget.typeId);
    final axisName = widget.isAxis1 ? appType.axis1Label : appType.axis2Label;
    final ordered = EditChoiceEngine.axisRow(
      previous: widget.choices,
      available: widget.choices,
      selected: widget.selected,
      pinSelected: true,
    );
    final query = EditChoiceEngine.filterAxisChoices(
      choices: ordered,
      query: _searchController.text,
    );

    return DecoratedBox(
      decoration: BoxDecoration(gradient: AppSurfaces.canvas(theme.brightness)),
      child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: PageTitleBar(title: axisName),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppConstants.horizontalPadding,
              8,
              AppConstants.horizontalPadding,
              AppConstants.headerBottomPadding,
            ),
            child: _SearchField(
              controller: _searchController,
              hint: 'Search $axisName',
            ),
          ),
          Expanded(
            child: ListView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                AppConstants.horizontalPadding,
                0,
                AppConstants.horizontalPadding,
                24,
              ),
              children: [
                if (query.addition != null)
                  _AddChoiceRow(
                    label: query.addition!,
                    onAdd: () => _choose(query.addition!),
                  ),
                for (final label in query.matches)
                  _ChoiceRow(
                    label: label,
                    selected: widget.selected == label,
                    ink: _rowInk(theme, label, widget.selected == label),
                    onTap: () => _choose(label),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
    );
  }

  Color _rowInk(ThemeData theme, String label, bool selected) {
    if (selected) return AppColors.primaryAction;
    return StoreBrands.match(label)?.primary ??
        theme.textTheme.titleMedium?.color ??
        theme.colorScheme.onSurface;
  }
}

class _SearchField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;

  const _SearchField({
    required this.controller,
    required this.hint,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      height: AppConstants.editFieldHeight,
      padding: const EdgeInsets.symmetric(horizontal: AppConstants.editFieldHorizontalPadding),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(AppConstants.surfaceRadius),
        boxShadow: AppSurfaces.card(theme.brightness),
      ),
      child: Row(
        children: [
          Icon(Icons.search, color: theme.hintColor, size: AppConstants.checkSlotWidth),
          const SizedBox(width: AppConstants.checkTitleGap),
          Expanded(
            child: TextField(
              controller: controller,
              style: theme.textTheme.titleMedium,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: theme.textTheme.titleMedium?.copyWith(color: theme.hintColor.withValues(alpha: 0.5)),
                border: InputBorder.none,
                isDense: true,
              ),
              onSubmitted: (_) => FocusScope.of(context).unfocus(),
            ),
          ),
        ],
      ),
    );
  }
}

class _AddChoiceRow extends StatelessWidget {
  final String label;
  final VoidCallback onAdd;

  const _AddChoiceRow({required this.label, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SurfaceChoiceCard(
      label: label,
      onTap: onAdd,
      trailing: Text(
        'Add',
        style: theme.textTheme.titleMedium?.copyWith(color: AppColors.primaryAction),
      ),
    );
  }
}

class _ChoiceRow extends StatelessWidget {
  final String label;
  final Color ink;
  final bool selected;
  final VoidCallback onTap;

  const _ChoiceRow({
    required this.label,
    required this.ink,
    required this.onTap,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    return SurfaceChoiceCard(
      label: label,
      labelColor: ink,
      selected: selected,
      onTap: onTap,
      trailing: selected
          ? Icon(Icons.check, color: AppColors.primaryAction, size: AppConstants.checkSlotWidth)
          : null,
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../engine/edit_choice_engine.dart';
import '../engine/store_brands.dart';
import '../providers/settings_provider.dart';
import '../theme/app_constants.dart';
import '../theme/app_theme.dart';
import '../widgets/app_back_button.dart';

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

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: AppBackButton(onPressed: () => Navigator.pop(context)),
        title: Text(axisName, style: theme.textTheme.titleLarge),
      ),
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
              onSubmitted: () {
                final addition = query.addition;
                if (addition != null) _choose(addition);
              },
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
                  _ChoiceRow(
                    label: 'Add "${query.addition}"',
                    ink: AppColors.primaryAction,
                    icon: Icons.add_rounded,
                    onTap: () => _choose(query.addition!),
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
  final VoidCallback onSubmitted;

  const _SearchField({
    required this.controller,
    required this.hint,
    required this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      height: AppConstants.editFieldHeight,
      padding: const EdgeInsets.symmetric(horizontal: AppConstants.editFieldHorizontalPadding),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(AppConstants.editFieldRadius),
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
              onSubmitted: (_) => onSubmitted(),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChoiceRow extends StatelessWidget {
  final String label;
  final Color ink;
  final bool selected;
  final IconData? icon;
  final VoidCallback onTap;

  const _ChoiceRow({
    required this.label,
    required this.ink,
    required this.onTap,
    this.selected = false,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppConstants.nameRowVerticalPadding),
        child: Row(
          children: [
            if (icon != null) ...[
              Icon(icon, color: ink, size: AppConstants.checkSlotWidth),
              const SizedBox(width: AppConstants.checkTitleGap),
            ],
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.titleMedium?.copyWith(color: ink),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (selected)
              Icon(Icons.check, color: AppColors.primaryAction, size: AppConstants.checkSlotWidth),
          ],
        ),
      ),
    );
  }
}

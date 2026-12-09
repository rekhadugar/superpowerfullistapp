import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../engine/edit_choice_engine.dart';
import '../providers/settings_provider.dart';
import '../theme/app_constants.dart';
import '../theme/app_theme.dart';
import '../widgets/edit_sheet_controls.dart';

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
  final TextEditingController _addController = TextEditingController();

  @override
  void dispose() {
    _addController.dispose();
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
    final choices = EditChoiceEngine.axisRow(
      previous: widget.choices,
      available: widget.choices,
      selected: widget.selected,
      pinSelected: true,
    );

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: theme.textTheme.titleMedium?.color),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(axisName, style: theme.textTheme.titleLarge),
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppConstants.horizontalPadding,
          8,
          AppConstants.horizontalPadding,
          24,
        ),
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _addController,
                  style: theme.textTheme.titleMedium,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    hintText: 'Add a new $axisName',
                    hintStyle: theme.textTheme.titleMedium?.copyWith(color: theme.hintColor.withValues(alpha: 0.5)),
                    border: InputBorder.none,
                  ),
                  onSubmitted: _choose,
                ),
              ),
              TextButton(
                onPressed: () => _choose(_addController.text),
                child: Text('Add', style: theme.textTheme.titleMedium?.copyWith(color: AppColors.primaryAction)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: AppConstants.editChipSpacing,
            runSpacing: AppConstants.editChipSpacing,
            children: [
              for (final label in choices)
                EditChoiceChip(
                  label: label,
                  isSelected: widget.selected == label,
                  onTap: () => _choose(label),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

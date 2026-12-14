import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../engine/edit_choice_engine.dart';
import '../engine/store_brands.dart';
import '../providers/settings_provider.dart';
import '../theme/app_constants.dart';
import '../theme/app_theme.dart';
import '../widgets/appear_surface.dart';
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

class _AxisSelectorScreenState extends State<AxisSelectorScreen> with WidgetsBindingObserver {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  bool _searching = false;
  bool _keyboardWasOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _searchController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    super.didChangeMetrics();
    final bottomInset = WidgetsBinding.instance.platformDispatcher.views.first.viewInsets.bottom;
    if (bottomInset > 0) {
      _keyboardWasOpen = true;
    } else if (bottomInset == 0 && _searching && _keyboardWasOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _searching) _closeSearch();
      });
    }
  }

  void _startSearch() {
    setState(() {
      _searching = true;
      _keyboardWasOpen = false;
    });
    _searchFocus.requestFocus();
  }

  void _closeSearch() {
    setState(() {
      _searching = false;
      _keyboardWasOpen = false;
      _searchController.clear();
    });
    _searchFocus.unfocus();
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
    final title = 'Search or Add $axisName';
    final geometry = FluidGeometry(MediaQuery.textScalerOf(context).scale(1));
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
      appBar: PageTitleBar(
        title: title,
        leading: _searching ? const SizedBox.shrink() : null,
        titleChild: ModeSwitch(
          child: _searching
            ? TextField(
                key: const ValueKey('axisSearchField'),
                controller: _searchController,
                focusNode: _searchFocus,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => FocusScope.of(context).unfocus(),
                textAlignVertical: TextAlignVertical.center,
                style: theme.textTheme.titleMedium,
                decoration: InputDecoration(
                  border: InputBorder.none,
                  isDense: true,
                  hintText: title,
                  hintStyle: theme.textTheme.titleMedium?.copyWith(color: theme.hintColor),
                  contentPadding: EdgeInsets.only(left: geometry.horizontalPadding),
                ),
              )
            : GestureDetector(
                key: const ValueKey('axisBrowseTitle'),
                onTap: _startSearch,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: geometry.horizontalPadding),
                  child: Center(
                    child: Text(
                      title,
                      style: theme.textTheme.titleLarge,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                if (notification is ScrollUpdateNotification &&
                    notification.dragDetails != null &&
                    _searching) {
                  _closeSearch();
                }
                return false;
              },
              child: ListView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                AppConstants.horizontalPadding,
                8,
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
